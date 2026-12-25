import Foundation

actor FlightRefreshCoordinator {
    private var inFlight: [UUID: Task<FlightSnapshot, Error>] = [:]

    func refresh(
        location: SavedLocation,
        provider: any FlightDataProviding,
        cache: FlightSnapshotCache,
        options: AircraftFilterOptions
    ) async throws -> FlightSnapshot {
        if let existing = inFlight[location.id] {
            return try await existing.value
        }

        let task = Task<FlightSnapshot, Error> {
            let rawSnapshot = try await provider.aircraft(
                near: location.coordinate,
                radiusKilometers: location.radiusKilometers
            )
            let filtered = AircraftFilter.filteredSnapshot(rawSnapshot, options: options)
            await cache.save(snapshot: filtered, for: location.id)
            return filtered
        }

        inFlight[location.id] = task
        defer {
            inFlight[location.id] = nil
        }

        do {
            return try await task.value
        } catch {
            let typedError = (error as? FlightDataError) ?? .providerUnavailable
            await cache.recordFailure(typedError, for: location.id)
            throw typedError
        }
    }
}

