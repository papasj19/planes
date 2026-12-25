import SwiftUI

struct WidgetAirspaceView: View {
    let location: SavedLocation?
    let snapshot: FlightSnapshot?
    let showsAircraft: Bool

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                Circle()
                    .fill(.background.opacity(0.35))
                Circle()
                    .strokeBorder(.primary.opacity(0.18), lineWidth: 1)
                Circle()
                    .strokeBorder(.primary.opacity(0.08), lineWidth: 8)
                    .padding(size.width * 0.14)

                if showsAircraft {
                    ForEach((snapshot?.aircraft ?? []).prefix(24)) { aircraft in
                        if let point = point(for: aircraft.coordinate, size: size) {
                            Circle()
                                .fill(.orange)
                                .frame(width: 5, height: 5)
                                .position(point)
                                .accessibilityHidden(true)
                        }
                    }
                }

                Circle()
                    .fill(.blue)
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
            }
            .clipShape(Circle())
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func point(for coordinate: Coordinate, size: CGSize) -> CGPoint? {
        guard let location else {
            return nil
        }

        let distance = GeoCalculator.distanceKilometers(from: location.coordinate, to: coordinate)
        guard distance <= location.radiusKilometers else {
            return nil
        }

        return LocalProjection.point(
            for: coordinate,
            center: location.coordinate,
            radiusKilometers: location.radiusKilometers,
            in: size
        )
    }
}

