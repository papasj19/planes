import AppIntents
import Foundation

struct SavedLocationEntity: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Saved Location")
    static var defaultQuery = SavedLocationEntityQuery()

    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
    let radiusKilometers: Double

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }

    var savedLocation: SavedLocation? {
        guard let uuid = UUID(uuidString: id) else {
            return nil
        }

        return SavedLocation(
            id: uuid,
            name: name,
            latitude: latitude,
            longitude: longitude,
            radiusKilometers: radiusKilometers
        )
    }

    init(location: SavedLocation) {
        self.id = location.id.uuidString
        self.name = location.name
        self.latitude = location.latitude
        self.longitude = location.longitude
        self.radiusKilometers = location.radiusKilometers
    }
}

struct SavedLocationEntityQuery: EntityQuery {
    func entities(for identifiers: [SavedLocationEntity.ID]) async throws -> [SavedLocationEntity] {
        let locations = await SavedLocationStore().load()
        return locations
            .filter { identifiers.contains($0.id.uuidString) }
            .map(SavedLocationEntity.init(location:))
    }

    func suggestedEntities() async throws -> [SavedLocationEntity] {
        let locations = await SavedLocationStore().seedDefaultsIfNeeded()
        return locations.map(SavedLocationEntity.init(location:))
    }

    func defaultResult() async -> SavedLocationEntity? {
        let locations = await SavedLocationStore().seedDefaultsIfNeeded()
        return locations.first.map(SavedLocationEntity.init(location:))
    }
}

struct FlightWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "SkyBubble Location"
    static var description = IntentDescription("Choose a saved location for the SkyBubble widget.")

    @Parameter(title: "Location")
    var location: SavedLocationEntity?

    static var parameterSummary: some ParameterSummary {
        Summary("Show \(\.$location)")
    }
}

