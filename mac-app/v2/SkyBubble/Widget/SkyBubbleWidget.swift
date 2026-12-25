import SwiftUI
import WidgetKit

struct FlightWidgetEntry: TimelineEntry {
    let date: Date
    let location: SavedLocation?
    let snapshot: FlightSnapshot?
    let state: WidgetDataState

    var deepLink: URL? {
        guard let location else {
            return nil
        }
        return URL(string: "skybubble://location/\(location.id.uuidString)")
    }

    static func preview(
        location: SavedLocation = .barcelona,
        snapshot: FlightSnapshot? = MockPreviewData.twelveSnapshot,
        state: WidgetDataState = .available
    ) -> FlightWidgetEntry {
        FlightWidgetEntry(
            date: Date(),
            location: location,
            snapshot: snapshot,
            state: state
        )
    }
}

enum WidgetDataState: Equatable {
    case loading
    case available
    case stale
    case unavailable(FlightDataError)
    case rateLimited

    var title: String {
        switch self {
        case .loading:
            return "Loading"
        case .available:
            return "Latest available"
        case .stale:
            return "Stale"
        case .unavailable:
            return "Unavailable"
        case .rateLimited:
            return "Rate limited"
        }
    }

    var systemImage: String {
        switch self {
        case .loading:
            return "clock.arrow.circlepath"
        case .available:
            return "checkmark.circle"
        case .stale:
            return "clock.badge.exclamationmark"
        case .unavailable:
            return "wifi.exclamationmark"
        case .rateLimited:
            return "timer"
        }
    }
}

struct SkyBubbleTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> FlightWidgetEntry {
        .preview(state: .loading)
    }

    func snapshot(for configuration: FlightWidgetIntent, in context: Context) async -> FlightWidgetEntry {
        if context.isPreview {
            return .preview()
        }

        return await entry(for: configuration, allowNetworkRefresh: false)
    }

    func timeline(for configuration: FlightWidgetIntent, in context: Context) async -> Timeline<FlightWidgetEntry> {
        let entry = await entry(for: configuration, allowNetworkRefresh: true)
        let refreshDate = Date().addingTimeInterval(nextRefreshInterval(for: entry.state))
        return Timeline(entries: [entry], policy: .after(refreshDate))
    }

    private func entry(
        for configuration: FlightWidgetIntent,
        allowNetworkRefresh: Bool
    ) async -> FlightWidgetEntry {
        let location = await selectedLocation(from: configuration)
        guard let location else {
            return FlightWidgetEntry(
                date: Date(),
                location: nil,
                snapshot: nil,
                state: .unavailable(.noConfiguredLocation)
            )
        }

        let preferences = PreferencesStorage.load()
        let cache = FlightSnapshotCache()
        let identity = FlightRequestIdentity(location: location, preferences: preferences)
        let cached = await cache.loadSnapshot(for: identity)

        if allowNetworkRefresh, await cache.canRefresh(identity: identity) {
            do {
                let provider = FlightProviderFactory.provider(for: preferences)
                let coordinator = FlightRefreshCoordinator()
                let snapshot = try await coordinator.refresh(
                    location: location,
                    identity: identity,
                    provider: provider,
                    cache: cache,
                    options: preferences.filterOptions()
                )
                return FlightWidgetEntry(
                    date: Date(),
                    location: location,
                    snapshot: snapshot,
                    state: state(for: snapshot, preferences: preferences, error: nil)
                )
            } catch {
                let typed = error as? FlightDataError ?? .providerUnavailable
                if let cached, let cachedSnapshot = cached.snapshot {
                    let fallbackState: WidgetDataState
                    if case .rateLimited = typed {
                        fallbackState = .rateLimited
                    } else {
                        fallbackState = .stale
                    }

                    return FlightWidgetEntry(
                        date: Date(),
                        location: location,
                        snapshot: cachedSnapshot,
                        state: fallbackState
                    )
                }

                return FlightWidgetEntry(
                    date: Date(),
                    location: location,
                    snapshot: nil,
                    state: unavailableState(for: typed)
                )
            }
        }

        if let cached, let cachedSnapshot = cached.snapshot {
            return FlightWidgetEntry(
                date: Date(),
                location: location,
                snapshot: cachedSnapshot,
                state: state(for: cachedSnapshot, preferences: preferences, error: cached.lastError)
            )
        }

        if preferences.dataProviderMode == .mock {
            let provider = MockFlightDataProvider()
            let rawSnapshot = try? await provider.aircraft(
                near: location.coordinate,
                radiusKilometers: location.radiusKilometers
            )
            let snapshot = rawSnapshot.map { AircraftFilter.filteredSnapshot($0, options: preferences.filterOptions()) }
            return FlightWidgetEntry(
                date: Date(),
                location: location,
                snapshot: snapshot,
                state: snapshot == nil ? .unavailable(.providerUnavailable) : .available
            )
        }

        return FlightWidgetEntry(
            date: Date(),
            location: location,
            snapshot: nil,
            state: .unavailable(.cachedDataStale)
        )
    }

    private func selectedLocation(from configuration: FlightWidgetIntent) async -> SavedLocation? {
        if let location = configuration.location?.savedLocation {
            return location
        }

        let preferences = PreferencesStorage.load()
        let locations = await SavedLocationStore().seedDefaultsIfNeeded()
        if let selectedID = preferences.selectedLocationID {
            return locations.first { $0.id == selectedID } ?? locations.first
        }

        return locations.first
    }

    private func state(
        for snapshot: FlightSnapshot,
        preferences: UserPreferences,
        error: FlightDataError?
    ) -> WidgetDataState {
        if case .rateLimited = error {
            return .rateLimited
        }

        if Date().timeIntervalSince(snapshot.observedAt) > preferences.staleRecordThreshold {
            return .stale
        }

        return .available
    }

    private func unavailableState(for error: FlightDataError) -> WidgetDataState {
        if case .rateLimited = error {
            return .rateLimited
        }

        return .unavailable(error)
    }

    private func nextRefreshInterval(for state: WidgetDataState) -> TimeInterval {
        switch state {
        case .available:
            return AppConfiguration.widgetRefreshInterval
        case .loading:
            return 5 * 60
        case .stale, .unavailable, .rateLimited:
            return AppConfiguration.widgetRefreshInterval * 2
        }
    }
}

