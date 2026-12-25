# SkyBubble Privacy

SkyBubble is designed to work with a manually selected city or coordinate. It requests no device location permission unless a future "Use my current location" flow is explicitly added by the developer.

The initial app stores saved locations, user preferences, and the latest normalized flight summary locally. App and widget sharing uses the configured App Group.

When configured for a production backend, SkyBubble sends only the selected latitude, longitude, radius, and ordinary request metadata required by HTTPS. The backend should return only normalized aircraft fields needed for display.

SkyBubble does not include analytics SDKs, advertising SDKs, passenger identification, aircraft-owner identification, or long-term histories of individual aircraft.

The app must display:

> For informational purposes only. Coverage, accuracy, and latency vary.

Provider attribution must be shown wherever the provider licence requires it.

No provider secrets should be stored in source code, UserDefaults, widget timelines, logs, crash reports, or app preferences. Developer-only credentials belong in Keychain.

