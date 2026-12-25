import Foundation

struct HTTPClient: Sendable {
    var session: URLSession = .shared
    var maximumResponseBytes: Int = AppConfiguration.maximumResponseBytes
    var allowsLocalhostHTTP: Bool = true

    func data(for request: URLRequest) async throws -> Data {
        guard let url = request.url else {
            throw FlightDataError.invalidServerResponse("Missing request URL.")
        }

        try validateScheme(for: url)

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw FlightDataError.invalidServerResponse("Server response was not HTTP.")
            }

            try validate(httpResponse: httpResponse, data: data)
            return data
        } catch let error as FlightDataError {
            throw error
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost:
                throw FlightDataError.networkUnavailable
            case .timedOut:
                throw FlightDataError.timeout
            default:
                throw FlightDataError.providerUnavailable
            }
        } catch {
            throw FlightDataError.providerUnavailable
        }
    }

    private func validateScheme(for url: URL) throws {
        guard let scheme = url.scheme?.lowercased() else {
            throw FlightDataError.invalidServerResponse("Missing URL scheme.")
        }

        if scheme == "https" {
            return
        }

        if allowsLocalhostHTTP, scheme == "http", url.isLocalhost {
            return
        }

        throw FlightDataError.invalidServerResponse("HTTPS is required outside localhost development.")
    }

    private func validate(httpResponse: HTTPURLResponse, data: Data) throws {
        guard data.count <= maximumResponseBytes else {
            throw FlightDataError.invalidServerResponse("Response exceeded the configured size limit.")
        }

        switch httpResponse.statusCode {
        case 200:
            break
        case 204:
            throw FlightDataError.noAircraftFound
        case 401, 403:
            throw FlightDataError.authenticationFailure
        case 404:
            throw FlightDataError.noCoverage
        case 408:
            throw FlightDataError.timeout
        case 429:
            throw FlightDataError.rateLimited(retryAfter: retryAfter(from: httpResponse))
        case 500...599:
            throw FlightDataError.providerUnavailable
        default:
            throw FlightDataError.invalidServerResponse("Unexpected HTTP status \(httpResponse.statusCode).")
        }

        let mimeType = httpResponse.mimeType?.lowercased()
        guard mimeType == "application/json" || mimeType == "application/problem+json" else {
            throw FlightDataError.invalidServerResponse("Unexpected response content type.")
        }
    }

    private func retryAfter(from response: HTTPURLResponse) -> TimeInterval? {
        guard let value = response.value(forHTTPHeaderField: "Retry-After") else {
            return nil
        }

        if let seconds = TimeInterval(value) {
            return seconds
        }

        if let date = HTTPURLResponse.dateFormatter.date(from: value) {
            return max(0, date.timeIntervalSinceNow)
        }

        return nil
    }
}

private extension URL {
    var isLocalhost: Bool {
        guard let host = host?.lowercased() else {
            return false
        }

        return host == "localhost" || host == "127.0.0.1" || host == "::1"
    }
}

private extension HTTPURLResponse {
    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE',' dd MMM yyyy HH':'mm':'ss z"
        return formatter
    }()
}

