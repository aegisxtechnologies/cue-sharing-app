# CueUp — Snooker Social App (Working Title)

*Product plan, Hinglish mein. App ka naam abhi sirf placeholder hai ("CueUp"), baad mein badal sakte hain.*

> **Update (Dec 2026):** Phase 1 ban chuka hai. Login ab **Google sign-in** se hai (phone OTP band). Launch se pehle ka kaam, paisa kamane ke tareeqe aur kin mulkon mein app ja sakti hai: `docs/LAUNCH.md`.

---

## 1. Idea ek line mein

**"Snooker ka Instagram + Challenge button."** Dost ek-doosre ko challenge karte hain, har match ka record rehta hai, clubs aur tournaments ek jagah dikhte hain, aur Pakistan ke top players ki khabar bhi wahin milti hai.

Maqsad: log isse **fun ke liye, roz** kholein, sirf tab nahi jab match khelna ho.

---

## 2. Market mein pehle se kya hai (research)

Search mein jo apps mile:

| App | Kya karta hai | Kami |
|---|---|---|
| **CuePal** | Match log, global rating (CGR), clubs, tournaments, practice drills | Global focus, Pakistan ke clubs/culture ke liye nahi bana |
| **Play Snooker (WPBSA)** | Official ranking, match record, tournaments, clubs se connect | UK/official-federation style, social/fun side halki |
| **Snooker Slam** | Clubs, tournaments, rankings | Abhi bohat chhota (reviews kam) |
| **Snooker Live** | Pro players ke live scores | Sirf pros, dosto ka game nahi |
| **Snooker Blitz / Elite Online / Stars** | Phone par snooker *khelne* wale games | Real table ka record nahi, asli snooker nahi |

**Gap jo hum bhar sakte hain:** Pakistan ka club culture (dost milte hain, club mein khelte hain), Roman Urdu/Urdu feel, WhatsApp par sharing, aur "dost vs dost" bragging rights. Mujhe search mein koi aisi app nahi dikhi jo specifically Pakistan ke liye bani ho, lekin ye pakka check karna baqi hai (Play Store Pakistan mein khud dekhna behtar hoga).

---

## 3. Aapki 5 cheezein, features mein

| Aapne kaha | Feature |
|---|---|
| Dost ek-doosre ko challenge karen | **Challenge flow:** dost chuno → format (15/10/6 reds) → frames → club → time → bhej do. Dost accept/decline karta hai. |
| Jo games khelin wo show hon | **Match History:** har result, frames score, highest break, kis club mein. Profile par stats. |
| Doston ke saath khelin wo show hon | **Head-to-Head:** "Hamza se 4–2 aage ho". Friends leaderboard. |
| Different clubs show hon | **Clubs:** list, city, tables, timing, members, "Join" aur "Yahan challenge karo". |
| Tournaments show hon | **Tournaments:** upcoming/completed, register button, bracket/result. |
| Pakistan ke top players | **Pakistan Pros:** national champions aur top names, unki achievements, (baad mein) official PBSA ranking. |
| Chhoti Insta-jaisi feed | **Feed:** result cards, century break posts, challenge calls, tournament news, shabash/comment. |

---

## 4. "Log zyada use karein" ke liye fun mechanics

Ye hi is app ko sirf scorebook se zyada bana'te hain:

1. **Auto-post:** match ka result save karte hi ek khoobsurat result card feed par ja sakta hai (WhatsApp/Instagram par share bhi).
2. **Rating (Elo jaisi):** har match ke baad rating badhti/ghat'ti hai. Dost se haarne par badla lene ka dil karta hai ("Rematch" button).
3. **Badges:** *First Win*, *Century Club* (100+ break), *3-Win Streak*, *Giant Killer* (apne se oonchi rating wale ko haraya).
4. **Break of the Week:** har hafte sabse bada break feature hota hai.
5. **Rivalries:** do dost jo bar-bar khelte hain unki ek "rivalry card" bani rehti hai.
6. **Club ladder:** har club ka apna leaderboard, taake club mein bhi muqabla ho.
7. **Weekly streak:** hafte mein 1 match = streak chalti rehti hai.
8. **Notifications:** "Hamza ne aapko challenge kiya", "Aapka rating top 3 mein aa gaya".

**Zaroori faisla: paise ki shart (betting) NAHI.** Pakistan mein snooker par side-bet aam hai, lekin app mein real-money wager rakhne se (a) legal masle, (b) Play Store/App Store reject ho sakta hai. Challenge sirf *bragging rights* aur virtual coins par rakhein.

---

## 5. Screens (prototype mein bani hui)

1. **Feed**: post composer, posts (result card / break / challenge), like, comment.
2. **Play**: aapka rating + W/L, "Challenge a friend", aaye hue challenges, upcoming matches, result enter karna, friends list.
3. **Explore**: Clubs | Tournaments.
4. **Stars**: Pakistan Pros | Friends Leaderboard.
5. **Profile**: stats, badges, match history, head-to-head.

Baad ke screens (abhi prototype mein nahi): login (phone OTP), notifications, club page, tournament bracket, chat, settings, admin panel.

---

## 6. Data model (simple version)

