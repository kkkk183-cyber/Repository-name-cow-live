# Cow Live — Android starter

This is the first runnable UI prototype for an Android-first interactive livestream app.

## What is included
- Flutter screen for a live-room layout.
- Gift tray with five sample gifts.
- Local demo reactions when a gift is tapped.
- Node.js token endpoint for LiveKit. API secrets stay on the server.

## Important status
The current Flutter screen is a **local UI demo**, not yet a public production livestream. The gift buttons simulate events on the current device. Real public rooms need the LiveKit room connection, a stream publisher/host flow, realtime data-event handling, chat moderation, persistence, and a trusted payment/receipt validation service before real-money gifts are enabled.

## Run the Flutter app
1. Install Flutter and Android Studio, including Android SDK tools.
2. From this folder, run `flutter create . --platforms=android` (if Android platform files are not present).
3. Run `flutter pub get`.
4. Run `flutter run` with an Android device or emulator connected.

## Run the token server
1. Install Node.js 20+.
2. `cd server && npm install`
3. Copy `.env.example` to `.env` and fill in credentials from a LiveKit project.
4. `npm start`

The endpoint is `POST /api/token` with JSON such as:

```json
{"roomName":"cow-room-1","identity":"viewer-123","canPublish":false}
```

It returns `server_url` and `participant_token` for the client to use with `livekit_client`.

## Production architecture
- Android app: Flutter + `livekit_client`.
- Realtime media: LiveKit Cloud or self-hosted LiveKit.
- Backend: Node.js token service + database + moderation.
- Gift flow: app purchase -> server receipt verification -> server-authorized gift event -> LiveKit data broadcast -> cow animation on every viewer device.

Never trust a client-sent gift event as proof of payment. Never ship LiveKit API secrets in the app. Add rate limits, reporting/blocking, age and content policies, and store billing compliance before public launch.

## Background and audio sources
- Meadow photograph: Ben Kupke, Unsplash, used under the Unsplash License: https://unsplash.com/photos/wooden-fence-in-a-green-meadow-with-mountains-behind-13QwAXAD33o
- Rain recording: “Rain (1).ogg” by ezwa, released to the public domain: https://commons.wikimedia.org/wiki/File:Rain_(1).ogg
- Ambient music: “Promise.ogg” by Keith Adler, released to the public domain: https://commons.wikimedia.org/wiki/File:Promise.ogg

The meadow photograph and the two audio tracks are loaded from the internet, so they require an internet connection.

## Current references
- LiveKit Flutter SDK: https://docs.livekit.io/reference/client-sdk-flutter/index.html
- LiveKit Flutter quickstart: https://docs.livekit.io/transport/sdk-platforms/flutter/
- LiveKit connection concepts: https://docs.livekit.io/intro/basics/connect/
- Flutter Android setup: https://docs.flutter.dev/platform-integration/android/setup
