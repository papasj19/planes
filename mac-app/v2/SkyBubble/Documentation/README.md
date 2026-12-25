# SkyBubble

SkyBubble is a native macOS SwiftUI app with a WidgetKit desktop widget that shows the latest available aircraft positions near a selected city or coordinate.

The project runs with mock fictional data by default. No API account is required.

## Requirements

- Xcode 16.2 or later on macOS
- macOS SDK 15.2 from the installed Xcode
- macOS deployment target 14.0

## Identifiers To Replace

Before signing or distributing, replace these placeholders in target settings and entitlements:

- App bundle identifier: `com.example.SkyBubble`
- Widget bundle identifier: `com.example.SkyBubble.Widget`
- App Group: `TEAM_ID.group.com.example.SkyBubble`

Enable the App Group for both the app target and widget extension in your Apple Developer account.

## Running

1. Open `SkyBubble.xcodeproj`.
2. Select the `SkyBubble` scheme.
3. For local unsigned builds, Xcode may need a personal team or `CODE_SIGNING_ALLOWED=NO` from the command line.
4. Run the app. It starts in Mock mode with saved locations for Barcelona, London, New York, and Tokyo.

Command-line build:

```bash
xcodebuild -project SkyBubble.xcodeproj -scheme SkyBubble -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```

Run tests:

```bash
xcodebuild -project SkyBubble.xcodeproj -scheme SkyBubble -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO test
```

## Widget

The Widget Extension target is already included. After building the app once:

1. Open macOS widget gallery.
2. Search for SkyBubble.
3. Add the small or medium widget.
4. Configure it with a saved location.

Tapping the widget opens the app using a `skybubble://location/{id}` deep link.

If you ever need to recreate the extension manually in Xcode, choose File > New > Target > Widget Extension, name it `SkyBubbleWidgetExtension`, set the bundle identifier to `com.example.SkyBubble.Widget`, enable App Intents, and add the same App Group entitlement as the app target.

## Production Backend

Set the provider mode to `Production Proxy` and configure the backend base URL in Settings. The app calls:

```text
GET /v1/aircraft/nearby?lat={latitude}&lon={longitude}&radius_km={radius}
```

The backend must own the aviation-provider credential, enforce rate limits, validate input, cache appropriately, and return the normalized JSON schema documented in the product request.

HTTPS is required except for explicitly marked localhost development URLs.

## Direct Development Provider

Direct provider access is disabled until you confirm a suitable licence in writing and complete `Documentation/DATA_PROVIDER_CHECKLIST.md`.

Use `Config/SkyBubbleDeveloperConfiguration.example.json` as a dummy template only. Real local config files and credentials are ignored by Git. Store the credential in Keychain from the app Settings screen.

## Safety Notes

SkyBubble is for informational purposes only. Coverage, accuracy, and latency vary. It must not be used for navigation, safety-critical decisions, or tracking a private individual.

## Manual Xcode Actions Not Automated

- Replace the placeholder app and widget bundle identifiers.
- Replace `TEAM_ID.group.com.example.SkyBubble` with a real App Group.
- Select a signing team for both targets.
- Enable the App Group capability for both targets in the Apple Developer portal and Xcode.
- Confirm any aviation data-provider licence in writing before enabling direct development access.
