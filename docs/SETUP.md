# Setup: Android Studio, Flutter and Firebase (Windows)

Ye steps aapko khud karne hain, Claude Code ye nahi kar sakta (login aur installs aapke account se hote hain). Pehle poora Phase 1 mock data par chalega, isliye Firebase ke steps (5 se 7) tab tak ruk sakte hain jab tak screens bann jayen.

## Kaunsi technology kyun

| Kaam | Technology | Kyun |
|---|---|---|
| App (Android + iPhone) | Flutter, language Dart | Ek code dono phones ke liye, Android Studio mein chalta hai, Material 3 look aasani se milta hai |
| Login | Firebase Authentication (phone OTP) | Pakistan mein sab ke paas number hai |
| Database | Cloud Firestore | Matches, friends, feed. Server nahi chalana |
| Photos | Cloud Storage | Post aur profile photos |
| Notifications | Firebase Cloud Messaging | "Usman ne challenge bheja" |
| Rating ka hisaab | Cloud Functions (TypeScript) | Rating phone se nahi, server se badle, warna koi bhi apni rating badal lega |

Rust ya apna server abhi nahi chahiye. Wo tab sochen jab Firebase ka kharcha ya limits dikhne lagen.

## Steps

1. **Git for Windows** aur **Node.js (LTS)** install karein (agar nahi hain). `git --version` aur `node --version` se check karein.
2. **Android Studio** (poora version) install karein: https://developer.android.com/studio . Pehli baar chalne par SDK install hone dein.
3. **Flutter SDK** install karein (stable channel): https://docs.flutter.dev/install . Zip extract karke `flutter\bin` ko PATH mein daalein. Phir Android Studio mein: Settings, Plugins, "Flutter" install karein (Dart saath aata hai).
4. Terminal mein `flutter doctor` chalayein, aur jo jo cross (X) aaye wo theek karein. Android licenses ke liye: `flutter doctor --android-licenses`. Ek emulator banayein (Android Studio, Device Manager) ya phone par USB debugging chalayein.
5. **Firebase project** banayein: https://console.firebase.google.com , "Add project", naam CueUp.
6. **Phone login on karein**: Authentication, Sign-in method, Phone. Dhyan rahe: Firebase ke hisab se OTP SMS bhejne ke liye **Blaze (pay as you go) plan** chahiye, jisme card lagta hai, aur har SMS ka paisa lagta hai. Test karne ke liye Firebase "test phone numbers" deta hai jin par asli SMS nahi jata. Plan ka haal firebase.google.com/pricing par dekh lein, kyunki ye badal sakta hai.
7. Terminal mein:
   ```
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
   Phir `app` folder ke andar (Phase 6 mein, Claude Code ke kehne par): `flutterfire configure`.
8. Android phone par asli OTP ke liye Firebase console mein app ka **SHA-1 fingerprint** daalna padta hai (project settings, Android app). Claude Code Phase 6 mein batayega kaise nikalna hai.

## Kaam ka tareeka

1. Repo clone karein ya wo folder kholein: `cue-sharing-app`.
2. Terminal mein us folder mein `claude` chalayein (Claude Code). Wo `CLAUDE.md` khud padh leta hai.
3. `docs/BUILD_PROMPT.md` ka prompt (line ke neeche wala hissa) paste karein. Ek phase ek baar. Har phase ke baad dekhein, phir "continue to phase N" likhein.
4. Android Studio mein **`app` folder** kholein (poora `cue-sharing-app` nahi). Wahi se emulator par run aur debug karein.
5. Har phase ke baad `git commit` aur `git push`.

## Ye Phase 1 ke bahar hai

Tournaments, badges, share cards, aur admin panel Phase 2 mein hain. Pehle dosto ko app dikha kar dekhein ki wo challenge karte hain ya nahi.
