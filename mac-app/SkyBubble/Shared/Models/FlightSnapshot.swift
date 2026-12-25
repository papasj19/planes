import Foundation

struct FlightSnapshot: Codable, Hashable, Sendable {
    let center: Coordinate
    let radiusKilometers: Double
    let aircraft: [AircraftPosition]
    let observedAt: Date
    let fetchedAt: Date
    let attribution: String
    let coverageNote: String?
}

extension FlightSnapshot {
    var airborneAircraft: [AircraftPosition] {
        aircraft.filter { $0.onGround != true }
    }

    var airborneCount: Int {
        airborneAircraft.count
    }

    static func empty(
        center: Coordinate,
        radiusKilometers: Double,
        observedAt: Date = Date(),
        fetchedAt: Date = Date(),
        attribution: String = "Mock data"
    ) -> FlightSnapshot {
        FlightSnapshot(
            center: center,
            radiusKilometers: radiusKilometers,
            aircraft: [],
            observedAt: observedAt,
            fetchedAt: fetchedAt,
            attribution: attribution,
            coverageNote: "Coverage and latency vary by region."
        )
    }
}

