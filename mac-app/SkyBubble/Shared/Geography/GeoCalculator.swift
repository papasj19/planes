import Foundation

struct LongitudeRange: Codable, Hashable, Sendable {
    let minimum: Double
    let maximum: Double

    func contains(_ longitude: Double) -> Bool {
        longitude >= minimum && longitude <= maximum
    }
}

struct BoundingBox: Codable, Hashable, Sendable {
    let minimumLatitude: Double
    let maximumLatitude: Double
    let longitudeRanges: [LongitudeRange]

    func contains(_ coordinate: Coordinate) -> Bool {
        guard coordinate.isValid else {
            return false
        }

        return coordinate.latitude >= minimumLatitude
            && coordinate.latitude <= maximumLatitude
            && longitudeRanges.contains { $0.contains(coordinate.longitude) }
    }
}

enum GeoCalculator {
    static let earthRadiusKilometers = 6_371.0088
    private static let degreesPerRadian = 180.0 / Double.pi
    private static let radiansPerDegree = Double.pi / 180.0

    static func distanceKilometers(from start: Coordinate, to end: Coordinate) -> Double {
        let startLatitude = start.latitude * radiansPerDegree
        let endLatitude = end.latitude * radiansPerDegree
        let latitudeDelta = (end.latitude - start.latitude) * radiansPerDegree
        let longitudeDelta = shortestLongitudeDeltaDegrees(from: start.longitude, to: end.longitude) * radiansPerDegree

        let sinLatitude = sin(latitudeDelta / 2)
        let sinLongitude = sin(longitudeDelta / 2)
        let a = sinLatitude * sinLatitude
            + cos(startLatitude) * cos(endLatitude) * sinLongitude * sinLongitude
        let c = 2 * atan2(sqrt(a), sqrt(max(0, 1 - a)))

        return earthRadiusKilometers * c
    }

    static func boundingBox(center: Coordinate, radiusKilometers: Double) throws -> BoundingBox {
        guard center.isValid, radiusKilometers.isFinite, radiusKilometers > 0 else {
            throw FlightDataError.invalidCoordinates
        }

        let angularDistanceDegrees = (radiusKilometers / earthRadiusKilometers) * degreesPerRadian
        let minimumLatitude = max(-90, center.latitude - angularDistanceDegrees)
        let maximumLatitude = min(90, center.latitude + angularDistanceDegrees)

        let reachesPole = minimumLatitude <= -90 || maximumLatitude >= 90
        let latitudeRadians = center.latitude * radiansPerDegree
        let cosineLatitude = abs(cos(latitudeRadians))

        if reachesPole || cosineLatitude < 0.000001 {
            return BoundingBox(
                minimumLatitude: minimumLatitude,
                maximumLatitude: maximumLatitude,
                longitudeRanges: [LongitudeRange(minimum: -180, maximum: 180)]
            )
        }

        let longitudeDelta = min(180, angularDistanceDegrees / cosineLatitude)
        if longitudeDelta >= 180 {
            return BoundingBox(
                minimumLatitude: minimumLatitude,
                maximumLatitude: maximumLatitude,
                longitudeRanges: [LongitudeRange(minimum: -180, maximum: 180)]
            )
        }

        let minimumLongitude = normalizeLongitude(center.longitude - longitudeDelta)
        let maximumLongitude = normalizeLongitude(center.longitude + longitudeDelta)

        let ranges: [LongitudeRange]
        if minimumLongitude <= maximumLongitude {
            ranges = [LongitudeRange(minimum: minimumLongitude, maximum: maximumLongitude)]
        } else {
            ranges = [
                LongitudeRange(minimum: minimumLongitude, maximum: 180),
                LongitudeRange(minimum: -180, maximum: maximumLongitude)
            ]
        }

        return BoundingBox(
            minimumLatitude: minimumLatitude,
            maximumLatitude: maximumLatitude,
            longitudeRanges: ranges
        )
    }

    static func normalizeLongitude(_ longitude: Double) -> Double {
        guard longitude.isFinite else {
            return longitude
        }

        var value = longitude
        while value > 180 {
            value -= 360
        }
        while value < -180 {
            value += 360
        }
        return value
    }

    static func shortestLongitudeDeltaDegrees(from start: Double, to end: Double) -> Double {
        normalizeLongitude(end - start)
    }
}

