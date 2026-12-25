# SkyBubble Architecture

SkyBubble uses a provider-neutral flight-data layer.

`FlightDataProviding` defines the shared contract:

```swift
func aircraft(near center: Coordinate, radiusKilometers: Double) async throws -> FlightSnapshot
```

The default provider is deterministic mock data, so the app and widget run without an API account.

## Data Modes

- Mock: local fictional fixtures around Barcelona, London, New York, and Tokyo.
- Production proxy: calls a developer-owned HTTPS backend at `/v1/aircraft/nearby`.
- Direct development: disabled unless a local developer configuration and written licence confirmation are present. Credentials are read from Keychain, not source code.

## Shared State

The main app and WidgetKit extension share saved locations, preferences, and cached snapshots through the App Group placeholder:

`TEAM_ID.group.com.example.SkyBubble`

Replace `TEAM_ID`, `com.example.SkyBubble`, and `com.example.SkyBubble.Widget` in Xcode before signing or distributing.

## Geographic Filtering

For bounding-box providers, the app converts center/radius to a latitude/longitude box, queries that box, then applies an exact circular distance filter locally. The geography utilities handle International Date Line wrapping and polar latitude clamping.

Widget aircraft dots use a local equirectangular projection with longitude scaled by `cos(latitude)`. This is suitable for the configured 10-250 km radius visualization but is not a navigation-grade projection.

## Widget Refresh

WidgetKit controls scheduling. The widget uses cached snapshots and asks for timelines roughly every 20 minutes, subject to system scheduling and provider limits. It always displays the observed data timestamp and a relative freshness label.

