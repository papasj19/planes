# SkyBubble Repository Guide

This is a native macOS SwiftUI project (minimum macOS 14) with a WidgetKit extension. It has no package-managed dependencies; it uses Apple frameworks such as SwiftUI, MapKit, WidgetKit, AppIntents, Foundation, and Security.

## Repository map

```text
SkyBubble/
├── App/                    Main macOS application target
│   ├── SkyBubbleApp.swift  App entry point, main window, Settings scene, deep links
│   ├── ViewModels/         App state and MapKit place search
│   ├── Views/              Setup/sidebar, map, status, and aircraft-detail UI
│   └── Settings/           Provider, filtering, cache, and privacy controls
├── Widget/                 SkyBubbleWidgetExtension target
│   ├── SkyBubbleWidget.swift       Timeline fetching/cached-data policy
│   ├── FlightWidgetIntent.swift    Saved-location App Intent configuration
│   └── WidgetViews/                Small/medium widget presentation and airspace plot
├── Shared/                 Sources compiled into app, widget, and test targets
│   ├── Models/             Codable domain types and filter/provider option types
│   ├── Configuration/      Constants plus persisted user-preference model
│   ├── Caching/            App Group defaults, locations, snapshots, retry coordination
│   ├── Providers/          Provider protocol, factory, mock, proxy, direct-development modes
│   ├── Networking/         HTTP validation and normalized proxy-response decoding
│   ├── Geography/          Distance, bounding boxes, filtering, and widget projection
│   ├── Utilities/          Date codecs/formatting, Keychain access, logging
│   └── Fixtures/           Fictional mock JSON for four default cities
├── Tests/                  XCTest target, organized by geography, cache, and decoding cases
├── Config/                 Example-only direct-development configuration template
├── Documentation/          Architecture, setup, privacy, provider checklist, and this guide
└── SkyBubble.xcodeproj/    Xcode project, shared scheme, targets, and build settings
```

## Targets and principal files

| Target | Role | Important entry points |
| --- | --- | --- |
| `SkyBubble` | Main macOS app. Embeds the widget extension. | `App/SkyBubbleApp.swift` creates `AppViewModel`, displays `ContentView`, and handles `skybubble://location/{UUID}` links. `App/ViewModels/AppViewModel.swift` owns UI state, selection, persistence, refreshes, and widget reload requests. |
| `SkyBubbleWidgetExtension` | Configurable small/medium desktop widget. | `Widget/SkyBubbleWidgetBundle.swift` is its entry point. `SkyBubbleWidget.swift` supplies timeline entries; `FlightWidgetIntent.swift` exposes saved locations to widget configuration; `WidgetViews/` renders the output. |
| `SkyBubbleTests` | XCTest coverage for shared behavior. | `GeographyTests` tests radius, date-line, polar, duplicate, staleness, and altitude logic; `CacheTests` tests App Group-style stores with isolated suites; `ProviderDecodingTests` tests the normalized proxy schema. |

`Shared/` is source-linked into all three targets rather than packaged as a separate framework. Changes to its APIs must therefore remain compatible with application-extension availability and tests.

## Application flow

1. `ContentView` calls `AppViewModel.load()` once. The view model loads `UserPreferences`, seeds/loads saved locations, restores a cached snapshot if present, then refreshes when in mock mode or when no cache exists.
2. A location is selected through the MapKit-backed `PlaceSearchService`, the saved-location picker, or manually entered coordinates. `SavedLocationStore` persists the result in shared `UserDefaults`.
3. `AppViewModel.refresh()` asks `FlightProviderFactory` for the selected provider, then delegates to `FlightRefreshCoordinator`. The coordinator coalesces only equivalent requests, enforces app-side spacing/backoff, obtains a `FlightSnapshot`, applies the current `AircraftFilterOptions`, and writes it to a request-compatible `FlightSnapshotCache` entry.
4. `FlightMapView` displays the selected location, radius circle, filtered aircraft annotations, freshness, and recoverable provider errors. Settings update the preference model and can save/remove the direct-development credential in Keychain.
5. Successful location/refresh/cache changes call `WidgetCenter.reloadAllTimelines()` so the extension can re-read shared state.

