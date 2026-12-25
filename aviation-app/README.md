# Wingbook for iPhone

Snap a plane, identify it, collect it, and see live planes around you.

## What you need

- A Mac and your iPhone on the same Wi-Fi
- Node.js, the LTS version, from https://nodejs.org
- A free Expo account from https://expo.dev/signup
- The free **Expo Go** app from the App Store

## Run it on your iPhone with Expo Go

1. Unzip the project. In Terminal, type `cd ` (with a space), drag the `wingbook-app` folder into the window, and press Return.
2. Run these one at a time:

       npm install
       npx expo login
       npx expo start

3. On the iPhone, open Expo Go and sign in with the same Expo account.
4. Open the Camera app and point it at the QR code in Terminal. Wingbook opens in Expo Go.
5. Allow the camera, location and local network when asked.

Keep Terminal open while you test. Press Control-C to stop.

### If it doesn't open

- **"Project is incompatible with this version of Expo Go":** this project uses Expo SDK 58. Update Expo Go in the App Store. If that doesn't fix it, use the Xcode route below.
- **It never connects:** check that both devices are on the same Wi-Fi, or run `npx expo start --tunnel`.

## Put it on your Home Screen with Xcode

This installs Wingbook as its own app. A free Apple ID works, but the app stops opening after 7 days and needs installing again.

1. Install Xcode 27 or later from the Mac App Store. Open it once and let it finish setting up.
2. In Xcode, open Settings, then Accounts, and add your Apple ID.
3. Connect the iPhone by cable and tap Trust. On the iPhone, turn on Settings > Privacy & Security > Developer Mode.
4. In Terminal, in the `wingbook-app` folder, run:

       npm install
       npx expo run:ios --device --configuration Release

5. If the iPhone refuses to open the app, go to Settings > General > VPN & Device Management and trust your Apple ID.

If signing fails, open the project with `xed ios`. Under Signing & Capabilities, choose your team. If the name is already taken, change `bundleIdentifier` in `app.json` to something unique, delete the `ios` folder and run step 4 again.

Expo Go and the Home Screen app keep separate collections.

## Turn on photo identification

Wingbook uses Claude through the Anthropic API. This is billed separately from a Claude subscription.

1. Create a key and add credit at https://platform.claude.com. Set a low spending limit.
2. In Wingbook, open Settings, paste the key and tap Save key.

Without a key, everything else works: you can type a model, or save a photo and identify it later.

## Before you give it to anyone else

- **API key:** the key stays in the iPhone's secure storage, which suits testing on your own phone. A public app needs a small server that holds the key. Never put your key in the code.
- **Flight data:** adsb.fi is free for personal, non-commercial use only, and must be credited. A public or paid app needs a different data agreement. Change it in `src/nearby.ts`.
- **Backups:** collections live only on the phone. Deleting the app deletes them.

## Where things are

| File | What it does |
| --- | --- |
| `App.tsx` | Tabs and header |
| `src/screens/` | Each screen |
| `src/ai.ts` | Photo identification |
| `src/nearby.ts` | Live flight data and aircraft type names |
| `src/data.ts` | Sets, known places and sample planes |
| `src/art.ts` | Plane drawings |