```
User         id, name, handle, phone, city, photo, rating, createdAt
Friendship   userA, userB, status (pending/accepted)
Club         id, name, city, address, tables, hours, ownerId, verified
ClubMember   clubId, userId, role
Challenge    id, fromId, toId, format, frames, clubId, when, message, status
Match        id, playerA, playerB, framesA, framesB, highBreakA, highBreakB,
             format, clubId, playedAt, confirmedByBoth
Post         id, authorId, type, text, matchId?, photoUrl?, createdAt
Like/Comment postId, userId, text?
Tournament   id, name, clubId?, format, startDate, status, entryFee, official
TourEntry    tournamentId, userId, seed, result
ProPlayer    id, name, city, bio, achievements[], source, lastUpdated
```

**Zaroori:** match result ko **dono players confirm** karen, warna koi bhi jhoota score daal dega. (Prototype mein ye step simple rakha hai.)

---

## 7. Tech stack (asli Android + iOS app)

**Recommendation: Flutter + Firebase**

- **Flutter**: ek hi code se Android aur iOS. Pakistan mein Android bohat zyada hai, to pehle Android release, baad mein iOS.
- **Firebase Auth**: phone number OTP login (Pakistan mein sab ka number hai, email kam use hota hai).
- **Cloud Firestore**: users, matches, posts, clubs.
- **Firebase Storage**: photos.
- **Firebase Cloud Messaging**: challenge notifications.
- **Cloud Functions**: rating update, badges, feed fan-out.
- Free tier se shuru ho jata hai; users badhne par kharcha aata hai.

Alternative: **Supabase** (Postgres) agar baad mein zyada complex queries (leaderboards, rivalries) chahiye. Dono theek hain; Firebase shuru mein tez hai.

Admin ke liye ek chhota **web admin panel** (clubs verify karna, Pros ka data update karna, spam hatana).

---

## 8. Pakistan Pros ka data kahan se aaye?

- PBSA (Pakistan Billiards & Snooker Association) national championship aur rankings akhbaron (Dawn, Tribune, Business Recorder) mein aate hain; **koi public API nahi mili**.
- Isliye shuru mein **admin panel se haath se (curated) data** daalein, har entry ke saath *source* aur *last updated* dikhayein.
- App mein kabhi "official ranking" na likhein jab tak PBSA se permission/partnership na ho. Behtar: PBSA se baat karein, wo officially data/rank dene par raazi ho sakte hain aur app ko promote bhi kar sakte hain.
- Players ki photos/naam use karne se pehle unki ya federation ki ijazat lein (photo copyright ka masla).

*Research mein jo mila (Jan 2026):* 50th NBP National Snooker Championship Karachi mein hui; Mohammad Asif ne Rana Irfan ko 6–3 se haraa kar apna record paanchwa national title jeeta; Asjad Iqbal semi-final tak pahunche. Ye prototype mein "Pakistan Pros" screen par use hua hai.

---

## 9. Safety aur moderation

- Report / Block button har post aur user par.
- Minors: 13+ (ya 16+) age rule, privacy policy.
- Club ka naam/photos verify (owner "verified" badge).
- Jhoote scores: dono ki confirmation, aur dispute button.
- Phone numbers kisi ko dikhayein nahi.

---

## 10. Roadmap

**Phase 0 (1 hafta)** — Prototype dosto ko dikha kar feedback (ye jo ban chuka hai).

**Phase 1 — MVP (6–8 hafte)**: phone login, profile, dost add karna, challenge bhejna/accept, result enter + confirm, rating, feed (post + shabash), clubs ki list, Pakistan Pros (curated).

**Phase 2 (4–6 hafte)**: tournaments (register + simple bracket), push notifications, result card share (WhatsApp), badges, Break of the Week, club ladder.

**Phase 3**: club owners ka dashboard (table booking?, tournament chalana), Urdu language, video clips (break ka 15-sec clip), PBSA partnership.

**Pehle sirf ek shehr (Karachi ya Lahore) mein launch karein**, 5–10 clubs aur 100–200 players ke saath, phir phailayein. Social app tab chalti hai jab ek hi jagah ke log ek doosre ko jaante hon.

---

## 11. Paisa kaise kamayein (baad mein)

*Tafseel: `docs/LAUNCH.md`.*

- Clubs ke liye premium listing / tournament tools
- Sponsored tournaments (brands, cue/chalk companies)
- Pro badge / custom result cards
- Koi **betting nahi**

---

## 12. Khule sawal (aap se)

1. Pehle kaun sa shehr / kuch clubs jinhein aap jaante hon?
2. App ka naam kya ho? (Urdu/English)
3. Aap khud develop karenge ya developer hire karenge? Agar developer, to ye plan + prototype unhein de sakte hain.
4. Budget aur timeline ka andaza?
5. Kya aap PBSA ya kisi club owner se baat kar sakte hain?

---

## Sources (research)

- Dawn, "Veteran Asif clinches national snooker golden jubilee title", 22 Jan 2026: https://www.dawn.com/news/amp/1968295
- Dawn, Asian Championship squad announcement, 25 Jan 2026: https://www.dawn.com/news/1968896
- Dawn, Rana Irfan beats Asjad Iqbal in semi-final: https://www.dawn.com/news/1968118
- Daily Times, NBP 50th National Snooker Championship kicks off: https://dailytimes.com.pk/1434650/nbp-50th-national-snooker-championship-kicks-off/
- Wikipedia, Asjad Iqbal: https://en.wikipedia.org/wiki/Asjad_Iqbal
- WPBSA Play Snooker app: https://www.wpbsa.com/wpbsa-launches-the-play-snooker-app/
- CuePal (App Store): https://apps.apple.com/app/id6479582088
- Snooker Slam (App Store): https://apps.apple.com/app/id/6740845727
- Snooker Live (App Store): https://apps.apple.com/app/id1665484317
