import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: AppViewModel
    var body: some View {
        NavigationSplitView {
            SetupView(viewModel: viewModel).padding(18).navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 360)
        } detail: { FlightMapView(viewModel: viewModel) }
        .task { await viewModel.load() }
    }
}
