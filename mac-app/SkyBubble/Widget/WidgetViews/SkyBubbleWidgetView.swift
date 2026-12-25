import SwiftUI
import WidgetKit

struct SkyBubbleWidgetView: View {
    let entry: FlightWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                mediumBody
            default:
                smallBody
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(.windowBackgroundColor), Color.blue.opacity(0.16)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .widgetURL(entry.deepLink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private var smallBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(locationName)
                .font(.headline)
                .lineLimit(1)

            ZStack(alignment: .bottomTrailing) {
                WidgetAirspaceView(
                    location: entry.location,
                    snapshot: entry.snapshot,
                    showsAircraft: false
                )
                CountBubble(countText: countText)
                    .offset(x: 2, y: 4)
            }
            .frame(maxWidth: .infinity)

            Text("aircraft nearby")
                .font(.caption.weight(.medium))
                .lineLimit(1)
            freshnessView
        }
        .padding()
    }

    private var mediumBody: some View {
        HStack(spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                WidgetAirspaceView(
                    location: entry.location,
                    snapshot: entry.snapshot,
                    showsAircraft: true
                )
                CountBubble(countText: countText)
                    .offset(x: 4, y: 4)
            }
            .frame(width: 128, height: 128)

            VStack(alignment: .leading, spacing: 8) {
                Text(locationName)
                    .font(.headline)
                    .lineLimit(1)
                Text(radiusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(countText) aircraft nearby")
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                freshnessView
                Label(entry.state.title, systemImage: entry.state.systemImage)
                    .font(.caption)
                    .lineLimit(1)
                Text(entry.snapshot?.coverageNote ?? AppConfiguration.defaultCoverageNote)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding()
    }

    private var freshnessView: some View {
        Text(freshnessText)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .accessibilityLabel("Data \(freshnessText.lowercased()).")
    }

    private var locationName: String {
        entry.location?.name ?? "No Location"
    }

    private var countText: String {
        guard let snapshot = entry.snapshot else {
            return "--"
        }
        return "\(snapshot.aircraft.count)"
    }

    private var radiusText: String {
        guard let location = entry.location else {
            return "Choose a location"
        }
        return "Within \(Int(location.radiusKilometers.rounded())) km"
    }

    private var freshnessText: String {
        guard let snapshot = entry.snapshot else {
            return entry.state.title
        }
        return SkyBubbleDateFormatting.relativeUpdateText(from: snapshot.observedAt)
    }

    private var accessibilityLabel: String {
        guard let location = entry.location else {
            return "SkyBubble widget unavailable. No location configured."
        }

        if let snapshot = entry.snapshot {
            let count = snapshot.aircraft.count
            return "\(count) airborne aircraft within \(Int(location.radiusKilometers)) kilometres of \(location.name). Data \(SkyBubbleDateFormatting.relativeUpdateText(from: snapshot.observedAt).lowercased()). \(entry.state.title)."
        }

        return "Flight data unavailable for \(location.name). \(entry.state.title)."
    }
}

struct CountBubble: View {
    let countText: String

    var body: some View {
        Text(countText)
            .font(.system(size: 28, weight: .bold, design: .rounded))
            .monospacedDigit()
            .minimumScaleFactor(0.55)
            .lineLimit(1)
            .foregroundStyle(.white)
            .frame(minWidth: 52, minHeight: 52)
            .padding(4)
            .background(.blue, in: Circle())
            .widgetAccentable()
    }
}

