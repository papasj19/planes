import Foundation

struct SavedLocation: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var latitude: Double
    var longitude: Double
    var radiusKilometers: Double
}

extension SavedLocation {
    var coordinate: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }

    static let barcelona = SavedLocation(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000001") ?? UUID(),
        name: "Barcelona",
        latitude: 41.3874,
        longitude: 2.1686,
        radiusKilometers: 50
    )

    static let london = SavedLocation(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000002") ?? UUID(),
        name: "London",
        latitude: 51.5072,
        longitude: -0.1276,
        radiusKilometers: 75
    )

    static let newYork = SavedLocation(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000003") ?? UUID(),
        name: "New York",
        latitude: 40.7128,
        longitude: -74.0060,
        radiusKilometers: 80
    )

    static let tokyo = SavedLocation(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000004") ?? UUID(),
        name: "Tokyo",
        latitude: 35.6762,
        longitude: 139.6503,
        radiusKilometers: 70
    )

    static let defaults: [SavedLocation] = [.barcelona, .london, .newYork, .tokyo]
}

