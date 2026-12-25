import Foundation

/// A stable description of a request that is safe to persist. Credentials and URL
/// query strings are deliberately excluded from this metadata.
struct FlightRequestIdentity: Codable, Hashable, Sendable {
    let locationID: UUID
    let latitude: Double
    let longitude: Double
    let radiusKilometers: Double
    let providerMode: DataProviderMode
    let providerConfiguration: String
    let excludeGroundAircraft: Bool
    let altitudeFilter: AltitudeFilter?

    init(location: SavedLocation, preferences: UserPreferences) {
        locationID = location.id; latitude = location.latitude; longitude = location.longitude
        radiusKilometers = location.radiusKilometers; providerMode = preferences.dataProviderMode
        providerConfiguration = Self.safeProviderConfiguration(for: preferences)
        excludeGroundAircraft = preferences.excludeGroundAircraft; altitudeFilter = preferences.altitudeFilter
    }

    private static func safeProviderConfiguration(for preferences: UserPreferences) -> String {
        let rawURL: String
        switch preferences.dataProviderMode {
        case .mock: return "fictional-fixtures-v1"
        case .productionProxy: rawURL = preferences.backendBaseURLString
        case .directDevelopment: rawURL = preferences.directDevelopmentBaseURLString
        }
        guard var components = URLComponents(string: rawURL) else { return "invalid-url" }
        components.user = nil; components.password = nil; components.query = nil; components.fragment = nil
        return components.string ?? "invalid-url"
    }

    var storageKey: String {
        [locationID.uuidString, String(format: "%.5f", latitude), String(format: "%.5f", longitude),
         String(format: "%.1f", radiusKilometers), providerMode.rawValue, providerConfiguration,
         excludeGroundAircraft ? "ground-off" : "ground-on", String(describing: altitudeFilter)].joined(separator: "|")
    }
}

struct CachedFlightSnapshot: Codable, Hashable, Sendable {
    var locationID: UUID
    /// Nil means the request failed before a successful observation was received.
    var snapshot: FlightSnapshot?
    var requestIdentity: FlightRequestIdentity?
    var lastError: FlightDataError?
    var failureCount: Int
    var nextRetryAfter: Date?

    func isStale(referenceDate: Date = Date(), threshold: TimeInterval) -> Bool {
        guard let snapshot else { return true }
        return referenceDate.timeIntervalSince(snapshot.observedAt) > threshold
    }
}

actor FlightSnapshotCache {
    private let defaults: UserDefaults
    init(defaults: UserDefaultsContainer = AppGroupUserDefaults.sharedContainer) { self.defaults = defaults.defaults }

    // Compatibility helper; request-aware callers must use the identity overload.
    func loadSnapshot(for locationID: UUID) -> CachedFlightSnapshot? { snapshots().values.first { $0.locationID == locationID } }
    func loadSnapshot(for identity: FlightRequestIdentity) -> CachedFlightSnapshot? { snapshots()[identity.storageKey] }
    func allSnapshots() -> [CachedFlightSnapshot] { Array(snapshots().values) }

    func save(snapshot: FlightSnapshot, for identity: FlightRequestIdentity) {
        var current = snapshots()
        current[identity.storageKey] = CachedFlightSnapshot(locationID: identity.locationID, snapshot: snapshot, requestIdentity: identity, lastError: nil, failureCount: 0, nextRetryAfter: nil)
        saveSnapshots(current)
    }

    func recordFailure(_ error: FlightDataError, for identity: FlightRequestIdentity, now: Date = Date()) {
        var current = snapshots()
        let existing = current[identity.storageKey]
        let failureCount = min((existing?.failureCount ?? 0) + 1, 8)
        current[identity.storageKey] = CachedFlightSnapshot(locationID: identity.locationID, snapshot: existing?.snapshot, requestIdentity: identity, lastError: error, failureCount: failureCount, nextRetryAfter: now.addingTimeInterval(retryDelay(for: error, failureCount: failureCount)))
        saveSnapshots(current)
    }

    func canRefresh(identity: FlightRequestIdentity, now: Date = Date()) -> Bool {
        guard let cached = loadSnapshot(for: identity) else { return true }
        if let nextRetryAfter = cached.nextRetryAfter, nextRetryAfter > now { return false }
        guard let snapshot = cached.snapshot else { return true }
        return now.timeIntervalSince(snapshot.fetchedAt) >= AppConfiguration.minimumNetworkRefreshSpacing
    }

    func retryAfter(for identity: FlightRequestIdentity, now: Date = Date()) -> TimeInterval? {
        guard let date = loadSnapshot(for: identity)?.nextRetryAfter, date > now else { return nil }
        return date.timeIntervalSince(now)
    }

    func clear() { defaults.removeObject(forKey: AppGroupKeys.cachedSnapshots); defaults.synchronize() }
    private func snapshots() -> [String: CachedFlightSnapshot] {
        guard let data = defaults.data(forKey: AppGroupKeys.cachedSnapshots) else { return [:] }
        return (try? PropertyListDecoder().decode([String: CachedFlightSnapshot].self, from: data)) ?? [:]
    }
    private func saveSnapshots(_ snapshots: [String: CachedFlightSnapshot]) {
        if let data = try? PropertyListEncoder().encode(snapshots) { defaults.set(data, forKey: AppGroupKeys.cachedSnapshots); defaults.synchronize() }
    }
    private func retryDelay(for error: FlightDataError, failureCount: Int) -> TimeInterval {
        if case .rateLimited(let retryAfter) = error, let retryAfter { return max(retryAfter, 60) }
        return min(60 * pow(2.0, Double(max(0, failureCount - 1))), 6 * 60 * 60)
    }
}
