import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: AppViewModel
    var body: some View {
        Form {
            Section("Appearance and data") {
                Picker("Distance units", selection: $viewModel.displayUnit) { ForEach(DisplayUnit.allCases) { Text($0.title).tag($0) } }
                Stepper("Stale after: \(Int(viewModel.staleRecordThresholdMinutes)) min", value: $viewModel.staleRecordThresholdMinutes, in: 5...120, step: 5)
                Text("Filters and radius live with the map so their effect is always visible.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Data and privacy") {
                Text(viewModel.snapshot?.attribution ?? "Provider attribution will appear after observations are received.")
                Text(AppConfiguration.informationalDisclaimer)
                Text("Saved places, preferences, and compatible recent summaries stay on this device. SkyBubble does not request device location.").font(.caption).foregroundStyle(.secondary)
                Button(role: .destructive) { Task { await viewModel.clearCachedData() } } label: { Label("Clear Cached Data", systemImage: "trash") }
            }
            Section("Developer provider settings") {
                Picker("Data mode", selection: $viewModel.providerMode) { ForEach(DataProviderMode.allCases) { Text($0.title).tag($0) } }
                if viewModel.providerMode == .productionProxy { TextField("Backend base URL", text: $viewModel.backendBaseURLString).textFieldStyle(.roundedBorder) }
                if viewModel.providerMode == .directDevelopment {
                    TextField("Direct development URL", text: $viewModel.directDevelopmentBaseURLString).textFieldStyle(.roundedBorder)
                    Toggle("I have confirmed a suitable direct-provider licence", isOn: $viewModel.directDevelopmentLicenceConfirmed)
                    SecureField("Development API token", text: $viewModel.developmentCredentialInput).textFieldStyle(.roundedBorder)
                    Button { viewModel.saveDevelopmentCredential() } label: { Label("Save Development Credential", systemImage: "key") }
                    Label("Direct provider mode is development-only until the checklist is completed.", systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.secondary)
                }
            }
        }.formStyle(.grouped)
    }
}
