import Foundation

struct ProductionProxyFlightDataProvider: FlightDataProviding {
    let baseURL: URL
    var client: HTTPClient = HTTPClient()

    func aircraft(
        near center: Coordinate,
        radiusKilometers: Double
    ) async throws -> FlightSnapshot {
        guard center.isValid, radiusKilometers > 0 else {
            throw FlightDataError.invalidCoordinates
        }

        let endpoint = baseURL.appendingPathComponent(
            AppConfiguration.productionProxyPath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        )

        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else {
            throw FlightDataError.invalidServerResponse("Could not build backend URL.")
        }

        components.queryItems = [
            URLQueryItem(name: "lat", value: String(format: "%.6f", center.latitude)),
            URLQueryItem(name: "lon", value: String(format: "%.6f", center.longitude)),
            URLQueryItem(name: "radius_km", value: String(format: "%.1f", radiusKilometers))
        ]

        guard let url = components.url else {
            throw FlightDataError.invalidServerResponse("Could not build backend URL.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = AppConfiguration.requestTimeout
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data = try await client.data(for: request)
        let response = try JSONDecoder.skyBubble.decode(ProxyFlightResponse.self, from: data)
        return try response.flightSnapshot()
    }
}

