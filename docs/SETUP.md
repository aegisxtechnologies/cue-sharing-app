# Setup: Android Studio, Flutter and Firebase (Windows)

Ye steps aapko khud karne hain, Claude Code ye nahi kar sakta (login aur installs aapke account se hote hain). Pehle poora Phase 1 mock data par chalega, isliye Firebase ke steps (5 se 7) tab tak ruk sakte hain jab tak screens bann jayen.

## Kaunsi technology kyun

| Kaam | Technology | Kyun |
|---|---|---|
| App (Android + iPhone) | Flutter, language Dart | Ek code dono phones ke liye, Android Studio mein chalta hai, Material 3 look aasani se milta hai |
| Login | Firebase Authentication (Google sign-in) | Har Android phone par Google account hota hai, SMS ka kharcha nahi. Phone OTP ka code rakha hai lekin band hai |
| Database | Cloud Firestore | Matches, friends, feed. Server nahi chalana |
| Photos | Cloud Storage | Profile photos |
| Notifications | Firebase Cloud Messaging | "Usman ne challenge bheja" |
| Rating ka hisaab | Cloud Functions (TypeScript) | Rating phone se nahi, server se badle, warna koi bhi apni rating badal lega |

Rust ya apna server abhi nahi chahiye. Wo tab sochen jab Firebase ka kharcha ya limits dikhne lagen.

## Steps

1. **Git for Windows** aur **Node.js (LTS)** install karein (agar nahi hain). `git --version` aur `node --version` se check karein.
2. **Android Studio** (poora version) install karein: https://developer.android.com/studio . Pehli baar chalne par SDK install hone dein.
3. **Flutter SDK** install karein (stable channel): https://docs.flutter.dev/install . Zip extract karke `flutter\bin` ko PATH mein daalein. Phir Android Studio mein: Settings, Plugins, "Flutter" install karein (Dart saath aata hai).
4. Terminal mein `flutter doctor` chalayein, aur jo jo cross (X) aaye wo theek karein. Android licenses ke liye: `flutter doctor --android-licenses`. Ek emulator banayein (Android Studio, Device Manager) ya phone par USB debugging chalayein.
5. **Firebase project** banayein: https://console.firebase.google.com , "Add project", naam CueUp.
6. **Google login on karein**: Authentication, Sign-in method, Google. (Ye `cueup-b02a0` mein ho chuka hai. Phone login band hai.)
7. Terminal mein:
   ```
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
   Phir `app` folder ke andar (Phase 6 mein, Claude Code ke kehne par): `flutterfire configure`.
8. Google login ke liye Firebase console mein app ke **SHA-1 aur SHA-256 fingerprints** daalne padte hain (project settings, Android app). Debug aur upload key ke daal diye gaye hain. Play Store par jaate waqt Play signing key ke bhi daalne honge (dekhein `docs/LAUNCH.md`).

## Kaam ka tareeka

1. Repo clone karein ya wo folder kholein: `cue-sharing-app`.
2. Terminal mein us folder mein `claude` chalayein (Claude Code). Wo `CLAUDE.md` khud padh leta hai.
3. `docs/BUILD_PROMPT.md` ka prompt (line ke neeche wala hissa) paste karein. Ek phase ek baar. Har phase ke baad dekhein, phir "continue to phase N" likhein.
4. Android Studio mein **`app` folder** kholein (poora `cue-sharing-app` nahi). Wahi se emulator par run aur debug karein.
5. Har phase ke baad `git commit` aur `git push`.

## Ab kya haal hai (Dec 2026)

Phase 1 ban chuka hai aur local emulators par test ho chuka hai. Baqi kaam (Blaze, Play Store, iPhone) `docs/LAUNCH.md` mein likha hai.

## Ye Phase 1 ke bahar hai

Tournaments, badges, share cards, aur admin panel Phase 2 mein hain. Pehle dosto ko app dikha kar dekhein ki wo challenge karte hain ya nahi.
