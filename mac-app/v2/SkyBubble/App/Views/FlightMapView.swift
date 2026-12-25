import MapKit
import SwiftUI

struct FlightMapView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedAircraftID: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let location = viewModel.selectedLocation {
                Map(position: $cameraPosition) {
                    MapCircle(center: location.coordinate.locationCoordinate, radius: location.radiusKilometers * 1_000)
                        .foregroundStyle(.cyan.opacity(0.12)).stroke(.cyan.opacity(0.8), lineWidth: 2)
                    Marker(location.name, systemImage: "scope", coordinate: location.coordinate.locationCoordinate)
                    ForEach(viewModel.snapshot?.aircraft ?? []) { aircraft in
                        Annotation(aircraft.displayName, coordinate: aircraft.coordinate.locationCoordinate) {
                            Button { selectedAircraftID = aircraft.id } label: { AircraftMapAnnotation(headingDegrees: aircraft.headingDegrees) }
                                .buttonStyle(.plain).accessibilityLabel(aircraftAccessibilityLabel(aircraft))
                        }
                    }
                }.mapStyle(.standard(elevation: .flat)).onAppear { updateCamera(for: location) }.onChange(of: location) { _, newValue in updateCamera(for: newValue) }
            } else { ContentUnavailableView("No Place Selected", systemImage: "mappin.slash", description: Text("Add a saved place to see nearby aircraft.")) }

            VStack(alignment: .leading, spacing: 10) {
                CountSummaryView(viewModel: viewModel)
                if viewModel.isLoading { StatusBanner(title: "Updating airspace", message: "Requesting the latest available positions.", systemImage: "arrow.triangle.2.circlepath") }
                else if viewModel.snapshot == nil, let error = viewModel.error { StatusBanner(title: "Data unavailable", message: error.localizedDescription, systemImage: "wifi.exclamationmark") }
                else if viewModel.isSnapshotStale { StatusBanner(title: "Stale data", message: "Showing observations older than your freshness threshold.", systemImage: "clock.badge.exclamationmark") }
                else if viewModel.error == .noAircraftFound { StatusBanner(title: "No aircraft found", message: "This is a valid result for the current area and filters.", systemImage: "airplane.departure") }
                else if viewModel.hasCachedData, let error = viewModel.error { StatusBanner(title: "Offline with cached data", message: error.localizedDescription, systemImage: "clock.arrow.circlepath") }
                if let cooldown = viewModel.cooldownText { StatusBanner(title: "Refresh paused", message: cooldown, systemImage: "timer") }
            }.padding(18)

            VStack { Spacer(); HStack { Spacer(); MapControls(viewModel: viewModel) }.padding(18) }
            if let aircraft = selectedAircraft { VStack { Spacer(); AircraftDetailView(aircraft: aircraft, displayUnit: viewModel.displayUnit) { selectedAircraftID = nil }; Spacer() }.padding(.leading, 18).frame(maxWidth: .infinity, alignment: .leading) }
        }
    }
    private var selectedAircraft: AircraftPosition? { selectedAircraftID.flatMap { id in viewModel.snapshot?.aircraft.first { $0.id == id } } }
    private func updateCamera(for location: SavedLocation) { let update = { cameraPosition = .region(region(for: location)) }; if reduceMotion { update() } else { withAnimation(.easeInOut(duration: 0.25), update) } }
    private func region(for location: SavedLocation) -> MKCoordinateRegion { let span = max(0.2, location.radiusKilometers / 55); return MKCoordinateRegion(center: location.coordinate.locationCoordinate, span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)) }
    private func aircraftAccessibilityLabel(_ aircraft: AircraftPosition) -> String { var parts = [aircraft.displayName]; if let altitude = aircraft.altitudeMeters { parts.append("altitude \(Int(altitude)) meters") }; if let contact = aircraft.lastContact { parts.append("last contact \(SkyBubbleDateFormatting.relativeUpdateText(from: contact).lowercased())") }; return parts.joined(separator: ", ") }
}

private struct MapControls: View {
    @ObservedObject var viewModel: AppViewModel
    var body: some View {
        HStack(spacing: 8) {
            Button { Task { await viewModel.refresh() } } label: { Label("Refresh", systemImage: "arrow.clockwise") }.buttonStyle(.borderedProminent).disabled(viewModel.isLoading || viewModel.cooldownText != nil).keyboardShortcut("r", modifiers: [.command])
            Menu { Picker("Units", selection: $viewModel.displayUnit) { ForEach(DisplayUnit.allCases) { Text($0.title).tag($0) } }; Slider(value: Binding(get: { viewModel.radiusInDisplayUnit }, set: { viewModel.setRadiusDisplayValue($0) }), in: viewModel.radiusDisplayRange, step: 1); Text("Radius: \(viewModel.radiusSummary)") } label: { Label(viewModel.radiusSummary, systemImage: "scope") }.menuStyle(.borderlessButton)
            Menu { Toggle("Exclude aircraft on ground", isOn: $viewModel.excludeGroundAircraft); Toggle("Filter by altitude", isOn: $viewModel.usesAltitudeFilter); if viewModel.usesAltitudeFilter { Stepper("Minimum: \(Int(viewModel.minimumAltitudeMeters)) m", value: $viewModel.minimumAltitudeMeters, in: 0...20_000, step: 500); Stepper("Maximum: \(Int(viewModel.maximumAltitudeMeters)) m", value: $viewModel.maximumAltitudeMeters, in: 0...20_000, step: 500) } } label: { Label("Filters", systemImage: "line.3.horizontal.decrease.circle") }.menuStyle(.borderlessButton)
        }.padding(10).background(.regularMaterial, in: Capsule()).accessibilityElement(children: .contain)
    }
}

struct AircraftMapAnnotation: View {
    let headingDegrees: Double?
    var body: some View { Image(systemName: "paperplane.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white).padding(7).background(.blue, in: Circle()).rotationEffect(.degrees(headingDegrees ?? 0)).shadow(radius: 2, y: 1) }
}

struct AircraftDetailView: View {
    let aircraft: AircraftPosition
    let displayUnit: DisplayUnit
    let dismiss: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack { Text(aircraft.displayName).font(.headline); Spacer(); Button(action: dismiss) { Image(systemName: "xmark") }.buttonStyle(.borderless).accessibilityLabel("Dismiss aircraft details") }
            if let altitude = aircraft.altitudeMeters { Text("Altitude \(altitudeText(altitude))") }
            if let speed = aircraft.groundSpeedMetersPerSecond { Text("Ground speed \(speedText(speed))") }
            if let heading = aircraft.headingDegrees { Text("Heading \(Int(heading.rounded()))°") }
            if let contact = aircraft.lastContact { Text(SkyBubbleDateFormatting.relativeUpdateText(from: contact)) }
        }.font(.caption).padding(14).frame(width: 230, alignment: .leading).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14)).accessibilityElement(children: .combine)
    }
    private func altitudeText(_ meters: Double) -> String { displayUnit == .kilometers ? "\(Int(meters.rounded())) m" : "\(Int((meters * 3.28084).rounded())) ft" }
    private func speedText(_ metersPerSecond: Double) -> String { displayUnit == .kilometers ? "\(Int((metersPerSecond * 3.6).rounded())) km/h" : "\(Int((metersPerSecond * 2.23694).rounded())) mph" }
}
