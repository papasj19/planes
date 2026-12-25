import Foundation

struct UserPreferences: Codable, Hashable, Sendable {
    var selectedLocationID: UUID?
    var displayUnit: DisplayUnit
    var excludeGroundAircraft: Bool
    var altitudeFilter: AltitudeFilter?
    var staleRecordThresholdMinutes: Double
    var dataProviderMode: DataProviderMode
    var backendBaseURLString: String
    var directDevelopmentBaseURLString: String
    var directDevelopmentLicenceConfirmed: Bool

    static let defaults = UserPreferences(
        selectedLocationID: SavedLocation.barcelona.id,
        displayUnit: .kilometers,
        excludeGroundAircraft: true,
        altitudeFilter: nil,
        staleRecordThresholdMinutes: 20,
        dataProviderMode: .mock,
        backendBaseURLString: "https://api.example.com",
        directDevelopmentBaseURLString: "https://api.example.com",
        directDevelopmentLicenceConfirmed: false
    )

    var staleRecordThreshold: TimeInterval {
        max(1, staleRecordThresholdMinutes) * 60
    }

    func filterOptions(referenceDate: Date = Date()) -> AircraftFilterOptions {
        AircraftFilterOptions(
            referenceDate: referenceDate,
            staleThreshold: staleRecordThreshold,
            excludeGroundAircraft: excludeGroundAircraft,
            altitudeFilter: altitudeFilter
        )
    }
}

enum PreferencesStorage {
    static func load(defaults: UserDefaults = AppGroupUserDefaults.shared) -> UserPreferences {
        guard let data = defaults.data(forKey: AppGroupKeys.userPreferences) else {
            return .defaults
        }

        let decoder = JSONDecoder.skyBubble
        return (try? decoder.decode(UserPreferences.self, from: data)) ?? .defaults
    }

    static func save(_ preferences: UserPreferences, defaults: UserDefaults = AppGroupUserDefaults.shared) {
        let encoder = JSONEncoder.skyBubble
        if let data = try? encoder.encode(preferences) {
            defaults.set(data, forKey: AppGroupKeys.userPreferences)
            defaults.synchronize()
        }
    }
}
