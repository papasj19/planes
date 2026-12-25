import Foundation

actor FlightRefreshCoordinator {
    private var inFlight: [FlightRequestIdentity: Task<FlightSnapshot, Error>] = [:]

    func refresh(
        location: SavedLocation,
        identity: FlightRequestIdentity,
        provider: any FlightDataProviding,
        cache: FlightSnapshotCache,
        options: AircraftFilterOptions,
        now: Date = Date()
    ) async throws -> FlightSnapshot {
        if let existing = inFlight[identity] {
            return try await existing.value
        }
        guard await cache.canRefresh(identity: identity, now: now) else {
            throw FlightDataError.rateLimited(retryAfter: await cache.retryAfter(for: identity, now: now))
        }

        let task = Task<FlightSnapshot, Error> {
            let rawSnapshot = try await provider.aircraft(
                near: location.coordinate,
                radiusKilometers: location.radiusKilometers
            )
            let filtered = AircraftFilter.filteredSnapshot(rawSnapshot, options: options)
            await cache.save(snapshot: filtered, for: identity)
            return filtered
        }

        inFlight[identity] = task
        defer {
            inFlight[identity] = nil
        }

        do {
            return try await task.value
        } catch {
            let typedError = (error as? FlightDataError) ?? .providerUnavailable
            await cache.recordFailure(typedError, for: identity, now: now)
            throw typedError
        }
    }
}
