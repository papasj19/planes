import Foundation

struct MockFlightDataProvider: FlightDataProviding {
    private let bundle: Bundle
    private let fixtureNames = [
        "barcelona_flights",
        "london_flights",
        "new_york_flights",
        "tokyo_flights"
    ]

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func aircraft(
        near center: Coordinate,
        radiusKilometers: Double
    ) async throws -> FlightSnapshot {
        guard center.isValid else {
            throw FlightDataError.invalidCoordinates
        }

        let fetchedAt = Date()
        let records = loadFixtureSnapshots().flatMap { snapshot -> [AircraftPosition] in
            retimed(snapshot: snapshot, fetchedAt: fetchedAt).aircraft
        }

        let providerRecords = records.map {
            ProviderAircraftRecord(
                id: $0.id,
                callsign: $0.callsign,
                latitude: $0.coordinate.latitude,
                longitude: $0.coordinate.longitude,
                altitudeMeters: $0.altitudeMeters,
                groundSpeedMetersPerSecond: $0.groundSpeedMetersPerSecond,
                headingDegrees: $0.headingDegrees,
                onGround: $0.onGround,
                lastContact: $0.lastContact
            )
        }

        return try AircraftFilter.normalizedSnapshot(
            center: center,
            radiusKilometers: radiusKilometers,
            observedAt: fetchedAt.addingTimeInterval(-6 * 60),
            fetchedAt: fetchedAt,
            records: providerRecords,
            attribution: "Fictional mock flight data",
            coverageNote: "Mock fixtures are fictional and not live aircraft."
        )
    }

    private func loadFixtureSnapshots() -> [FlightSnapshot] {
        let decoded = fixtureNames.compactMap { name -> FlightSnapshot? in
            guard let url = bundle.url(forResource: name, withExtension: "json") else {
                return nil
            }

            guard let data = try? Data(contentsOf: url) else {
                return nil
            }

            guard let response = try? JSONDecoder.skyBubble.decode(ProxyFlightResponse.self, from: data) else {
                return nil
            }

            return try? response.flightSnapshot()
        }

        return decoded.isEmpty ? MockPreviewData.fixtureSnapshots : decoded
    }

    private func retimed(snapshot: FlightSnapshot, fetchedAt: Date) -> FlightSnapshot {
        let offset = fetchedAt.addingTimeInterval(-6 * 60).timeIntervalSince(snapshot.observedAt)
        let aircraft = snapshot.aircraft.map { position in
            AircraftPosition(
                id: position.id,
                callsign: position.callsign,
                coordinate: position.coordinate,
                altitudeMeters: position.altitudeMeters,
                groundSpeedMetersPerSecond: position.groundSpeedMetersPerSecond,
                headingDegrees: position.headingDegrees,
                onGround: position.onGround,
                lastContact: position.lastContact?.addingTimeInterval(offset)
            )
        }

        return FlightSnapshot(
            center: snapshot.center,
            radiusKilometers: snapshot.radiusKilometers,
            aircraft: aircraft,
            observedAt: fetchedAt.addingTimeInterval(-6 * 60),
            fetchedAt: fetchedAt,
            attribution: snapshot.attribution,
            coverageNote: snapshot.coverageNote
        )
    }
}

enum MockPreviewData {
    static let barcelonaLocation = SavedLocation.barcelona

    static var zeroSnapshot: FlightSnapshot {
        FlightSnapshot.empty(
            center: SavedLocation.barcelona.coordinate,
            radiusKilometers: 50,
            observedAt: Date().addingTimeInterval(-5 * 60),
            fetchedAt: Date(),
            attribution: "Fictional mock flight data"
        )
    }

    static var oneSnapshot: FlightSnapshot {
        snapshot(count: 1, radius: 50)
    }

    static var twelveSnapshot: FlightSnapshot {
        snapshot(count: 12, radius: 50)
    }

    static var denseSnapshot: FlightSnapshot {
        snapshot(count: 32, radius: 80)
    }

    static var staleSnapshot: FlightSnapshot {
        let base = snapshot(count: 8, radius: 50)
        let staleDate = Date().addingTimeInterval(-90 * 60)
        return FlightSnapshot(
            center: base.center,
            radiusKilometers: base.radiusKilometers,
            aircraft: base.aircraft,
            observedAt: staleDate,
            fetchedAt: staleDate.addingTimeInterval(60),
            attribution: base.attribution,
            coverageNote: base.coverageNote
        )
    }

    static var fixtureSnapshots: [FlightSnapshot] {
        [
            snapshot(center: SavedLocation.barcelona.coordinate, radius: 80, count: 14, prefix: "SBC"),
            snapshot(center: SavedLocation.london.coordinate, radius: 90, count: 12, prefix: "SBL"),
            snapshot(center: SavedLocation.newYork.coordinate, radius: 100, count: 15, prefix: "SBN"),
            snapshot(center: SavedLocation.tokyo.coordinate, radius: 90, count: 13, prefix: "SBT")
        ]
    }

    private static func snapshot(count: Int, radius: Double) -> FlightSnapshot {
        snapshot(center: SavedLocation.barcelona.coordinate, radius: radius, count: count, prefix: "SBP")
    }

    private static func snapshot(
        center: Coordinate,
        radius: Double,
        count: Int,
        prefix: String
    ) -> FlightSnapshot {
        let observedAt = Date().addingTimeInterval(-6 * 60)
        let aircraft = (0..<count).map { index in
            let angle = Double(index) / Double(max(1, count)) * 2 * Double.pi
            let distance = radius * (0.18 + 0.72 * Double((index % 7) + 1) / 8.0)
            let latitudeOffset = distance * cos(angle) / 111.0
            let longitudeScale = max(0.2, cos(center.latitude * Double.pi / 180))
            let longitudeOffset = distance * sin(angle) / (111.0 * longitudeScale)

            return AircraftPosition(
                id: "\(prefix)-\(100 + index)",
                callsign: "\(prefix)\(100 + index)",
                coordinate: Coordinate(
                    latitude: center.latitude + latitudeOffset,
                    longitude: GeoCalculator.normalizeLongitude(center.longitude + longitudeOffset)
                ),
                altitudeMeters: Double(4_000 + index * 280),
                groundSpeedMetersPerSecond: Double(180 + index * 3),
                headingDegrees: Double((index * 29) % 360),
                onGround: false,
                lastContact: observedAt.addingTimeInterval(Double(-index * 8))
            )
        }

        return FlightSnapshot(
            center: center,
            radiusKilometers: radius,
            aircraft: aircraft,
            observedAt: observedAt,
            fetchedAt: Date(),
            attribution: "Fictional mock flight data",
            coverageNote: "Mock fixtures are fictional and not live aircraft."
        )
    }
}

