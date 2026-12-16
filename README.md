# CueUp (working name)

A social app for snooker players: challenge friends, confirm results together, track a rating, and find clubs and Pakistan's top players. Phase 1 design.

## What is here

- `CLAUDE.md` - project brief and rules for the coding agent (Claude Code reads it automatically).
- `docs/BUILD_PROMPT.md` - the phased prompt to build the Flutter app from the screens.
- `docs/SETUP.md` - installing Android Studio, Flutter and Firebase (in Hinglish).
- `prototype/CueUp-Phase1-screens.html` - open in a browser. A working prototype of all 53 Phase 1 screens, with the full flow from sign-in to a rating change. The left panel switches between a phone view and an all-screens gallery.
- `screens/` - PNG export of every screen, numbered in flow order, plus `all-screens-overview.png`.
- `brand/` - app icon (1024 and 512), Android adaptive icon layers, themed icon, notification icon, wordmark lockups, and the SVG sources.
- `PRODUCT.md` - who the app is for, positioning, constraints and principles.
- `docs/PLAN.md` - product plan, competitors, features, data model, stack and roadmap.

## Stack

Flutter (Dart), Material 3, Riverpod, go_router. Firebase: Authentication (phone OTP), Firestore, Storage, Cloud Messaging, Cloud Functions (TypeScript). The Flutter app will live in `app/`, the backend files in `firebase/`.

## Phase 1 scope

Splash and sign-in (phone OTP), profile setup, feed, challenges, result entry and confirmation, matches, friends, clubs, Pakistan pros, profile and settings, plus loading and offline states.

## Notes

- No betting and no money in the product.
- All names, clubs and ratings are invented placeholders, except the six Pakistan pros, who come from January 2026 news reports. That list is not an official PBSA ranking.
