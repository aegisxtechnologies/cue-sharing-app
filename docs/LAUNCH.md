# Launch: what is left, how CueUp earns, where it can go

Written December 2026. Prices, ad rates and laws change; check the linked pages before acting on them.

## 1. What is left before release

The owner chose to leave these until the end. Everything else is built and tested on the local emulators.

### Firebase Blaze plan
1. Upgrade `cueup-b02a0` to Blaze and set a budget alert (for example US$10 a month).
2. Storage: "Get started", location `asia-south1`.
3. From `firebase/`: `firebase deploy --only functions,storage --project cueup-b02a0`.
4. Test the live app end to end on a real phone: Google sign-in, challenge, result, confirm (rating moves), dispute, push notifications, profile photo, account deletion.

### Google Play
1. Play Console account (one-time US$25).
2. Store listing: name, short and long description, screenshots (from `screens/`), icon and feature graphic (from `brand/`).
3. Content rating questionnaire, target audience (13+), Data safety form (matches the privacy policy at the Hosting site), privacy policy URL, account deletion URL.
4. Upload the release bundle: `flutter build appbundle --release --dart-define=USE_FIREBASE=true`.
5. Play App Signing: add the Play signing key's SHA-1 and SHA-256 to Firebase and to the restricted Android API key.
6. Internal testing track first, then closed testing with friends (new personal developer accounts must run a closed test with testers before production; check the current rule in Play Console).
7. Put the store link in the WhatsApp invite text.

### App Check
Enforce for Firestore only after installs from a Play testing track show mostly verified requests in the Firebase console.

### iPhone (after the Android launch)
iOS settings and Firebase config, photo permission text, Google sign-in URL scheme, push capability (APNs key), and Sign in with Apple (Apple asks apps that offer Google sign-in to also offer a privacy-friendly option such as Sign in with Apple). Needs a Mac or a cloud Mac build, and the Apple Developer Program (US$99 a year).

## 2. How CueUp can earn

A free app earns nothing per download. Money comes from these, best first for CueUp:

| Way | Who pays | Fit | Notes |
| --- | --- | --- | --- |
| Club partnerships | Clubs | Best | Featured listing with photos and a verified badge, tournament tools, club leaderboard. Clubs get players; 20 to 30 paying clubs beat ads at this size. Check Google Play's payments policy for how to charge for anything sold inside the app. |
| Sponsors | Cue, chalk and table brands, big clubs | Good once there are players | "City ladder presented by ...", sponsored tournaments. Sponsors pay for reach, so this needs active players first. |
| Optional Pro (in-app purchase) | Players | Careful | Cosmetics and extras only (Pro badge, result cards for WhatsApp, deeper stats), through Google Play Billing (Google keeps 15% of the first US$1M a year). Challenges, ratings and confirmation stay free. `PRODUCT.md` says "Play, never pay"; the owner decides. |
| Ads (AdMob, not AdSense) | Advertisers | Last | Low rates in Pakistan, hurts the clean design, needs a consent screen and policy updates. Gambling ads must be blocked. |

Never: betting, stakes, entry fees between players, or anything that moves money between players.

Pakistan works for getting paid: Google Play supports Pakistani developer and merchant accounts, sales in PKR, and bank transfer payouts ([Google Play: supported locations](https://support.google.com/googleplay/android-developer/answer/9306917), [wire transfer payouts](https://support.google.com/googleplay/android-developer/answer/2700656)).

Order: launch free with no ads, grow in one or two cities, then sell to clubs, then sponsors, then optional Pro.

## 3. Where CueUp can go

Google Play lets a free app go to almost every country (not mainland China, where Google Play is not available). Earning follows the same model in every country: clubs, sponsors, optional Pro.

The app today is built for snooker in Pakistan (formats in reds, Pakistan cities, Pakistan pros, PBSA wording). Other snooker countries need small changes; pool countries need bigger ones.

### Snooker countries (small changes)

| Country | Why | What changes |
| --- | --- | --- |
| UAE, Saudi Arabia, Qatar, Oman, Bahrain, Kuwait | Many Pakistani and Indian players, snooker clubs in every big city | City list per country. Same language and formats. Easiest next step. |
| UK, Ireland | Home of snooker, many clubs and league players | City list, UK pros instead of Pakistan pros, stronger privacy rules (UK GDPR). Strong competitors (WPBSA Play Snooker, CuePal). |
| India | Huge snooker and billiards scene | City list, Indian pros, India's data protection law (DPDP Act). See the note below. |
| Thailand, Hong Kong, Malaysia | Snooker is popular | City list, local pros, local language later. |

### Pool countries (8-ball and 9-ball: bigger changes)

Indonesia, the Philippines, the USA and much of Europe play mostly pool. CueUp would need:

- a game type on every challenge and result (snooker, 8-ball, 9-ball), with a separate rating per game;
- pool scoring (racks won, race to N, no breaks in points), and different stats;
- local pros, cities and later languages (Bahasa Indonesia, Filipino);
- for Indonesia: registration as a private electronic system operator (PSE) with the Ministry of Communication and Digital Affairs, which applies to foreign apps that serve Indonesian users ([Komdigi enforcement, RRI](https://rri.co.id/en/national/2737064/ministry-calls-25-private-pses-to-complete-registration), [registration guide](https://www.cekindo.com/blog/pse-for-foreign-platforms)).

### India note

No report was found of India banning Pakistani apps on Google Play. In 2025, during India-Pakistan tensions, India ordered Pakistani content off streaming services and blocked Pakistani accounts on X, and it ordered thousands of mostly China-linked apps removed ([storyboard18](https://www.storyboard18.com/how-it-works/meity-directs-google-to-remove-over-3000-apps-citing-india-pakistan-tensions-81197.htm), [Yahoo News](https://www.yahoo.com/news/indian-government-orders-ban-pakistani-133652527.html), [Lokmat Times](https://www.lokmattimes.com/national/all-pakistani-handles-on-x-blocked-in-india-ban-on-youtube-channels-stays/amp)). A Pakistan-branded app in India carries political risk. A neutral brand, or a partner or company in another country, lowers it.

### Recommended order

1. Pakistan, one or two cities first (Lahore, Karachi).
2. The Gulf (same players, almost no changes).
3. UK and other snooker countries.
4. Pool countries, after adding game types.

Before each new country: check its privacy law, update the privacy policy and Data safety form, and choose the countries in Play Console (Production > Countries/regions).
