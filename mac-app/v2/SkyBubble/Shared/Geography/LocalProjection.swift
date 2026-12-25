import CoreGraphics
import Foundation

enum LocalProjection {
    static func normalizedOffset(
        for coordinate: Coordinate,
        center: Coordinate,
        radiusKilometers: Double
    ) -> CGPoint? {
        guard coordinate.isValid, center.isValid, radiusKilometers > 0 else {
            return nil
        }

        let latitudeRadians = center.latitude * Double.pi / 180
        let longitudeScale = max(0.000001, cos(latitudeRadians))
        let deltaLongitude = GeoCalculator.shortestLongitudeDeltaDegrees(
            from: center.longitude,
            to: coordinate.longitude
        )

        let xKilometers = deltaLongitude * Double.pi / 180
            * GeoCalculator.earthRadiusKilometers
            * longitudeScale
        let yKilometers = (coordinate.latitude - center.latitude)
            * Double.pi / 180
            * GeoCalculator.earthRadiusKilometers

        let x = xKilometers / radiusKilometers
        let y = -yKilometers / radiusKilometers

        guard x.isFinite, y.isFinite else {
            return nil
        }

        return CGPoint(x: x, y: y)
    }

    static func point(
        for coordinate: Coordinate,
        center: Coordinate,
        radiusKilometers: Double,
        in size: CGSize
    ) -> CGPoint? {
        guard let normalized = normalizedOffset(
            for: coordinate,
            center: center,
            radiusKilometers: radiusKilometers
        ) else {
            return nil
        }

        let radius = min(size.width, size.height) / 2
        return CGPoint(
            x: size.width / 2 + normalized.x * radius,
            y: size.height / 2 + normalized.y * radius
        )
    }
}