## Provider and normalization flow

`FlightDataProviding` is the provider seam: every implementation returns a `FlightSnapshot` for a center and radius.

- `MockFlightDataProvider` is the default. It loads four fictional JSON fixtures (with in-code preview fixtures as fallback), retimes them, and normalizes them.
- `ProductionProxyFlightDataProvider` requests `GET /v1/aircraft/nearby` from the configured base URL using `lat`, `lon`, and `radius_km` query values.
- `DirectDevelopmentFlightDataProvider` is guarded by the licence-confirmation preference and a Keychain credential. It derives a geographic bounding box and calls an `aircraft` endpoint.
- `HTTPClient` requires HTTPS apart from localhost development, limits response size, checks JSON content types, and maps HTTP/network failures to `FlightDataError`.
- `ProxyFlightResponse` decodes the project’s normalized response shape. `AircraftFilter` removes invalid coordinates, applies exact circular distance filtering (not just the bounding box), filtering preferences, and de-duplicates aircraft by latest contact.

Do not treat the direct-development shape or the example configuration as a confirmed third-party-provider integration; the repository intentionally leaves provider licensing and real configuration to the developer.

## Shared app/widget state and widget flow

Both executable targets use the App Group `UserDefaults` container through `AppGroupUserDefaults`. It contains:

- saved locations (`SavedLocationStore`)
- current `UserPreferences`
- cached snapshots, last errors, failure counts, and next-retry dates (`FlightSnapshotCache`)

The widget resolves the location configured by its App Intent, otherwise the persisted selected location, then a default location. On timeline generation it uses a cached snapshot and may refresh only when `FlightSnapshotCache.canRefresh` permits it. Failure paths prefer cached data and label it stale or rate-limited. WidgetKit receives a requested refresh around every 20 minutes for healthy entries (longer after stale/unavailable states); actual scheduling remains system-controlled. `WidgetAirspaceView` uses `LocalProjection`, an equirectangular local display projection appropriate only to this small-radius visualization.

## Manual Xcode setup and current constraints

- The project has placeholder identifiers: `com.example.SkyBubble`, `com.example.SkyBubble.Widget`, and `TEAM_ID.group.com.example.SkyBubble`. Replace them consistently in target settings, `AppConfiguration`, and both entitlements.
- Choose a signing team and enable the same App Group capability for the app and widget in the Apple Developer portal and Xcode. The extension is embedded by the app target.
- Xcode 16.2+ with the macOS 15.2 SDK is documented as the expected environment; deployment target is macOS 14.0. The shared `SkyBubble` scheme is the normal entry point.
- Production proxy mode requires a developer-operated compatible backend. Direct-development mode remains intentionally blocked until a suitable licence is confirmed and a local credential is stored in Keychain; no provider/licence fact is encoded here.
- Mock data is fictional, not live traffic. Data can be cached or stale; network/provider errors degrade to cached output where possible. The UI and documentation explicitly mark the product informational-only, not navigation or safety-critical.
- Location search depends on MapKit services. There are no UI/integration tests, and tests focus on shared data behavior rather than live network calls or widget rendering.

## Useful starting points for changes

- New data source or response changes: start with `Shared/Providers/FlightDataProviding.swift`, `FlightProviderFactory.swift`, `Networking/ProxyResponse.swift`, and `Tests/ProviderDecodingTests/`.
- Changed filtering/geospatial behavior: update `Shared/Geography/` and expand `Tests/GeographyTests/`.
- Changed shared persistence or refresh/backoff behavior: use `Shared/Caching/` and `Tests/CacheTests/`; verify both app and widget paths.
- New user-facing state: trace from `AppViewModel` through `App/Views/`, then consider the widget-specific equivalents in `Widget/SkyBubbleWidget.swift` and `Widget/WidgetViews/`.
