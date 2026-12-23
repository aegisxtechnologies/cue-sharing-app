# CueUp (working name)

A social app for snooker players in Pakistan. Friends challenge each other, both players confirm the score, and a rating moves. There is a small feed, a list of clubs and a list of Pakistan's top players.

Status (December 2026): the Phase 1 Android app is built and tested against the local Firebase emulators. The live Firebase project runs the database rules, indexes and website. Cloud Functions, Storage, the Play Store listing and the iPhone build are left for the end (see `docs/LAUNCH.md`).

## What is here

| Path | What it is |
| --- | --- |
| `app/` | The Flutter app (Android first, iPhone later). Open this folder in Android Studio. See `app/README.md`. |
| `firebase/` | Database rules, Cloud Functions, website pages and backend tests. See `firebase/README.md`. |
| `docs/LAUNCH.md` | What is left before release, how the app can earn, and which countries it can go to. |
| `docs/PLAN.md` | Product plan, competitors, data model and roadmap (Hinglish). |
| `docs/SETUP.md` | Installing Android Studio, Flutter and Firebase (Hinglish). |
| `docs/BUILD_PROMPT.md` | The phased prompt the app was built from. |
| `PRODUCT.md` | Who the app is for, and what it must never do. |
| `CLAUDE.md` | Project brief and rules for the coding agent. |
| `prototype/CueUp-Phase1-screens.html` | Working prototype of all 53 screens. Open in a browser. |
| `screens/` | PNG of every screen, in flow order. |
| `brand/` | App icon, adaptive icon layers, notification icon, wordmark. |
| `.github/workflows/ci.yml` | Checks every push: format, analyze and tests for the app, build and emulator tests for the backend. |

## Stack

- App: Flutter and Dart, Material 3, Riverpod, go_router.
- Backend: Firebase. Authentication (Google sign-in), Cloud Firestore, Cloud Storage (profile photos), Cloud Messaging (push), Cloud Functions in TypeScript (ratings, disputes, notifications, account deletion), Crashlytics, App Check, Hosting (privacy policy, terms, account deletion page).

## What the app does

Google sign-in, profile setup with a chosen starting rating, friends and friend requests, challenges (send, accept, decline, cancel), result entry with confirmation or dispute by the opponent, an Elo rating (K = 24) moved only by a Cloud Function, match history and head-to-head, a feed with posts, Shabash and comments, clubs (join, members, suggest a club), Pakistan pros, notifications and push, profile photos, privacy settings, blocking and reporting, a moderation screen, and complete account deletion.

## Rules that never change

- No betting and no money between players. "Betting or gambling" exists only as a report reason.
- A result counts only after the other player confirms it.
- A player's email and phone number are never shown to anyone else.
- All names, clubs and ratings in the sample data are invented, except the six Pakistan pros, who come from January 2026 news reports. That list is not an official PBSA ranking.

## Quick start

```
cd app
flutter pub get
flutter run          # sample data, no Firebase needed
flutter test
```

To run against a local database with the real rules and functions, see `firebase/README.md`.
