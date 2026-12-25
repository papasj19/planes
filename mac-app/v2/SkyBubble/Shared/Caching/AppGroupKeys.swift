import Foundation

enum AppGroupKeys {
    static let savedLocations = "SkyBubble.savedLocations"
    static let cachedSnapshots = "SkyBubble.cachedSnapshots"
    static let userPreferences = "SkyBubble.userPreferences"
    static let lastRefreshStarts = "SkyBubble.lastRefreshStarts"
}

enum AppGroupUserDefaults {
    static var shared: UserDefaults {
        UserDefaults(suiteName: AppConfiguration.appGroupIdentifier) ?? .standard
    }

    static var sharedContainer: UserDefaultsContainer {
        UserDefaultsContainer(shared)
    }
}

final class UserDefaultsContainer: @unchecked Sendable {
    let defaults: UserDefaults

    init(_ defaults: UserDefaults) {
        self.defaults = defaults
    }
}
