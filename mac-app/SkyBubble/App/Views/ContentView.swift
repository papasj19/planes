import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        NavigationSplitView {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SetupView(viewModel: viewModel)
                    Divider()
                    SettingsSectionView(viewModel: viewModel)
                }
                .padding(20)
            }
            .navigationSplitViewColumnWidth(min: 330, ideal: 380)
        } detail: {
            FlightMapView(viewModel: viewModel)
        }
        .task {
            await viewModel.load()
        }
    }
}

