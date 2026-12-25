import Foundation

enum SkyBubbleDateFormatting {
    static let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    static let fallbackISO8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static func relativeUpdateText(from date: Date, referenceDate: Date = Date()) -> String {
        let seconds = max(0, Int(referenceDate.timeIntervalSince(date)))

        if seconds < 60 {
            return "Updated just now"
        }

        let minutes = seconds / 60
        if minutes < 60 {
            return "Updated \(minutes) min ago"
        }

        let hours = minutes / 60
        if hours < 24 {
            return "Updated \(hours) hr ago"
        }

        let days = hours / 24
        return "Updated \(days) d ago"
    }

    static func timestampText(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
}

extension JSONDecoder {
    static var skyBubble: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)

            if let date = SkyBubbleDateFormatting.iso8601Formatter.date(from: value) {
                return date
            }

            if let date = SkyBubbleDateFormatting.fallbackISO8601Formatter.date(from: value) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid ISO-8601 date"
            )
        }
        return decoder
    }
}

extension JSONEncoder {
    static var skyBubble: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

