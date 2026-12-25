import MapKit
import SwiftUI

struct FlightMapView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedAircraftID: String?

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let location = viewModel.selectedLocation {
                Map(position: $cameraPosition) {
                    MapCircle(
                        center: location.coordinate.locationCoordinate,
                        radius: location.radiusKilometers * 1_000
                    )
                    .foregroundStyle(.cyan.opacity(0.14))
                    .stroke(.cyan, lineWidth: 2)

                    Marker(location.name, systemImage: "scope", coordinate: location.coordinate.locationCoordinate)

                    ForEach(viewModel.snapshot?.aircraft ?? []) { aircraft in
                        Annotation(aircraft.displayName, coordinate: aircraft.coordinate.locationCoordinate) {
                            Button {
                                selectedAircraftID = aircraft.id
                            } label: {
                                AircraftMapAnnotation(headingDegrees: aircraft.headingDegrees)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(aircraftAccessibilityLabel(aircraft))
                        }
                    }
                }
                .mapStyle(.standard(elevation: .flat))
                .onAppear {
                    cameraPosition = .region(region(for: location))
                }
                .onChange(of: location) { _, newLocation in
                    cameraPosition = .region(region(for: newLocation))
                }
            } else {
                ContentUnavailableView(
                    "No Location",
                    systemImage: "mappin.slash",
                    description: Text("Choose a saved location or enter coordinates.")
                )
            }

            VStack(alignment: .leading, spacing: 10) {
                CountSummaryView(viewModel: viewModel)
                if viewModel.isSnapshotStale {
                    StatusBanner(
                        title: "Stale Data",
                        message: "Showing cached positions older than the configured threshold.",
                        systemImage: "clock.badge.exclamationmark"
                    )
                }
                if let error = viewModel.error, error != .noAircraftFound {
                    StatusBanner(
                        title: "Data Unavailable",
                        message: error.localizedDescription,
                        systemImage: "wifi.exclamationmark"
                    )
                }
                if let aircraft = selectedAircraft {
                    AircraftDetailView(aircraft: aircraft)
                }
            }
            .padding(18)
        }
    }

    private var selectedAircraft: AircraftPosition? {
        guard let selectedAircraftID else {
            return nil
        }
        return viewModel.snapshot?.aircraft.first { $0.id == selectedAircraftID }
    }

    private func region(for location: SavedLocation) -> MKCoordinateRegion {
        let spanDegrees = max(0.2, location.radiusKilometers / 55)
        return MKCoordinateRegion(
            center: location.coordinate.locationCoordinate,
            span: MKCoordinateSpan(latitudeDelta: spanDegrees, longitudeDelta: spanDegrees)
        )
    }

    private func aircraftAccessibilityLabel(_ aircraft: AircraftPosition) -> String {
        var parts = [aircraft.displayName]
        if let altitude = aircraft.altitudeMeters {
            parts.append("altitude \(Int(altitude)) meters")
        }
        if let lastContact = aircraft.lastContact {
            parts.append("last contact \(SkyBubbleDateFormatting.relativeUpdateText(from: lastContact).lowercased())")
        }
        return parts.joined(separator: ", ")
    }
}

struct AircraftMapAnnotation: View {
    let headingDegrees: Double?

    var body: some View {
        Image(systemName: "paperplane.fill")
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .padding(7)
            .background(.blue, in: Circle())
            .rotationEffect(.degrees(headingDegrees ?? 0))
            .shadow(radius: 2, y: 1)
    }
}

struct AircraftDetailView: View {
    let aircraft: AircraftPosition

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(aircraft.displayName)
                .font(.headline)
            if let altitude = aircraft.altitudeMeters {
                Text("Altitude \(Int(altitude)) m")
            }
            if let speed = aircraft.groundSpeedMetersPerSecond {
                Text("Ground speed \(Int(speed)) m/s")
            }
            if let heading = aircraft.headingDegrees {
                Text("Heading \(Int(heading)) degrees")
            }
            if let lastContact = aircraft.lastContact {
                Text(SkyBubbleDateFormatting.relativeUpdateText(from: lastContact))
            }
        }
        .font(.caption)
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}
