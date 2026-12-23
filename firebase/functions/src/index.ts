import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { eloDelta } from "./elo";
import { notify } from "./notifications";

initializeApp();
const db = getFirestore();

/**
 * Callable functions only answer the real app (App Check). The local
 * emulators have no App Check, so it is off there.
 */
const callable = { enforceAppCheck: process.env.FUNCTIONS_EMULATOR !== "true" };

/**
 * Only this many confirmed results between the same two players in 24 hours
 * move their ratings. More still count as wins and losses, so two accounts
 * cannot farm rating by playing each other over and over.
 */
const RATED_RESULTS_PER_PAIR_PER_DAY = 3;

export {
  onChallengeCreated,
  onChallengeUpdated,
  onFriendshipCreated,
  onMatchCreated,
  onMatchUpdated,
} from "./notifications";

/**
 * Removes everything the player left in CueUp, as the privacy policy says:
 * profile, settings and notifications, posts (with their comments and
 * Shabash), comments and Shabash on other players' posts, club memberships,
 * challenges, matches, friendships, reports, club suggestions, disputes, the
 * notifications they caused for others, their username, their profile photo
 * and the sign-in itself. Players cannot delete their own user document (see
 * firestore.rules), so this runs here.
 */
export const deleteAccount = onCall(callable, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");

  const byField = async (collection: string, field: string) =>
    (await db.collection(collection).where(field, "==", uid).get()).docs;
  // Collection groups need the indexes in firestore.indexes.json.
  const anywhere = async (group: string, field: string) =>
    (await db.collectionGroup(group).where(field, "==", uid).get()).docs;

  const docs = [
    ...(await byField("posts", "authorId")),
    ...(await byField("matches", "playerA")),
    ...(await byField("matches", "playerB")),
    ...(await byField("challenges", "fromId")),
    ...(await byField("challenges", "toId")),
    ...(await byField("friendships", "userA")),
    ...(await byField("friendships", "userB")),
    ...(await byField("reports", "reporterId")),
    ...(await byField("clubSuggestions", "suggestedBy")),
    ...(await byField("disputes", "disputedBy")),
    ...(await byField("disputes", "match.enteredBy")),
    ...(await anywhere("comments", "byId")),
    ...(await anywhere("shabash", "by")),
    ...(await anywhere("members", "uid")),
    ...(await anywhere("notifications", "actorId")),
  ];
  for (const doc of docs) {
    await db.recursiveDelete(doc.ref);
  }
  // Give the username back, so someone else can use it.
  for (const handle of (await byField("handles", "uid"))) {
    await handle.ref.delete();
  }
  // The profile photo. A project without Storage yet has nothing to delete.
  try {
    await getStorage().bucket().deleteFiles({ prefix: `avatars/${uid}/` });
  } catch (e) {
    console.warn("no photos deleted", e);
  }
  await db.recursiveDelete(db.doc(`users/${uid}`));
  await getAuth().deleteUser(uid);
  return { ok: true };
});

/**
 * The second player confirms a result. This is the only place a match becomes
 * 'confirmed' and the only place a rating changes. The app never writes it.
 */
