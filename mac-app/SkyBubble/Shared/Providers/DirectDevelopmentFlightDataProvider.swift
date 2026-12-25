import Foundation

struct DirectDevelopmentFlightDataProvider: FlightDataProviding {
    let configuration: DeveloperProviderConfiguration
    var client: HTTPClient = HTTPClient()

    func aircraft(
        near center: Coordinate,
        radiusKilometers: Double
    ) async throws -> FlightSnapshot {
        guard configuration.licenceConfirmed else {
            throw FlightDataError.licenseNotConfigured
        }

        guard center.isValid, radiusKilometers > 0 else {
            throw FlightDataError.invalidCoordinates
        }

        let credential = try KeychainCredentialStore.secret(
            service: configuration.credentialKeychainService,
            account: configuration.credentialKeychainAccount
        )

        guard let credential, credential.isEmpty == false else {
            throw FlightDataError.authenticationFailure
        }

        let box = try GeoCalculator.boundingBox(center: center, radiusKilometers: radiusKilometers)
        let endpoint = configuration.apiBaseURL.appendingPathComponent("aircraft")

        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else {
            throw FlightDataError.invalidServerResponse("Could not build development provider URL.")
        }

        components.queryItems = [
            URLQueryItem(name: "lat", value: String(format: "%.6f", center.latitude)),
            URLQueryItem(name: "lon", value: String(format: "%.6f", center.longitude)),
            URLQueryItem(name: "radius_km", value: String(format: "%.1f", radiusKilometers)),
            URLQueryItem(name: "minimum_latitude", value: String(format: "%.6f", box.minimumLatitude)),
            URLQueryItem(name: "maximum_latitude", value: String(format: "%.6f", box.maximumLatitude)),
            URLQueryItem(name: "longitude_ranges", value: box.longitudeRanges.map { "\($0.minimum):\($0.maximum)" }.joined(separator: ","))
        ]

        guard let url = components.url else {
            throw FlightDataError.invalidServerResponse("Could not build development provider URL.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = AppConfiguration.requestTimeout
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(credential)", forHTTPHeaderField: "Authorization")

        let data = try await client.data(for: request)
        let response = try JSONDecoder.skyBubble.decode(ProxyFlightResponse.self, from: data)
        return try response.flightSnapshot()
    }
}

