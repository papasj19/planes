import SwiftUI

struct CountSummaryView: View {
    @ObservedObject var viewModel: AppViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Text(viewModel.selectedLocation?.name ?? "SkyBubble").font(.title3.weight(.semibold))
                if viewModel.isDemoMode { Text("DEMO").font(.caption2.weight(.bold)).padding(.horizontal, 6).padding(.vertical, 3).background(.blue.opacity(0.18), in: Capsule()).foregroundStyle(.blue).accessibilityLabel("Demo data") }
            }
            Text(viewModel.snapshot.map { "\($0.aircraft.count)" } ?? "—").font(.system(size: 46, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.blue)
            Text(viewModel.countSummary).font(.callout.weight(.medium))
            Text(viewModel.observedTimestampText).font(.caption).foregroundStyle(.secondary)
            Text(viewModel.freshnessText).font(.caption).foregroundStyle(.secondary)
            if let note = viewModel.snapshot?.coverageNote { Text(note).font(.caption2).foregroundStyle(.secondary) }
        }.padding(16).frame(maxWidth: 310, alignment: .leading).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)).accessibilityElement(children: .combine)
    }
}

struct StatusBanner: View {
    let title: String
    let message: String
    let systemImage: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) { Image(systemName: systemImage).font(.title3); VStack(alignment: .leading, spacing: 2) { Text(title).font(.headline); Text(message).font(.caption) } }
            .padding(12).frame(maxWidth: 310, alignment: .leading).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12)).accessibilityElement(children: .combine)
    }
}
