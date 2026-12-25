import Foundation
import WidgetKit

@MainActor
final class AppViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var locationNameText = ""
    @Published var latitudeText = ""
    @Published var longitudeText = ""
    @Published var radiusKilometers = AppConfiguration.defaultRadiusKilometers
    @Published var displayUnit: DisplayUnit = .kilometers {
        didSet { persistPreferences() }
    }
    @Published var excludeGroundAircraft = true {
        didSet { persistPreferences() }
    }
    @Published var usesAltitudeFilter = false {
        didSet { persistPreferences() }
    }
    @Published var minimumAltitudeMeters = 0.0 {
        didSet { persistPreferences() }
    }
    @Published var maximumAltitudeMeters = 12_000.0 {
        didSet { persistPreferences() }
    }
    @Published var staleRecordThresholdMinutes = 20.0 {
        didSet { persistPreferences() }
    }
    @Published var providerMode: DataProviderMode = .mock {
        didSet { persistPreferences() }
    }
    @Published var backendBaseURLString = UserPreferences.defaults.backendBaseURLString {
        didSet { persistPreferences() }
    }
    @Published var directDevelopmentBaseURLString = UserPreferences.defaults.directDevelopmentBaseURLString {
        didSet { persistPreferences() }
    }
    @Published var directDevelopmentLicenceConfirmed = false {
        didSet { persistPreferences() }
    }
    @Published var developmentCredentialInput = ""

    @Published private(set) var savedLocations: [SavedLocation] = []
    @Published private(set) var selectedLocation: SavedLocation?
    @Published private(set) var snapshot: FlightSnapshot?
    @Published private(set) var isLoading = false
    @Published private(set) var statusText = "Mock provider ready"
    @Published private(set) var error: FlightDataError?

    let searchService = PlaceSearchService()

    private let locationStore: SavedLocationStore
    private let cache: FlightSnapshotCache
    private let coordinator: FlightRefreshCoordinator
    private var hasLoaded = false

    init(
        locationStore: SavedLocationStore = SavedLocationStore(),
        cache: FlightSnapshotCache = FlightSnapshotCache(),
        coordinator: FlightRefreshCoordinator = FlightRefreshCoordinator()
    ) {
        self.locationStore = locationStore
        self.cache = cache
        self.coordinator = coordinator
    }

    var currentPreferences: UserPreferences {
        UserPreferences(
            selectedLocationID: selectedLocation?.id,
            displayUnit: displayUnit,
            excludeGroundAircraft: excludeGroundAircraft,
            altitudeFilter: currentAltitudeFilter,
            staleRecordThresholdMinutes: staleRecordThresholdMinutes,
            dataProviderMode: providerMode,
            backendBaseURLString: backendBaseURLString,
            directDevelopmentBaseURLString: directDevelopmentBaseURLString,
            directDevelopmentLicenceConfirmed: directDevelopmentLicenceConfirmed
        )
    }

    var radiusInDisplayUnit: Double {
        displayUnit == .kilometers ? radiusKilometers : radiusKilometers.kilometersToMiles
    }

    var radiusDisplayRange: ClosedRange<Double> {
        if displayUnit == .kilometers {
            return AppConfiguration.minimumRadiusKilometers...AppConfiguration.maximumRadiusKilometers
        }

        return AppConfiguration.minimumRadiusKilometers.kilometersToMiles...AppConfiguration.maximumRadiusKilometers.kilometersToMiles
    }

    var radiusSummary: String {
        let value = radiusInDisplayUnit
        return "\(Int(value.rounded())) \(displayUnit.shortTitle)"
    }

    var countSummary: String {
        let count = snapshot?.aircraft.count ?? 0
        return "\(count) airborne aircraft within \(radiusSummary) of \(selectedLocation?.name ?? "selected location")"
    }

    var freshnessText: String {
        guard let snapshot else {
            return "No data yet"
        }
        return SkyBubbleDateFormatting.relativeUpdateText(from: snapshot.observedAt)
    }

    var observedTimestampText: String {
        guard let snapshot else {
            return "No timestamp"
        }
        return "Observed \(SkyBubbleDateFormatting.timestampText(snapshot.observedAt))"
    }

    var isSnapshotStale: Bool {
        guard let snapshot else {
            return false
        }
        return Date().timeIntervalSince(snapshot.observedAt) > currentPreferences.staleRecordThreshold
    }

    func load() async {
        guard !hasLoaded else {
            return
        }
        hasLoaded = true

        let preferences = PreferencesStorage.load()
        displayUnit = preferences.displayUnit
        excludeGroundAircraft = preferences.excludeGroundAircraft
        if let altitudeFilter = preferences.altitudeFilter {
            usesAltitudeFilter = true
            minimumAltitudeMeters = altitudeFilter.minimumMeters ?? 0
            maximumAltitudeMeters = altitudeFilter.maximumMeters ?? 12_000
        } else {
            usesAltitudeFilter = false
        }
        staleRecordThresholdMinutes = preferences.staleRecordThresholdMinutes
        providerMode = preferences.dataProviderMode
        backendBaseURLString = preferences.backendBaseURLString
        directDevelopmentBaseURLString = preferences.directDevelopmentBaseURLString
        directDevelopmentLicenceConfirmed = preferences.directDevelopmentLicenceConfirmed

        savedLocations = await locationStore.seedDefaultsIfNeeded()
        let selectedID = preferences.selectedLocationID ?? savedLocations.first?.id
        if let selectedID, let location = savedLocations.first(where: { $0.id == selectedID }) {
            select(location: location, shouldPersist: false)
        } else if let first = savedLocations.first {
            select(location: first, shouldPersist: false)
        }

        if let location = selectedLocation, let cached = await cache.loadSnapshot(for: location.id) {
            snapshot = cached.snapshot
            error = cached.lastError
        }

        if providerMode == .mock || snapshot == nil {
            await refresh()
        }
    }

    func selectSearchResult(_ result: PlaceSearchResult) async {
        do {
            let location = try await searchService.resolve(result, radiusKilometers: radiusKilometers)
            savedLocations = await locationStore.upsert(location)
            select(location: location)
            await refresh()
        } catch {
            self.error = error as? FlightDataError ?? .providerUnavailable
            statusText = self.error?.localizedDescription ?? "Could not resolve place."
        }
    }

    func select(location: SavedLocation, shouldPersist: Bool = true) {
        selectedLocation = location
        locationNameText = location.name
        latitudeText = String(format: "%.5f", location.latitude)
        longitudeText = String(format: "%.5f", location.longitude)
        radiusKilometers = clampRadius(location.radiusKilometers)
        snapshot = nil
        error = nil

        if shouldPersist {
            persistPreferences()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    func setRadiusDisplayValue(_ value: Double) {
        let kilometers = displayUnit == .kilometers ? value : value.milesToKilometers
        radiusKilometers = clampRadius(kilometers)
        _ = updateSelectedLocationFromFields(saveToStore: false)
        persistPreferences()
    }

    func saveManualLocation() async {
        guard let location = updateSelectedLocationFromFields(saveToStore: false) else {
            error = .invalidCoordinates
            statusText = error?.localizedDescription ?? "Invalid coordinates."
            return
        }

        savedLocations = await locationStore.upsert(location)
        select(location: location)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func refresh() async {
        guard let location = selectedLocation else {
            error = .noConfiguredLocation
            statusText = error?.localizedDescription ?? "No configured location."
            return
        }

        let provider = FlightProviderFactory.provider(for: currentPreferences)
        isLoading = true
        statusText = "Requesting latest available positions..."

        do {
            let refreshed = try await coordinator.refresh(
                location: location,
                provider: provider,
                cache: cache,
                options: currentPreferences.filterOptions()
            )
            snapshot = refreshed
            error = refreshed.aircraft.isEmpty ? .noAircraftFound : nil
            statusText = providerStatusSuccessText(snapshot: refreshed)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            let typedError = error as? FlightDataError ?? .providerUnavailable
            self.error = typedError
            if let cached = await cache.loadSnapshot(for: location.id) {
                snapshot = cached.snapshot
                statusText = "Showing cached data. \(typedError.localizedDescription)"
            } else {
                statusText = typedError.localizedDescription
            }
        }

        isLoading = false
    }

    func clearCachedData() async {
        await cache.clear()
        snapshot = nil
        error = nil
        statusText = "Cached flight summaries cleared."
        WidgetCenter.shared.reloadAllTimelines()
    }

    func saveDevelopmentCredential() {
        do {
            if developmentCredentialInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                KeychainCredentialStore.deleteSecret(
                    service: AppConfiguration.developmentCredentialService,
                    account: AppConfiguration.developmentCredentialAccount
                )
                statusText = "Development credential removed from Keychain."
            } else {
                try KeychainCredentialStore.saveSecret(
                    developmentCredentialInput,
                    service: AppConfiguration.developmentCredentialService,
                    account: AppConfiguration.developmentCredentialAccount
                )
                developmentCredentialInput = ""
                statusText = "Development credential saved to Keychain."
            }
        } catch {
            self.error = error as? FlightDataError ?? .authenticationFailure
            statusText = self.error?.localizedDescription ?? "Could not save credential."
        }
    }

    func handleDeepLink(_ url: URL) {
        guard url.scheme == "skybubble", url.host == "location" else {
            return
        }

        let idString = url.pathComponents.dropFirst().first
        guard let idString, let id = UUID(uuidString: idString) else {
            return
        }

        if let location = savedLocations.first(where: { $0.id == id }) {
            select(location: location)
            Task {
                await refresh()
            }
        }
    }

    private func persistPreferences() {
        guard hasLoaded else {
            return
        }
        PreferencesStorage.save(currentPreferences)
    }

    private func updateSelectedLocationFromFields(saveToStore: Bool) -> SavedLocation? {
        let parsedLatitude = Double(latitudeText.trimmingCharacters(in: .whitespacesAndNewlines))
        let parsedLongitude = Double(longitudeText.trimmingCharacters(in: .whitespacesAndNewlines))

        guard let latitude = parsedLatitude, let longitude = parsedLongitude else {
            return nil
        }

        let coordinate = Coordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid else {
            return nil
        }

        let name = locationNameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Custom Location"
            : locationNameText.trimmingCharacters(in: .whitespacesAndNewlines)

        let location = SavedLocation(
            id: selectedLocation?.id ?? UUID(),
            name: name,
            latitude: latitude,
            longitude: longitude,
            radiusKilometers: clampRadius(radiusKilometers)
        )

        selectedLocation = location
        if saveToStore {
            Task {
                savedLocations = await locationStore.upsert(location)
            }
        }
        return location
    }

    private func clampRadius(_ radius: Double) -> Double {
        min(
            AppConfiguration.maximumRadiusKilometers,
            max(AppConfiguration.minimumRadiusKilometers, radius)
        )
    }

    private var currentAltitudeFilter: AltitudeFilter? {
        guard usesAltitudeFilter else {
            return nil
        }

        let lower = min(minimumAltitudeMeters, maximumAltitudeMeters)
        let upper = max(minimumAltitudeMeters, maximumAltitudeMeters)
        return AltitudeFilter(minimumMeters: lower, maximumMeters: upper)
    }

    private func providerStatusSuccessText(snapshot: FlightSnapshot) -> String {
        let mode = providerMode.title
        let count = snapshot.aircraft.count
        return "\(mode): \(count) aircraft, \(SkyBubbleDateFormatting.relativeUpdateText(from: snapshot.observedAt).lowercased())."
    }
}
