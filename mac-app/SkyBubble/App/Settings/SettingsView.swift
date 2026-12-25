import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        Form {
            Section("Saved Location") {
                Picker("Selected location", selection: selectedLocationBinding) {
                    ForEach(viewModel.savedLocations) { location in
                        Text(location.name).tag(Optional(location.id))
                    }
                }

                Toggle("Exclude aircraft marked on ground", isOn: $viewModel.excludeGroundAircraft)

                Toggle("Filter by altitude", isOn: $viewModel.usesAltitudeFilter)

                if viewModel.usesAltitudeFilter {
                    Stepper(
                        "Minimum altitude: \(Int(viewModel.minimumAltitudeMeters)) m",
                        value: $viewModel.minimumAltitudeMeters,
                        in: 0...20_000,
                        step: 500
                    )

                    Stepper(
                        "Maximum altitude: \(Int(viewModel.maximumAltitudeMeters)) m",
                        value: $viewModel.maximumAltitudeMeters,
                        in: 0...20_000,
                        step: 500
                    )
                }

                Stepper(
                    "Stale threshold: \(Int(viewModel.staleRecordThresholdMinutes)) min",
                    value: $viewModel.staleRecordThresholdMinutes,
                    in: 5...120,
                    step: 5
                )
            }

            Section("Data Provider") {
                Picker("Mode", selection: $viewModel.providerMode) {
                    ForEach(DataProviderMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }

                TextField("Backend base URL", text: $viewModel.backendBaseURLString)
                    .textFieldStyle(.roundedBorder)

                TextField("Direct development URL", text: $viewModel.directDevelopmentBaseURLString)
                    .textFieldStyle(.roundedBorder)

                Toggle("I have confirmed a suitable direct-provider licence", isOn: $viewModel.directDevelopmentLicenceConfirmed)

                SecureField("Development API token", text: $viewModel.developmentCredentialInput)
                    .textFieldStyle(.roundedBorder)

                Button {
                    viewModel.saveDevelopmentCredential()
                } label: {
                    Label("Save Development Credential", systemImage: "key")
                }

                if viewModel.providerMode == .directDevelopment {
                    Label(
                        "Direct provider mode is development-only until the checklist is completed.",
                        systemImage: "exclamationmark.triangle"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            Section("Data and Privacy") {
                Text(viewModel.snapshot?.attribution ?? "No provider attribution available yet.")
                Text(AppConfiguration.informationalDisclaimer)
                Text("SkyBubble stores saved locations locally and sends only selected coordinates, radius, and necessary request metadata to the configured backend.")

                Button(role: .destructive) {
                    Task {
                        await viewModel.clearCachedData()
                    }
                } label: {
                    Label("Clear Cached Data", systemImage: "trash")
                }
            }
        }
    }

    private var selectedLocationBinding: Binding<UUID?> {
        Binding {
            viewModel.selectedLocation?.id
        } set: { id in
            guard let id, let location = viewModel.savedLocations.first(where: { $0.id == id }) else {
                return
            }
            viewModel.select(location: location)
            Task {
                await viewModel.refresh()
            }
        }
    }
}

struct SettingsSectionView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Settings")
                .font(.title3.weight(.semibold))

            SettingsView(viewModel: viewModel)
                .formStyle(.grouped)
        }
    }
}
