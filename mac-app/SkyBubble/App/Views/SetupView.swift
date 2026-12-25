import SwiftUI

struct SetupView: View {
    @ObservedObject var viewModel: AppViewModel
    @ObservedObject private var searchService: PlaceSearchService

    init(viewModel: AppViewModel) {
        self.viewModel = viewModel
        self.searchService = viewModel.searchService
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Setup")
                .font(.title2.weight(.semibold))

            VStack(alignment: .leading, spacing: 8) {
                TextField("Search city or place", text: $viewModel.searchText)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: viewModel.searchText) { _, newValue in
                        searchService.updateQuery(newValue)
                    }

                if let errorMessage = searchService.errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !searchService.results.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Search Results")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ForEach(searchService.results.prefix(5)) { result in
                            Button {
                                Task {
                                    await viewModel.selectSearchResult(result)
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(result.title)
                                        .font(.callout.weight(.medium))
                                    if !result.subtitle.isEmpty {
                                        Text(result.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                            .padding(8)
                            .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                TextField("Selected place name", text: $viewModel.locationNameText)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    TextField("Latitude", text: $viewModel.latitudeText)
                        .textFieldStyle(.roundedBorder)
                    TextField("Longitude", text: $viewModel.longitudeText)
                        .textFieldStyle(.roundedBorder)
                }

                HStack {
                    Picker("Units", selection: $viewModel.displayUnit) {
                        ForEach(DisplayUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    }

                    Spacer()

                    Text(viewModel.radiusSummary)
                        .font(.headline)
                        .monospacedDigit()
                        .accessibilityLabel("Radius \(viewModel.radiusSummary)")
                }

                Slider(
                    value: Binding(
                        get: { viewModel.radiusInDisplayUnit },
                        set: { viewModel.setRadiusDisplayValue($0) }
                    ),
                    in: viewModel.radiusDisplayRange,
                    step: 1
                )

                HStack {
                    Button {
                        Task {
                            await viewModel.saveManualLocation()
                        }
                    } label: {
                        Label("Save Location", systemImage: "mappin.and.ellipse")
                    }

                    Button {
                        Task {
                            await viewModel.refresh()
                        }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .keyboardShortcut("r", modifiers: [.command])
                    .disabled(viewModel.isLoading)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Label(viewModel.statusText, systemImage: providerIconName)
                    .font(.callout)
                Text(AppConfiguration.informationalDisclaimer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let snapshot = viewModel.snapshot {
                    Text(snapshot.attribution)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var providerIconName: String {
        if viewModel.isLoading {
            return "clock.arrow.circlepath"
        }
        if viewModel.error != nil {
            return "exclamationmark.triangle"
        }
        return "checkmark.circle"
    }
}
