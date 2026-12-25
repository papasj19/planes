import Foundation

actor SavedLocationStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaultsContainer = AppGroupUserDefaults.sharedContainer) {
        self.defaults = defaults.defaults
    }

    func load() -> [SavedLocation] {
        guard let data = defaults.data(forKey: AppGroupKeys.savedLocations) else {
            return SavedLocation.defaults
        }

        let decoder = JSONDecoder.skyBubble
        let decoded = try? decoder.decode([SavedLocation].self, from: data)
        return decoded?.isEmpty == false ? decoded ?? SavedLocation.defaults : SavedLocation.defaults
    }

    func save(_ locations: [SavedLocation]) {
        let encoder = JSONEncoder.skyBubble
        if let data = try? encoder.encode(locations) {
            defaults.set(data, forKey: AppGroupKeys.savedLocations)
            defaults.synchronize()
        }
    }

    func upsert(_ location: SavedLocation) -> [SavedLocation] {
        var locations = load()
        if let index = locations.firstIndex(where: { $0.id == location.id }) {
            locations[index] = location
        } else {
            locations.append(location)
        }
        locations.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        save(locations)
        return locations
    }

    func seedDefaultsIfNeeded() -> [SavedLocation] {
        let locations = load()
        if defaults.data(forKey: AppGroupKeys.savedLocations) == nil {
            save(locations)
        }
        return locations
    }
}
