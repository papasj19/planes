import Foundation

enum AppConfiguration {
    static let appBundleIdentifier = "com.example.SkyBubble"
    static let widgetBundleIdentifier = "com.example.SkyBubble.Widget"
    static let appGroupIdentifier = "TEAM_ID.group.com.example.SkyBubble"

    static let productionProxyPath = "/v1/aircraft/nearby"

    static let minimumRadiusKilometers = 10.0
    static let maximumRadiusKilometers = 250.0
    static let defaultRadiusKilometers = 50.0

    static let defaultStaleRecordThreshold: TimeInterval = 20 * 60
    static let widgetRefreshInterval: TimeInterval = 20 * 60
    static let minimumNetworkRefreshSpacing: TimeInterval = 8 * 60
    static let requestTimeout: TimeInterval = 20
    static let maximumResponseBytes = 1_500_000

    static let informationalDisclaimer = "For informational purposes only. Coverage, accuracy, and latency vary."
    static let defaultCoverageNote = "Coverage and latency vary by region."

    static let developmentCredentialService = "com.example.SkyBubble.development-provider"
    static let developmentCredentialAccount = "developer-api-token"
}

