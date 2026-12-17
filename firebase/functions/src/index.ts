import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { eloDelta } from "./elo";

initializeApp();
const db = getFirestore();

export * from "./notifications";

/**
 * Removes the signed-in player's profile, posts, comments, matches,
 * challenges, friendships and the sign-in itself. Players cannot delete their
 * own user document (see firestore.rules), so this runs here.
 */
export const deleteAccount = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");

  const byField = async (collection: string, field: string) =>
    (await db.collection(collection).where(field, "==", uid).get()).docs;

  const docs = [
    ...(await byField("posts", "authorId")),
    ...(await byField("matches", "playerA")),
    ...(await byField("matches", "playerB")),
    ...(await byField("challenges", "fromId")),
    ...(await byField("challenges", "toId")),
    ...(await byField("friendships", "userA")),
    ...(await byField("friendships", "userB")),
  ];
  for (const doc of docs) {
    await db.recursiveDelete(doc.ref);
  }
  // Give the username back, so someone else can use it.
  for (const handle of (await byField("handles", "uid"))) {
    await handle.ref.delete();
  }
  await db.recursiveDelete(db.doc(`users/${uid}`));
  await getAuth().deleteUser(uid);
  return { ok: true };
});

/**
 * The second player confirms a result. This is the only place a match becomes
 * 'confirmed' and the only place a rating changes. The app never writes it.
 */
export const confirmMatch = onCall(async (request) => {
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
    const [a, b] = await Promise.all([tx.get(aRef), tx.get(bRef)]);
    const ratingA: number = a.data()!.rating;
    const ratingB: number = b.data()!.rating;
    const aWon = m.framesA > m.framesB;

    const deltaA = eloDelta(ratingA, ratingB, aWon);
    const deltaB = eloDelta(ratingB, ratingA, !aWon);

    tx.update(aRef, {
      rating: ratingA + deltaA,
      [aWon ? "wins" : "losses"]: FieldValue.increment(1),
    });
    tx.update(bRef, {
      rating: ratingB + deltaB,
      [aWon ? "losses" : "wins"]: FieldValue.increment(1),
    });
    tx.update(matchRef, {
      status: "confirmed",
      ratingDeltaA: deltaA,
      ratingDeltaB: deltaB,
      confirmedAt: FieldValue.serverTimestamp(),
    });
  });

  return { ok: true };
});

/** The second player says the score is wrong. No rating changes. */
export const disputeMatch = onCall(async (request) => {
  const uid = request.auth?.uid;
  const matchId = request.data?.matchId;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in first.");
  if (typeof matchId !== "string") {
    throw new HttpsError("invalid-argument", "matchId is required.");
  }

  const ref = db.doc(`matches/${matchId}`);
  const snap = await ref.get();
  const m = snap.data();
  if (!m || m.status !== "awaitingConfirm") {
    throw new HttpsError("failed-precondition", "Nothing to dispute.");
  }
  if (m.enteredBy === uid || ![m.playerA, m.playerB].includes(uid)) {
    throw new HttpsError("permission-denied", "Only the opponent disputes.");
  }
  await ref.update({ status: "disputed" });
  return { ok: true };
});
