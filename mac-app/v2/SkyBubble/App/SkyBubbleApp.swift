import SwiftUI

@main
struct SkyBubbleApp: App {
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .frame(minWidth: 1040, minHeight: 680)
                .onOpenURL { url in
                    viewModel.handleDeepLink(url)
                }
        }

        Settings {
            SettingsView(viewModel: viewModel)
                .padding(20)
                .frame(width: 520)
        }
    }
}

