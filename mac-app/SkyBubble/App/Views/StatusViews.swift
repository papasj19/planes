import SwiftUI

struct CountSummaryView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(viewModel.selectedLocation?.name ?? "SkyBubble")
                .font(.title3.weight(.semibold))
            Text(viewModel.countSummary)
                .font(.headline)
                .monospacedDigit()
            Text(viewModel.observedTimestampText)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(viewModel.freshnessText)
                .font(.caption)
                .foregroundStyle(.secondary)
            if let coverageNote = viewModel.snapshot?.coverageNote {
                Text(coverageNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let location = viewModel.selectedLocation else {
            return "No selected location."
        }

        let count = viewModel.snapshot?.aircraft.count ?? 0
        return "\(count) airborne aircraft within \(Int(location.radiusKilometers)) kilometres of \(location.name). \(viewModel.freshnessText)."
    }
}

struct StatusBanner: View {
    let title: String
    let message: String
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.caption)
            }
        }
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}

