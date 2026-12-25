import Foundation

enum FlightProviderFactory {
    static func provider(for preferences: UserPreferences) -> any FlightDataProviding {
        switch preferences.dataProviderMode {
        case .mock:
            return MockFlightDataProvider()
        case .productionProxy:
            if let url = URL(string: preferences.backendBaseURLString) {
                return ProductionProxyFlightDataProvider(baseURL: url)
            }
            return FailingFlightDataProvider(error: .invalidServerResponse("Backend base URL is invalid."))
        case .directDevelopment:
            guard let url = URL(string: preferences.directDevelopmentBaseURLString) else {
                return FailingFlightDataProvider(error: .invalidServerResponse("Development provider URL is invalid."))
            }

            let configuration = DeveloperProviderConfiguration(
                providerName: "Authorized direct development provider",
                apiBaseURL: url,
                licenceConfirmed: preferences.directDevelopmentLicenceConfirmed
            )
            return DirectDevelopmentFlightDataProvider(configuration: configuration)
        }
    }
}

struct FailingFlightDataProvider: FlightDataProviding {
    let error: FlightDataError

    func aircraft(
        near center: Coordinate,
        radiusKilometers: Double
    ) async throws -> FlightSnapshot {
        throw error
    }
}

