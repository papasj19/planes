import XCTest

final class ProviderDecodingTests: XCTestCase {
    func testDecodesNormalizedProxyResponseWithOptionalFields() throws {
        let data = Data(proxyJSON.utf8)
        let response = try JSONDecoder.skyBubble.decode(ProxyFlightResponse.self, from: data)
        let snapshot = try response.flightSnapshot(
            fetchedAt: Date(timeIntervalSince1970: 1_786_000_200)
        )

        XCTAssertEqual(snapshot.center, Coordinate(latitude: 41.3874, longitude: 2.1686))
        XCTAssertEqual(snapshot.radiusKilometers, 50)
        XCTAssertEqual(snapshot.aircraft.count, 2)
        XCTAssertEqual(snapshot.aircraft.first?.callsign, "ABC123")
        XCTAssertNil(snapshot.aircraft.last?.altitudeMeters)
        XCTAssertEqual(snapshot.attribution, "Example Provider")
    }

    func testInvalidAndMissingCoordinatesAreRejectedDuringDecodingNormalization() throws {
        let data = Data(invalidCoordinateJSON.utf8)
        let response = try JSONDecoder.skyBubble.decode(ProxyFlightResponse.self, from: data)
        let snapshot = try response.flightSnapshot()

        XCTAssertEqual(snapshot.aircraft.map(\.id), ["valid"])
    }

    func testNoAircraftFoundIsSuccessfulEmptySnapshot() throws {
        let data = Data(emptyJSON.utf8)
        let response = try JSONDecoder.skyBubble.decode(ProxyFlightResponse.self, from: data)
        let snapshot = try response.flightSnapshot()

        XCTAssertTrue(snapshot.aircraft.isEmpty)
        XCTAssertEqual(snapshot.coverageNote, "No traffic in mock area.")
    }

    private var proxyJSON: String {
        """
        {
          "center": { "latitude": 41.3874, "longitude": 2.1686 },
          "radius_km": 50,
          "observed_at": "2026-08-01T15:30:00Z",
          "aircraft": [
            {
              "id": "provider-1",
              "callsign": "ABC123",
              "latitude": 41.51,
              "longitude": 2.04,
              "altitude_m": 9200,
              "ground_speed_mps": 220,
              "heading_degrees": 184,
              "on_ground": false,
              "last_contact": "2026-08-01T15:29:48Z"
            },
            {
              "id": "provider-2",
              "latitude": 41.40,
              "longitude": 2.18,
              "on_ground": false,
              "last_contact": "2026-08-01T15:29:40Z"
            }
          ],
          "attribution": "Example Provider",
          "coverage_note": "Coverage varies."
        }
        """
    }

    private var invalidCoordinateJSON: String {
        """
        {
          "center": { "latitude": 41.3874, "longitude": 2.1686 },
          "radius_km": 50,
          "observed_at": "2026-08-01T15:30:00Z",
          "aircraft": [
            { "id": "missing", "longitude": 2.04, "on_ground": false },
            { "id": "invalid", "latitude": 95.0, "longitude": 2.0, "on_ground": false },
            { "id": "valid", "latitude": 41.40, "longitude": 2.18, "on_ground": false }
          ],
          "attribution": "Example Provider"
        }
        """
    }

    private var emptyJSON: String {
        """
        {
          "center": { "latitude": 41.3874, "longitude": 2.1686 },
          "radius_km": 50,
          "observed_at": "2026-08-01T15:30:00Z",
          "aircraft": [],
          "attribution": "Example Provider",
          "coverage_note": "No traffic in mock area."
        }
        """
    }
}

