import Foundation
import os

enum SkyBubbleLog {
    private static let logger = Logger(subsystem: AppConfiguration.appBundleIdentifier, category: "SkyBubble")

    static func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    static func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }

    static func redactedHeader(_ value: String?) -> String {
        guard value?.isEmpty == false else {
            return "<none>"
        }
        return "<redacted>"
    }
}

