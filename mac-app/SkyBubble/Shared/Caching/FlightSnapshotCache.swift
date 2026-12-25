import Foundation

struct CachedFlightSnapshot: Codable, Hashable, Sendable {
    var locationID: UUID
    var snapshot: FlightSnapshot
    var lastError: FlightDataError?
    var failureCount: Int
    var nextRetryAfter: Date?

    func isStale(referenceDate: Date = Date(), threshold: TimeInterval) -> Bool {
        referenceDate.timeIntervalSince(snapshot.observedAt) > threshold
    }
}

actor FlightSnapshotCache {
    private let defaults: UserDefaults

    init(defaults: UserDefaultsContainer = AppGroupUserDefaults.sharedContainer) {
        self.defaults = defaults.defaults
    }

    func loadSnapshot(for locationID: UUID) -> CachedFlightSnapshot? {
        snapshots()[locationID.uuidString]
    }

    func allSnapshots() -> [CachedFlightSnapshot] {
        Array(snapshots().values)
    }

    func save(snapshot: FlightSnapshot, for locationID: UUID) {
        var current = snapshots()
        current[locationID.uuidString] = CachedFlightSnapshot(
            locationID: locationID,
            snapshot: snapshot,
            lastError: nil,
            failureCount: 0,
            nextRetryAfter: nil
        )
        saveSnapshots(current)
    }

    func recordFailure(_ error: FlightDataError, for locationID: UUID) {
        var current = snapshots()
        let existing = current[locationID.uuidString]
        let failureCount = min((existing?.failureCount ?? 0) + 1, 8)
        let retryDelay = retryDelay(for: error, failureCount: failureCount)
        let fallbackSnapshot = existing?.snapshot ?? FlightSnapshot.empty(
            center: SavedLocation.defaults.first?.coordinate ?? Coordinate(latitude: 0, longitude: 0),
            radiusKilometers: AppConfiguration.defaultRadiusKilometers,
            attribution: "No provider data"
        )

        current[locationID.uuidString] = CachedFlightSnapshot(
            locationID: locationID,
            snapshot: fallbackSnapshot,
            lastError: error,
            failureCount: failureCount,
            nextRetryAfter: Date().addingTimeInterval(retryDelay)
        )
        saveSnapshots(current)
    }

    func canRefresh(locationID: UUID, now: Date = Date()) -> Bool {
        guard let cached = loadSnapshot(for: locationID) else {
            return true
        }

        if let nextRetryAfter = cached.nextRetryAfter, nextRetryAfter > now {
            return false
        }

        return now.timeIntervalSince(cached.snapshot.fetchedAt) >= AppConfiguration.minimumNetworkRefreshSpacing
    }

    func clear() {
        defaults.removeObject(forKey: AppGroupKeys.cachedSnapshots)
        defaults.synchronize()
    }

    private func snapshots() -> [String: CachedFlightSnapshot] {
        guard let data = defaults.data(forKey: AppGroupKeys.cachedSnapshots) else {
            return [:]
        }

        let decoder = PropertyListDecoder()
        return (try? decoder.decode([String: CachedFlightSnapshot].self, from: data)) ?? [:]
    }

    private func saveSnapshots(_ snapshots: [String: CachedFlightSnapshot]) {
        let encoder = PropertyListEncoder()
        if let data = try? encoder.encode(snapshots) {
            defaults.set(data, forKey: AppGroupKeys.cachedSnapshots)
            defaults.synchronize()
        }
    }

    private func retryDelay(for error: FlightDataError, failureCount: Int) -> TimeInterval {
        if case .rateLimited(let retryAfter) = error, let retryAfter {
            return max(retryAfter, AppConfiguration.widgetRefreshInterval)
        }

        let base = AppConfiguration.widgetRefreshInterval
        let multiplier = pow(2.0, Double(max(0, failureCount - 1)))
        return min(base * multiplier, 6 * 60 * 60)
    }
}
