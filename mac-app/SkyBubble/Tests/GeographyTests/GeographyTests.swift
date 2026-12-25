import XCTest

final class GeographyTests: XCTestCase {
    private let referenceDate = Date(timeIntervalSince1970: 1_786_000_000)

    func testAircraftInsideRadius() {
        let center = Coordinate(latitude: 41.3874, longitude: 2.1686)
        let aircraft = makeAircraft(
            id: "inside",
            latitude: 41.5100,
            longitude: 2.0400
        )

        let filtered = AircraftFilter.filter(
            [aircraft],
            center: center,
            radiusKilometers: 50,
            observedAt: referenceDate,
            options: options()
        )

        XCTAssertEqual(filtered.map(\.id), ["inside"])
    }

    func testAircraftOutsideRadiusButInsideBoundingBoxIsExcluded() throws {
        let center = Coordinate(latitude: 0, longitude: 0)
        let box = try GeoCalculator.boundingBox(center: center, radiusKilometers: 100)
        let cornerAircraft = makeAircraft(
            id: "corner",
            latitude: 0.85,
            longitude: 0.85
        )

        XCTAssertTrue(box.contains(cornerAircraft.coordinate))
        XCTAssertGreaterThan(
            GeoCalculator.distanceKilometers(from: center, to: cornerAircraft.coordinate),
            100
        )

        let filtered = AircraftFilter.filter(
            [cornerAircraft],
            center: center,
            radiusKilometers: 100,
            observedAt: referenceDate,
            options: options()
        )

        XCTAssertTrue(filtered.isEmpty)
    }

    func testCoordinatesNearInternationalDateLine() throws {
        let center = Coordinate(latitude: 0, longitude: 179.8)
        let wrapped = makeAircraft(
            id: "wrapped",
            latitude: 0,
            longitude: -179.8
        )
        let box = try GeoCalculator.boundingBox(center: center, radiusKilometers: 100)

        XCTAssertEqual(box.longitudeRanges.count, 2)
        XCTAssertTrue(box.contains(wrapped.coordinate))

        let filtered = AircraftFilter.filter(
            [wrapped],
            center: center,
            radiusKilometers: 100,
            observedAt: referenceDate,
            options: options()
        )

        XCTAssertEqual(filtered.map(\.id), ["wrapped"])
    }

    func testCoordinatesNearPoles() throws {
        let center = Coordinate(latitude: 89.6, longitude: 45)
        let polarAircraft = makeAircraft(
            id: "polar",
            latitude: 89.7,
            longitude: -135
        )
        let box = try GeoCalculator.boundingBox(center: center, radiusKilometers: 80)

        XCTAssertEqual(box.maximumLatitude, 90)
        XCTAssertEqual(box.longitudeRanges, [LongitudeRange(minimum: -180, maximum: 180)])
        XCTAssertTrue(box.contains(polarAircraft.coordinate))

        let filtered = AircraftFilter.filter(
            [polarAircraft],
            center: center,
            radiusKilometers: 80,
            observedAt: referenceDate,
            options: options()
        )

        XCTAssertEqual(filtered.map(\.id), ["polar"])
    }

    func testMissingCoordinatesAreRemoved() throws {
        let snapshot = try AircraftFilter.normalizedSnapshot(
            center: Coordinate(latitude: 41.3874, longitude: 2.1686),
            radiusKilometers: 50,
            observedAt: referenceDate,
            fetchedAt: referenceDate,
            records: [
                ProviderAircraftRecord(
                    id: "missing",
                    callsign: nil,
                    latitude: nil,
                    longitude: 2.0,
                    altitudeMeters: nil,
                    groundSpeedMetersPerSecond: nil,
                    headingDegrees: nil,
                    onGround: false,
                    lastContact: referenceDate
                )
            ],
            attribution: "Test",
            coverageNote: nil,
            options: options()
        )

        XCTAssertTrue(snapshot.aircraft.isEmpty)
    }

