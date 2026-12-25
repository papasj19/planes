import SwiftUI

struct SetupView: View {
    @ObservedObject var viewModel: AppViewModel
    @ObservedObject private var searchService: PlaceSearchService
    @State private var showingAddPlace = false
    @State private var showingRename = false
    @State private var renameText = ""
    @State private var showingDeleteConfirmation = false

    init(viewModel: AppViewModel) { self.viewModel = viewModel; self.searchService = viewModel.searchService }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Places").font(.title2.weight(.semibold))
                Spacer()
                Button { showingAddPlace = true } label: { Image(systemName: "plus") }
                    .help("Add place").accessibilityLabel("Add place")
            }
            TextField("Search city or place", text: $viewModel.searchText)
                .textFieldStyle(.roundedBorder)
                .onChange(of: viewModel.searchText) { _, value in searchService.updateQuery(value) }
                .accessibilityLabel("Search for a city or place")
            if let message = searchService.errorMessage { Text(message).font(.caption).foregroundStyle(.secondary) }
            if !searchService.results.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ADD SEARCH RESULT").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    ForEach(searchService.results.prefix(5)) { result in
                        Button { Task { await viewModel.selectSearchResult(result) } } label: {
                            VStack(alignment: .leading, spacing: 1) { Text(result.title).font(.callout.weight(.medium)); if !result.subtitle.isEmpty { Text(result.subtitle).font(.caption).foregroundStyle(.secondary) } }
                                .frame(maxWidth: .infinity, alignment: .leading).padding(8)
                        }.buttonStyle(.plain).background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            Text("SAVED PLACES").font(.caption2.weight(.semibold)).foregroundStyle(.secondary).padding(.top, 3)
            ScrollView {
                LazyVStack(spacing: 5) {
                    ForEach(viewModel.savedLocations) { location in
                        Button { viewModel.select(location: location); Task { await viewModel.refresh() } } label: {
                            HStack(spacing: 10) {
                                Image(systemName: location.id == viewModel.selectedLocation?.id ? "mappin.circle.fill" : "mappin.circle")
                                    .foregroundStyle(location.id == viewModel.selectedLocation?.id ? Color.accentColor : .secondary)
                                VStack(alignment: .leading, spacing: 2) { Text(location.name).font(.body.weight(.medium)); Text("\(Int(location.radiusKilometers)) km radius").font(.caption).foregroundStyle(.secondary) }
                                Spacer()
                            }.padding(10).contentShape(RoundedRectangle(cornerRadius: 10))
                        }.buttonStyle(.plain)
                            .background(location.id == viewModel.selectedLocation?.id ? Color.accentColor.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 10))
                            .contextMenu { Button("Rename") { renameText = location.name; showingRename = true }; Button("Delete", role: .destructive) { showingDeleteConfirmation = true } }
                    }
                }
            }
            Button { showingAddPlace = true } label: { Label("Add Place", systemImage: "mappin.and.ellipse") }.buttonStyle(.borderedProminent)
            Divider()
            Label(viewModel.statusText, systemImage: viewModel.isLoading ? "arrow.triangle.2.circlepath" : "info.circle").font(.caption).foregroundStyle(.secondary)
            Text(AppConfiguration.informationalDisclaimer).font(.caption2).foregroundStyle(.secondary)
        }
        .sheet(isPresented: $showingAddPlace) { AddPlaceSheet(viewModel: viewModel) }
        .alert("Rename Place", isPresented: $showingRename) { TextField("Place name", text: $renameText); Button("Cancel", role: .cancel) {}; Button("Save") { Task { _ = await viewModel.renameSelectedLocation(to: renameText) } } }
        .confirmationDialog("Delete \(viewModel.selectedLocation?.name ?? "this place")?", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) { Button("Delete Place", role: .destructive) { Task { await viewModel.deleteSelectedLocation() } } } message: { Text("This removes the saved place. Cached observations are retained only for compatible configurations.") }
    }
}

private struct AddPlaceSheet: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var showCoordinates = false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add a Place").font(.title2.weight(.semibold))
            Text("Search from the Places sidebar for a named place. Use coordinates only when you need a precise custom point.").foregroundStyle(.secondary)
            DisclosureGroup("Enter coordinates manually", isExpanded: $showCoordinates) {
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Place name (optional)", text: $name)
                    HStack { TextField("Latitude", text: $latitude); TextField("Longitude", text: $longitude) }
                    Text("The current radius (\(viewModel.radiusSummary)) will be used.").font(.caption).foregroundStyle(.secondary)
                }.textFieldStyle(.roundedBorder).padding(.top, 4)
            }
            HStack { Spacer(); Button("Cancel") { dismiss() }; Button("Save Place") { Task { if await viewModel.addManualLocation(name: name, latitude: latitude, longitude: longitude) { dismiss() } } }.buttonStyle(.borderedProminent).disabled(!showCoordinates) }
        }.padding(24).frame(width: 440)
    }
}
