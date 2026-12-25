import Foundation

enum DisplayUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case kilometers
    case miles

    var id: String { rawValue }

    var title: String {
        switch self {
        case .kilometers: return "Kilometres"
        case .miles: return "Miles"
        }
    }

    var shortTitle: String {
        switch self {
        case .kilometers: return "km"
        case .miles: return "mi"
        }
    }
}

enum DataProviderMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case mock
    case productionProxy
    case directDevelopment

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mock: return "Mock"
        case .productionProxy: return "Production Proxy"
        case .directDevelopment: return "Direct Development"
        }
    }
}

struct AltitudeFilter: Codable, Hashable, Sendable {
    var minimumMeters: Double?
    var maximumMeters: Double?

    func contains(_ altitude: Double?) -> Bool {
        guard let altitude else {
            return minimumMeters == nil && maximumMeters == nil
        }

        if let minimumMeters, altitude < minimumMeters {
            return false
        }

        if let maximumMeters, altitude > maximumMeters {
            return false
        }

        return true
    }
}

struct AircraftFilterOptions: Hashable, Sendable {
    var referenceDate: Date
    var staleThreshold: TimeInterval?
    var excludeGroundAircraft: Bool
    var altitudeFilter: AltitudeFilter?

    static func unfiltered(referenceDate: Date = Date()) -> AircraftFilterOptions {
        AircraftFilterOptions(
            referenceDate: referenceDate,
            staleThreshold: nil,
            excludeGroundAircraft: false,
            altitudeFilter: nil
        )
    }
}

extension Double {
    var kilometersToMiles: Double { self * 0.6213711922 }
    var milesToKilometers: Double { self / 0.6213711922 }
}