struct SkyBubbleWidget: Widget {
    let kind = "SkyBubbleWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: FlightWidgetIntent.self,
            provider: SkyBubbleTimelineProvider()
        ) { entry in
            SkyBubbleWidgetView(entry: entry)
        }
        .configurationDisplayName("SkyBubble")
        .description("Shows latest available aircraft counts near a saved location.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct SkyBubbleWidget_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            SkyBubbleWidgetView(entry: .preview(snapshot: MockPreviewData.zeroSnapshot))
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Zero aircraft")
            SkyBubbleWidgetView(entry: .preview(snapshot: MockPreviewData.oneSnapshot))
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("One aircraft")
            SkyBubbleWidgetView(entry: .preview(snapshot: MockPreviewData.twelveSnapshot))
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Twelve aircraft")
            SkyBubbleWidgetView(entry: .preview(snapshot: MockPreviewData.denseSnapshot))
                .previewContext(WidgetPreviewContext(family: .systemMedium))
                .previewDisplayName("Dense traffic")
            SkyBubbleWidgetView(entry: .preview(snapshot: nil, state: .loading))
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Loading")
            SkyBubbleWidgetView(entry: .preview(snapshot: MockPreviewData.oneSnapshot, state: .stale))
                .previewContext(WidgetPreviewContext(family: .systemMedium))
                .previewDisplayName("Offline with cached data")
            SkyBubbleWidgetView(entry: .preview(snapshot: MockPreviewData.staleSnapshot, state: .stale))
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Stale data")
            SkyBubbleWidgetView(entry: .preview(snapshot: nil, state: .rateLimited))
                .previewContext(WidgetPreviewContext(family: .systemMedium))
                .previewDisplayName("Rate limited")
            SkyBubbleWidgetView(entry: FlightWidgetEntry(
                date: Date(),
                location: nil,
                snapshot: nil,
                state: .unavailable(.invalidCoordinates)
            ))
            .previewContext(WidgetPreviewContext(family: .systemSmall))
            .previewDisplayName("Invalid configuration")
        }
    }
}
