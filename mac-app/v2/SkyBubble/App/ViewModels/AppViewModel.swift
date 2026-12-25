import Foundation
import WidgetKit

@MainActor
final class AppViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var displayUnit: DisplayUnit = .kilometers { didSet { persistPreferences() } }
    @Published var excludeGroundAircraft = true { didSet { preferencesChanged(requiresRefresh: true) } }
    @Published var usesAltitudeFilter = false { didSet { preferencesChanged(requiresRefresh: true) } }
    @Published var minimumAltitudeMeters = 0.0 { didSet { preferencesChanged(requiresRefresh: true) } }
    @Published var maximumAltitudeMeters = 12_000.0 { didSet { preferencesChanged(requiresRefresh: true) } }
    @Published var staleRecordThresholdMinutes = 20.0 { didSet { persistPreferences() } }
    @Published var providerMode: DataProviderMode = .mock { didSet { preferencesChanged(requiresRefresh: true) } }
    @Published var backendBaseURLString = UserPreferences.defaults.backendBaseURLString { didSet { preferencesChanged(requiresRefresh: true) } }
    @Published var directDevelopmentBaseURLString = UserPreferences.defaults.directDevelopmentBaseURLString { didSet { preferencesChanged(requiresRefresh: true) } }
    @Published var directDevelopmentLicenceConfirmed = false { didSet { preferencesChanged(requiresRefresh: true) } }
    @Published var developmentCredentialInput = ""

    @Published private(set) var savedLocations: [SavedLocation] = []
    @Published private(set) var selectedLocation: SavedLocation?
    @Published private(set) var snapshot: FlightSnapshot?
    @Published private(set) var isLoading = false
    @Published private(set) var statusText = "Loading saved places…"
    @Published private(set) var error: FlightDataError?
    @Published private(set) var freshnessReferenceDate = Date()
    @Published private(set) var retryAfter: Date?

    let searchService = PlaceSearchService()
    private let locationStore: SavedLocationStore
    private let cache: FlightSnapshotCache
    private let coordinator: FlightRefreshCoordinator
    private let providerFactory: @Sendable (UserPreferences) -> any FlightDataProviding
    private var hasLoaded = false
    private var requestGeneration = 0
    private var pendingLocationID: UUID?
    private var refreshDebounceTask: Task<Void, Never>?
    private var freshnessTimer: Timer?

    init(locationStore: SavedLocationStore = SavedLocationStore(), cache: FlightSnapshotCache = FlightSnapshotCache(), coordinator: FlightRefreshCoordinator = FlightRefreshCoordinator(), providerFactory: @escaping @Sendable (UserPreferences) -> any FlightDataProviding = FlightProviderFactory.provider) {
        self.locationStore = locationStore; self.cache = cache; self.coordinator = coordinator; self.providerFactory = providerFactory
    }
    deinit { freshnessTimer?.invalidate(); refreshDebounceTask?.cancel() }

    var currentPreferences: UserPreferences {
        UserPreferences(selectedLocationID: selectedLocation?.id, displayUnit: displayUnit, excludeGroundAircraft: excludeGroundAircraft, altitudeFilter: currentAltitudeFilter, staleRecordThresholdMinutes: staleRecordThresholdMinutes, dataProviderMode: providerMode, backendBaseURLString: backendBaseURLString, directDevelopmentBaseURLString: directDevelopmentBaseURLString, directDevelopmentLicenceConfirmed: directDevelopmentLicenceConfirmed)
    }
    var radiusInDisplayUnit: Double { displayUnit == .kilometers ? radiusKilometers : radiusKilometers.kilometersToMiles }
    var radiusDisplayRange: ClosedRange<Double> { displayUnit == .kilometers ? AppConfiguration.minimumRadiusKilometers...AppConfiguration.maximumRadiusKilometers : AppConfiguration.minimumRadiusKilometers.kilometersToMiles...AppConfiguration.maximumRadiusKilometers.kilometersToMiles }
    var radiusKilometers: Double { selectedLocation?.radiusKilometers ?? AppConfiguration.defaultRadiusKilometers }
    var radiusSummary: String { "\(Int(radiusInDisplayUnit.rounded())) \(displayUnit.shortTitle)" }
    var isDemoMode: Bool { providerMode == .mock }
    var countSummary: String {
        guard let snapshot else { return isLoading ? "Finding aircraft…" : "Aircraft data unavailable" }
        return "\(snapshot.aircraft.count) airborne aircraft within \(radiusSummary)"
    }
    var freshnessText: String { snapshot.map { SkyBubbleDateFormatting.relativeUpdateText(from: $0.observedAt, referenceDate: freshnessReferenceDate) } ?? "No observations received" }
    var observedTimestampText: String { snapshot.map { "Observed \(SkyBubbleDateFormatting.timestampText($0.observedAt))" } ?? "No observation timestamp" }
    var isSnapshotStale: Bool { snapshot.map { freshnessReferenceDate.timeIntervalSince($0.observedAt) > currentPreferences.staleRecordThreshold } ?? false }
    var hasCachedData: Bool { snapshot != nil && error != nil }
    var cooldownText: String? { guard let retryAfter, retryAfter > freshnessReferenceDate else { return nil }; return "Try again in \(max(1, Int((retryAfter.timeIntervalSince(freshnessReferenceDate) / 60.0).rounded()))) min" }

    func load() async {
        guard !hasLoaded else { return }
        let preferences = PreferencesStorage.load()
        displayUnit = preferences.displayUnit; excludeGroundAircraft = preferences.excludeGroundAircraft; usesAltitudeFilter = preferences.altitudeFilter != nil
        minimumAltitudeMeters = preferences.altitudeFilter?.minimumMeters ?? 0; maximumAltitudeMeters = preferences.altitudeFilter?.maximumMeters ?? 12_000
        staleRecordThresholdMinutes = preferences.staleRecordThresholdMinutes; providerMode = preferences.dataProviderMode; backendBaseURLString = preferences.backendBaseURLString
        directDevelopmentBaseURLString = preferences.directDevelopmentBaseURLString; directDevelopmentLicenceConfirmed = preferences.directDevelopmentLicenceConfirmed
        savedLocations = await locationStore.seedDefaultsIfNeeded()
        let targetID = pendingLocationID ?? preferences.selectedLocationID
        if let targetID, let location = savedLocations.first(where: { $0.id == targetID }) { select(location: location, shouldPersist: false) }
        else if let first = savedLocations.first { select(location: first, shouldPersist: false) }
        hasLoaded = true; startFreshnessTimer()
        if let identity = currentRequestIdentity, let cached = await cache.loadSnapshot(for: identity) {
            snapshot = cached.snapshot; error = cached.lastError; retryAfter = cached.nextRetryAfter
            statusText = cached.snapshot == nil ? (cached.lastError?.localizedDescription ?? "No observations received.") : "Showing compatible cached observations."
        }
        await refresh()
    }

    func selectSearchResult(_ result: PlaceSearchResult) async {
        do { await add(try await searchService.resolve(result, radiusKilometers: radiusKilometers)) }
        catch { present(error) }
    }
    func addManualLocation(name: String, latitude: String, longitude: String, radius: Double? = nil) async -> Bool {
        guard let lat = Double(latitude.trimmingCharacters(in: .whitespacesAndNewlines)), let lon = Double(longitude.trimmingCharacters(in: .whitespacesAndNewlines)), Coordinate(latitude: lat, longitude: lon).isValid else { error = .invalidCoordinates; statusText = error?.localizedDescription ?? "Invalid coordinates."; return false }
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        await add(SavedLocation(id: UUID(), name: title.isEmpty ? "Custom Location" : title, latitude: lat, longitude: lon, radiusKilometers: clampRadius(radius ?? radiusKilometers)))
        return error == nil
    }
    func renameSelectedLocation(to name: String) async -> Bool {
        guard var location = selectedLocation else { return false }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines); guard !trimmed.isEmpty else { return false }
        if savedLocations.contains(where: { $0.id != location.id && $0.name.compare(trimmed, options: .caseInsensitive) == .orderedSame }) { statusText = "A saved place already uses that name."; return false }
        location.name = trimmed; savedLocations = await locationStore.upsert(location); select(location: location); await refresh(); return true
    }
    func deleteSelectedLocation() async {
        guard let deleting = selectedLocation else { return }
        savedLocations = await locationStore.delete(id: deleting.id)
        if let next = savedLocations.first { select(location: next); await refresh() }
        else { selectedLocation = nil; snapshot = nil; error = .noConfiguredLocation; statusText = "Add a place to see nearby aircraft."; persistPreferences() }
    }
    func select(location: SavedLocation, shouldPersist: Bool = true) {
        requestGeneration += 1; refreshDebounceTask?.cancel(); selectedLocation = location; snapshot = nil; error = nil; retryAfter = nil; statusText = "Ready to refresh \(location.name)."
        if shouldPersist { persistPreferences(); WidgetCenter.shared.reloadAllTimelines() }
    }
    func setRadiusDisplayValue(_ value: Double) {
        guard var location = selectedLocation else { return }
        location.radiusKilometers = clampRadius(displayUnit == .kilometers ? value : value.milesToKilometers)
        requestGeneration += 1; selectedLocation = location; snapshot = nil; error = nil; retryAfter = nil; persistPreferences()
        Task { [locationStore] in self.savedLocations = await locationStore.upsert(location) }
        WidgetCenter.shared.reloadAllTimelines(); scheduleRefresh(after: 0.45)
    }
    func refresh() async {
        guard let location = selectedLocation else { error = .noConfiguredLocation; statusText = error?.localizedDescription ?? "No configured location."; return }
        let preferences = currentPreferences; let identity = FlightRequestIdentity(location: location, preferences: preferences); let generation = requestGeneration
        isLoading = true; statusText = "Requesting latest available positions…"; retryAfter = nil
        do {
            let refreshed = try await coordinator.refresh(location: location, identity: identity, provider: providerFactory(preferences), cache: cache, options: preferences.filterOptions())
            guard isCurrent(generation: generation, identity: identity) else { return }
            snapshot = refreshed; error = refreshed.aircraft.isEmpty ? .noAircraftFound : nil; statusText = providerStatusSuccessText(snapshot: refreshed); WidgetCenter.shared.reloadAllTimelines()
        } catch {
            guard isCurrent(generation: generation, identity: identity) else { return }
            let typed = error as? FlightDataError ?? .providerUnavailable; self.error = typed
            let cached = await cache.loadSnapshot(for: identity); snapshot = cached?.snapshot; retryAfter = cached?.nextRetryAfter
            statusText = snapshot == nil ? typed.localizedDescription : "Showing compatible cached data. \(typed.localizedDescription)"
        }
        if isCurrent(generation: generation, identity: identity) { isLoading = false }
    }
    func clearCachedData() async { await cache.clear(); snapshot = nil; error = nil; retryAfter = nil; statusText = "Cached flight summaries cleared."; WidgetCenter.shared.reloadAllTimelines() }
    func saveDevelopmentCredential() {
        do {
            if developmentCredentialInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { KeychainCredentialStore.deleteSecret(service: AppConfiguration.developmentCredentialService, account: AppConfiguration.developmentCredentialAccount); statusText = "Development credential removed from Keychain." }
            else { try KeychainCredentialStore.saveSecret(developmentCredentialInput, service: AppConfiguration.developmentCredentialService, account: AppConfiguration.developmentCredentialAccount); developmentCredentialInput = ""; statusText = "Development credential saved to Keychain." }
        } catch { present(error) }
    }
    func handleDeepLink(_ url: URL) {
        guard url.scheme == "skybubble", url.host == "location", let text = url.pathComponents.dropFirst().first, let id = UUID(uuidString: text) else { return }
        guard hasLoaded else { pendingLocationID = id; return }
        if let location = savedLocations.first(where: { $0.id == id }) { select(location: location); Task { await refresh() } }
    }

    private var currentRequestIdentity: FlightRequestIdentity? { selectedLocation.map { FlightRequestIdentity(location: $0, preferences: currentPreferences) } }
    private func add(_ location: SavedLocation) async { let result = await locationStore.insertIfUnique(location); savedLocations = result.locations; guard result.inserted else { statusText = "That place is already saved."; return }; select(location: location); await refresh() }
    private func preferencesChanged(requiresRefresh: Bool) { persistPreferences(); guard hasLoaded, requiresRefresh else { return }; requestGeneration += 1; snapshot = nil; error = nil; retryAfter = nil; scheduleRefresh(after: 0.25) }
    private func scheduleRefresh(after seconds: TimeInterval) { refreshDebounceTask?.cancel(); refreshDebounceTask = Task { [weak self] in try? await Task.sleep(for: .seconds(seconds)); guard !Task.isCancelled else { return }; await self?.refresh() } }
    private func persistPreferences() { guard hasLoaded else { return }; PreferencesStorage.save(currentPreferences) }
    private func isCurrent(generation: Int, identity: FlightRequestIdentity) -> Bool { generation == requestGeneration && identity == currentRequestIdentity }
    private func present(_ error: Error) { self.error = error as? FlightDataError ?? .providerUnavailable; statusText = self.error?.localizedDescription ?? "Something went wrong." }
    private func clampRadius(_ value: Double) -> Double { min(AppConfiguration.maximumRadiusKilometers, max(AppConfiguration.minimumRadiusKilometers, value)) }
    private var currentAltitudeFilter: AltitudeFilter? { usesAltitudeFilter ? AltitudeFilter(minimumMeters: min(minimumAltitudeMeters, maximumAltitudeMeters), maximumMeters: max(minimumAltitudeMeters, maximumAltitudeMeters)) : nil }
    private func providerStatusSuccessText(snapshot: FlightSnapshot) -> String { "\(providerMode.title): \(snapshot.aircraft.count) aircraft, \(SkyBubbleDateFormatting.relativeUpdateText(from: snapshot.observedAt).lowercased())." }
    private func startFreshnessTimer() { freshnessTimer?.invalidate(); freshnessTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in Task { @MainActor in self?.freshnessReferenceDate = Date() } } }
}
