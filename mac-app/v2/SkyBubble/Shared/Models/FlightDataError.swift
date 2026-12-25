import Foundation

enum FlightDataError: Error, Codable, Hashable, Sendable {
    case noConfiguredLocation
    case invalidCoordinates
    case authenticationFailure
    case licenseNotConfigured
    case rateLimited(retryAfter: TimeInterval?)
    case networkUnavailable
    case timeout
    case invalidServerResponse(String)
    case providerUnavailable
    case noCoverage
    case noAircraftFound
    case cachedDataStale
    case offlineWithCachedData

    private enum CodingKeys: String, CodingKey {
        case type
        case detail
        case retryAfter
    }

    private enum ErrorType: String, Codable {
        case noConfiguredLocation
        case invalidCoordinates
        case authenticationFailure
        case licenseNotConfigured
        case rateLimited
        case networkUnavailable
        case timeout
        case invalidServerResponse
        case providerUnavailable
        case noCoverage
        case noAircraftFound
        case cachedDataStale
        case offlineWithCachedData
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(ErrorType.self, forKey: .type)

        switch type {
        case .noConfiguredLocation:
            self = .noConfiguredLocation
        case .invalidCoordinates:
            self = .invalidCoordinates
        case .authenticationFailure:
            self = .authenticationFailure
        case .licenseNotConfigured:
            self = .licenseNotConfigured
        case .rateLimited:
            self = .rateLimited(retryAfter: try container.decodeIfPresent(TimeInterval.self, forKey: .retryAfter))
        case .networkUnavailable:
            self = .networkUnavailable
        case .timeout:
            self = .timeout
        case .invalidServerResponse:
            self = .invalidServerResponse(try container.decodeIfPresent(String.self, forKey: .detail) ?? "Invalid server response")
        case .providerUnavailable:
            self = .providerUnavailable
        case .noCoverage:
            self = .noCoverage
        case .noAircraftFound:
            self = .noAircraftFound
        case .cachedDataStale:
            self = .cachedDataStale
        case .offlineWithCachedData:
            self = .offlineWithCachedData
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .noConfiguredLocation:
            try container.encode(ErrorType.noConfiguredLocation, forKey: .type)
        case .invalidCoordinates:
            try container.encode(ErrorType.invalidCoordinates, forKey: .type)
        case .authenticationFailure:
            try container.encode(ErrorType.authenticationFailure, forKey: .type)
        case .licenseNotConfigured:
            try container.encode(ErrorType.licenseNotConfigured, forKey: .type)
        case .rateLimited(let retryAfter):
            try container.encode(ErrorType.rateLimited, forKey: .type)
            try container.encodeIfPresent(retryAfter, forKey: .retryAfter)
        case .networkUnavailable:
            try container.encode(ErrorType.networkUnavailable, forKey: .type)
        case .timeout:
            try container.encode(ErrorType.timeout, forKey: .type)
        case .invalidServerResponse(let detail):
            try container.encode(ErrorType.invalidServerResponse, forKey: .type)
            try container.encode(detail, forKey: .detail)
        case .providerUnavailable:
            try container.encode(ErrorType.providerUnavailable, forKey: .type)
        case .noCoverage:
            try container.encode(ErrorType.noCoverage, forKey: .type)
        case .noAircraftFound:
            try container.encode(ErrorType.noAircraftFound, forKey: .type)
        case .cachedDataStale:
            try container.encode(ErrorType.cachedDataStale, forKey: .type)
        case .offlineWithCachedData:
            try container.encode(ErrorType.offlineWithCachedData, forKey: .type)
        }
    }
}

extension FlightDataError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .noConfiguredLocation:
            return "Choose a saved location first."
        case .invalidCoordinates:
            return "The selected coordinates are invalid."
        case .authenticationFailure:
            return "The data provider rejected authentication."
        case .licenseNotConfigured:
            return "A suitable data-provider licence has not been configured."
        case .rateLimited(let retryAfter):
            if let retryAfter {
                return "Rate limited. Try again in \(Int(retryAfter / 60)) min."
            }
            return "Rate limited. Try again later."
        case .networkUnavailable:
            return "Network unavailable."
        case .timeout:
            return "The data request timed out."
        case .invalidServerResponse(let detail):
            return detail
        case .providerUnavailable:
            return "The data provider is unavailable."
        case .noCoverage:
            return "No coverage is available for this area."
        case .noAircraftFound:
            return "No aircraft found."
        case .cachedDataStale:
            return "Cached data is stale."
        case .offlineWithCachedData:
            return "Offline. Showing cached data."
        }
    }
}
