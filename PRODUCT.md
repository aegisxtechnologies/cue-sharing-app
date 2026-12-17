# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Stack

Flutter with Firebase (phone OTP sign-in, Firestore, push notifications). Confirmed by the user on 2026-12-15. One Flutter codebase ships to Android and iPhone with the same Material 3 look on both. On iPhone it still owes the OS guarantees: safe-area insets, Reduce Motion and edge-swipe back.

## Users

Primary: friend groups who play snooker at clubs in Pakistani cities (Karachi, Lahore, Islamabad, Rawalpindi, Peshawar, Quetta). They play a few times a week with the same people and want to keep the score between friends. Secondary, after the friend circle works: competitive players who chase a rating and a ranking. The user (Abdullah, Karachi) is the first user and the product owner.

Job: challenge a friend, play, record the result together, and see who is ahead.

## Product Purpose

CueUp is a social app for snooker players. Friends challenge each other, log results, and watch ratings, match history, clubs and the Pakistan pros in one place, with a small feed of posts. It exists so people open it often and use it for fun. Success is friends challenging each other again and again.

Phase 1 scope (51 screens): phone sign-in, profile, friends, challenges, result confirmation, feed, clubs and Pakistan pros. Tournaments, badges and share cards are Phase 2.

## Positioning

Two things a neighbouring app could not truthfully copy: (1) ratings change only after both players confirm the score, so there are no fake results; (2) the app is built around Pakistan's clubs and Pakistan's top players, not a generic global ladder.

## Operating Context

Used on a phone at or around a club table, often one-handed and in low light. Results are entered right after a match, with the opponent present or reachable on WhatsApp. Friends join through WhatsApp invites and phone contacts. Typical formats are 15 reds, 10 reds and 6 reds, best of 1, 3 or 5 frames.

## Capabilities and Constraints

- Sign-in is by phone number (OTP, +92 numbers). No email or password.
- A result counts only when the other player confirms it. There is a dispute path (wrong frame count, we did not play, wrong opponent, something else).
- Rating is Elo-style (K = 24). After entering their name, username and city, new players choose one of seven starting ratings on a separate screen. After setup, confirmed matches change the rating.

- No betting and no money in the product. "Betting or gambling" exists only as a report reason.
- Pakistan pros data comes from news reports (Dawn, Geo, Daily Times, Business Recorder, January 2026). There is no public PBSA API. The UI says this is not an official PBSA ranking. Never present it as official.
- Moderation in Phase 1: report post, block user, report fake score.
- Undecided: UI language (English today; Urdu or Roman Urdu not decided), real club list and how clubs get verified, app store name (CueUp is a working name), first launch city.

## Rating tiers

| Elo | Tier | Starting Elo |
| --- | --- | ---: |
| Below 400 | Beginner | 200 |
| 400–799 | Intermediate | 600 |
| 800–1199 | Shotmaker | 900 |
| 1200–1599 | Break Builder | 1200 |
| 1600–1999 | Club Ace | 1600 |
| 2000–2399 | Cue Master | 2000 |
| 2400+ | Snooker Legend | 2400 |

## Brand Commitments

Working name: CueUp. The visual language follows the CueCloud mobile app (a dark Material 3 theme; tokens live in `cue-snooker/apps/mobile/src/style.css` and `design/cuecloud-mockups/README.md`). The user asked for this theme explicitly. UI copy is plain English in sentence case; buttons name their action.

## Evidence on Hand

- `PLAN.md`: product plan (competitors, features, fun mechanics, data model, roadmap, risks).
- `CueUp-Phase1-screens.html`: working prototype of all 51 Phase 1 screens, with the full flow from sign-in to a rating change.
- `screens/` and `all-screens-overview.png`: PNG exports of every screen.
- Design canvas: https://claude.ai/artifact/PFL2qj9VThvDQbNEkXdgkJ (51 linked artboards).
- Pakistan pros: six names from the January 2026 reports (Asif, Rana Irfan Mahmood, Asjad Iqbal, Shahid Aftab, Awaisullah Munir, Babar Masih).
- Not on hand: real clubs, real users, real match data, tournament data, photos, logo. All other names, clubs and ratings in the prototype are invented placeholders. Do not present them as real.

## Product Principles

1. Both players agree before the score counts. Trust comes before fun.
2. Built for the table: one hand, low light, thirty seconds from "we finished" to "result entered".
3. Friends first. The feed, rankings and clubs rank people you know above strangers.
4. Pakistan first. Local clubs, local pros, +92 numbers, honest about what is and is not official.
5. Play, never pay. No betting, no stakes, no money.