    func testDuplicateAircraftUsesLatestContact() {
        let center = Coordinate(latitude: 41.3874, longitude: 2.1686)
        let older = makeAircraft(
            id: "duplicate",
            latitude: 41.40,
            longitude: 2.17,
            callsign: "OLD",
            lastContact: referenceDate.addingTimeInterval(-90)
        )
        let newer = makeAircraft(
            id: "duplicate",
            latitude: 41.41,
            longitude: 2.18,
            callsign: "NEW",
            lastContact: referenceDate.addingTimeInterval(-10)
        )

        let filtered = AircraftFilter.filter(
            [older, newer],
            center: center,
            radiusKilometers: 50,
            observedAt: referenceDate,
            options: options()
        )

        XCTAssertEqual(filtered.count, 1)
        XCTAssertEqual(filtered.first?.callsign, "NEW")
    }

    func testStaleRecordsAreRemoved() {
        let center = Coordinate(latitude: 41.3874, longitude: 2.1686)
        let stale = makeAircraft(
            id: "stale",
            latitude: 41.40,
            longitude: 2.17,
            lastContact: referenceDate.addingTimeInterval(-30 * 60)
        )

        let filtered = AircraftFilter.filter(
            [stale],
            center: center,
            radiusKilometers: 50,
            observedAt: referenceDate,
            options: AircraftFilterOptions(
                referenceDate: referenceDate,
                staleThreshold: 10 * 60,
                excludeGroundAircraft: true,
                altitudeFilter: nil
            )
        )

        XCTAssertTrue(filtered.isEmpty)
    }

    func testGroundAircraftFilteringDefaultsToExcluded() {
        let center = Coordinate(latitude: 41.3874, longitude: 2.1686)
        let ground = makeAircraft(
            id: "ground",
            latitude: 41.40,
            longitude: 2.17,
            onGround: true
        )

        let excluded = AircraftFilter.filter(
            [ground],
            center: center,
            radiusKilometers: 50,
            observedAt: referenceDate,
            options: options(excludeGround: true)
        )
        let included = AircraftFilter.filter(
            [ground],
            center: center,
            radiusKilometers: 50,
            observedAt: referenceDate,
            options: options(excludeGround: false)
        )

        XCTAssertTrue(excluded.isEmpty)
        XCTAssertEqual(included.map(\.id), ["ground"])
    }

    func testAltitudeFilterExcludesAircraftOutsideConfiguredBand() {
        let center = Coordinate(latitude: 41.3874, longitude: 2.1686)
        let low = makeAircraft(
            id: "low",
            latitude: 41.40,
            longitude: 2.17,
            altitudeMeters: 1_000
        )
        let cruise = makeAircraft(
            id: "cruise",
            latitude: 41.41,
            longitude: 2.18,
            altitudeMeters: 9_000
        )

        let filtered = AircraftFilter.filter(
            [low, cruise],
            center: center,
            radiusKilometers: 50,
            observedAt: referenceDate,
            options: AircraftFilterOptions(
                referenceDate: referenceDate,
                staleThreshold: 20 * 60,
                excludeGroundAircraft: true,
                altitudeFilter: AltitudeFilter(minimumMeters: 5_000, maximumMeters: 12_000)
            )
        )

        XCTAssertEqual(filtered.map(\.id), ["cruise"])
    }

    func testKilometreAndMileConversions() {
        XCTAssertEqual(100.0.kilometersToMiles, 62.13711922, accuracy: 0.0001)
        XCTAssertEqual(62.13711922.milesToKilometers, 100.0, accuracy: 0.0001)
    }

    private func makeAircraft(
        id: String,
        latitude: Double,
        longitude: Double,
        callsign: String? = nil,
        altitudeMeters: Double = 9_000,
        onGround: Bool = false,
        lastContact: Date? = nil
    ) -> AircraftPosition {
        AircraftPosition(
            id: id,
            callsign: callsign,
            coordinate: Coordinate(latitude: latitude, longitude: longitude),
            altitudeMeters: altitudeMeters,
            groundSpeedMetersPerSecond: 220,
            headingDegrees: 180,
            onGround: onGround,
            lastContact: lastContact ?? referenceDate.addingTimeInterval(-60)
        )
    }

    private func options(excludeGround: Bool = true) -> AircraftFilterOptions {
        AircraftFilterOptions(
            referenceDate: referenceDate,
            staleThreshold: 20 * 60,
            excludeGroundAircraft: excludeGround,
            altitudeFilter: nil
        )
    }
}
