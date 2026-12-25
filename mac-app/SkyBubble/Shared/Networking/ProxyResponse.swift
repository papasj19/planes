import Foundation

struct ProxyFlightResponse: Decodable, Sendable {
    let center: Coordinate
    let radiusKm: Double
    let observedAt: Date
    let aircraft: [ProxyAircraft]
    let attribution: String
    let coverageNote: String?

    func flightSnapshot(fetchedAt: Date = Date()) throws -> FlightSnapshot {
        try AircraftFilter.normalizedSnapshot(
            center: center,
            radiusKilometers: radiusKm,
            observedAt: observedAt,
            fetchedAt: fetchedAt,
            records: aircraft.map { $0.providerRecord },
            attribution: attribution,
            coverageNote: coverageNote,
            options: .unfiltered(referenceDate: fetchedAt)
        )
    }
}

struct ProxyAircraft: Decodable, Sendable {
    let id: String
    let callsign: String?
    let latitude: Double?
    let longitude: Double?
    let altitudeM: Double?
    let groundSpeedMps: Double?
    let headingDegrees: Double?
    let onGround: Bool?
    let lastContact: Date?

    var providerRecord: ProviderAircraftRecord {
        ProviderAircraftRecord(
            id: id,
            callsign: callsign,
            latitude: latitude,
            longitude: longitude,
            altitudeMeters: altitudeM,
            groundSpeedMetersPerSecond: groundSpeedMps,
            headingDegrees: headingDegrees,
            onGround: onGround,
            lastContact: lastContact
        )
    }
}

