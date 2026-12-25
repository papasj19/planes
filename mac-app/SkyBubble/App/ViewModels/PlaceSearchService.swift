import Foundation
import MapKit

struct PlaceSearchResult: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    fileprivate let completion: MKLocalSearchCompletion
}

final class PlaceSearchService: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published private(set) var results: [PlaceSearchResult] = []
    @Published private(set) var errorMessage: String?

    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func updateQuery(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            results = []
            return
        }

        completer.queryFragment = trimmed
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let mapped = completer.results.map {
            PlaceSearchResult(
                id: "\($0.title)|\($0.subtitle)",
                title: $0.title,
                subtitle: $0.subtitle,
                completion: $0
            )
        }

        DispatchQueue.main.async {
            self.results = mapped
            self.errorMessage = nil
        }
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.errorMessage = error.localizedDescription
        }
    }

    func resolve(_ result: PlaceSearchResult, radiusKilometers: Double) async throws -> SavedLocation {
        let request = MKLocalSearch.Request(completion: result.completion)
        let response = try await MKLocalSearch(request: request).start()

        guard let item = response.mapItems.first else {
            throw FlightDataError.noCoverage
        }

        let coordinate = Coordinate(item.placemark.coordinate)
        guard coordinate.isValid else {
            throw FlightDataError.invalidCoordinates
        }

        let name = item.name?.isEmpty == false ? item.name ?? result.title : result.title
        return SavedLocation(
            id: UUID(),
            name: name,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            radiusKilometers: radiusKilometers
        )
    }
}

