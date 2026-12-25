import Foundation

struct AircraftPosition: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let callsign: String?
    let coordinate: Coordinate
    let altitudeMeters: Double?
    let groundSpeedMetersPerSecond: Double?
    let headingDegrees: Double?
    let onGround: Bool?
    let lastContact: Date?
}

extension AircraftPosition {
    var displayName: String {
        let trimmed = callsign?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed ?? id : "Aircraft \(id)"
    }
}

