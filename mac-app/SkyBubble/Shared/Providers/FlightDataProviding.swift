import Foundation

protocol FlightDataProviding: Sendable {
    func aircraft(
        near center: Coordinate,
        radiusKilometers: Double
    ) async throws -> FlightSnapshot
}