export const confirmMatch = onCall(callable, async (request) => {
  const uid = request.auth?.uid;
  const matchId = request.data?.matchId;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");
  if (typeof matchId !== "string") {
    throw new HttpsError("invalid-argument", "matchId is required.");
  }

  await db.runTransaction(async (tx) => {
    const matchRef = db.doc(`matches/${matchId}`);
    const match = await tx.get(matchRef);
    if (!match.exists) throw new HttpsError("not-found", "No such match.");
    const m = match.data()!;

    if (m.status !== "awaitingConfirm") {
      throw new HttpsError("failed-precondition", "Already settled.");
    }
    // The player who entered the score cannot confirm it.
    if (m.enteredBy === uid || ![m.playerA, m.playerB].includes(uid)) {
      throw new HttpsError("permission-denied", "Only the opponent confirms.");
    }

    const aRef = db.doc(`users/${m.playerA}`);
    const bRef = db.doc(`users/${m.playerB}`);
    const pair = (x: string, y: string) =>
      db.collection("matches").where("playerA", "==", x).where("playerB", "==", y);
    const [a, b, ab, ba] = await Promise.all([
      tx.get(aRef),
      tx.get(bRef),
      tx.get(pair(m.playerA, m.playerB)),
      tx.get(pair(m.playerB, m.playerA)),
    ]);
    const ratingA: number = a.data()!.rating;
    const ratingB: number = b.data()!.rating;
    const aWon = m.framesA > m.framesB;

    const dayAgo = Date.now() - 24 * 60 * 60 * 1000;
    const ratedToday = [...ab.docs, ...ba.docs].filter((d) => {
      const x = d.data();
      const at = x.confirmedAt?.toMillis?.() ?? 0;
      return x.status === "confirmed" && x.ratingCapped !== true && at > dayAgo;
    }).length;
    const capped = ratedToday >= RATED_RESULTS_PER_PAIR_PER_DAY;

    const deltaA = capped ? 0 : eloDelta(ratingA, ratingB, aWon);
    const deltaB = capped ? 0 : eloDelta(ratingB, ratingA, !aWon);

    // Totals live on the profile, so the app shows played, won and best
    // break without reading every match. The match's high break counts for
    // both players, as the app has always shown it.
    const highBreak: number = typeof m.highBreak === "number" ? m.highBreak : 0;
    const best = (u: FirebaseFirestore.DocumentData | undefined) =>
      Math.max(typeof u?.bestBreak === "number" ? u.bestBreak : 0, highBreak);

    tx.update(aRef, {
      rating: ratingA + deltaA,
      [aWon ? "wins" : "losses"]: FieldValue.increment(1),
      bestBreak: best(a.data()),
    });
    tx.update(bRef, {
      rating: ratingB + deltaB,
      [aWon ? "losses" : "wins"]: FieldValue.increment(1),
      bestBreak: best(b.data()),
    });
    tx.update(matchRef, {
      status: "confirmed",
      ratingDeltaA: deltaA,
      ratingDeltaB: deltaB,
      ratingCapped: capped,
      confirmedAt: FieldValue.serverTimestamp(),
    });
  });

  return { ok: true };
});

/** The reasons on the dispute sheet in the app. */
const DISPUTE_REASONS = [
  "Wrong frame count",
  "We didn’t play",
  "Wrong opponent",
  "Something else",
];

/**
 * The second player says the score is wrong. No rating changes.
 *
 * As in the prototype ("Both of you can re-enter the score"): the result is
 * taken back and the challenge goes back to Upcoming, so either player can
 * enter the score again. The disputed result is kept in `disputes/` for staff
 * (players cannot read it), and the player who entered it is told why.
 */
export const disputeMatch = onCall(callable, async (request) => {
  const uid = request.auth?.uid;
  const matchId = request.data?.matchId;
  const reason = request.data?.reason;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");
  if (typeof matchId !== "string") {
    throw new HttpsError("invalid-argument", "matchId is required.");
  }
  if (reason != null && !DISPUTE_REASONS.includes(reason)) {
    throw new HttpsError("invalid-argument", "Unknown reason.");
  }

  const matchRef = db.doc(`matches/${matchId}`);
  // A result uses its challenge's id (see firestore.rules).
  const challengeRef = db.doc(`challenges/${matchId}`);
  const m = await db.runTransaction(async (tx) => {
    const [snap, challenge] = await Promise.all([tx.get(matchRef), tx.get(challengeRef)]);
    const data = snap.data();
    if (!data || data.status !== "awaitingConfirm") {
      throw new HttpsError("failed-precondition", "Nothing to dispute.");
    }
    if (data.enteredBy === uid || ![data.playerA, data.playerB].includes(uid)) {
      throw new HttpsError("permission-denied", "Only the opponent disputes.");
    }
    tx.create(db.collection("disputes").doc(), {
      matchId,
      match: data,
      disputedBy: uid,
      reason: reason ?? null,
      at: FieldValue.serverTimestamp(),
    });
    tx.delete(matchRef);
    if (challenge.exists && challenge.data()?.status === "played") {
      tx.update(challengeRef, { status: "accepted" });
    }
    return data;
  });

  const why = typeof reason === "string" ? `: ${reason.charAt(0).toLowerCase()}${reason.slice(1)}` : "";
  await notify(
    m.enteredBy,
    uid,
    "result",
    ` disputed your result${why}. Enter the score again.`,
    "play",
  );
  return { ok: true };
});
