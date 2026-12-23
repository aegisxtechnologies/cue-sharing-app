import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { onDocumentCreated, onDocumentUpdated } from "firebase-functions/v2/firestore";

/**
 * Players cannot write notifications (see firestore.rules). These triggers
 * write them. The text starts with a space because the app shows the actor's
 * name in bold right before it.
 */

type Kind = "challenge" | "result" | "friendRequest" | "shabash" | "club";
type Target =
  | "challengeIncoming"
  | "confirmResult"
  | "friendRequests"
  | "feed"
  | "clubDetail"
  | "play";

/** The switch in Settings > Notifications that each kind follows. */
const PREF_FOR: Record<Kind, string | null> = {
  challenge: "challenges",
  result: "results",
  friendRequest: "friends",
  shabash: "shabash",
  club: null, // always
};

export async function notify(
  toUid: string,
  fromUid: string,
  kind: Kind,
  text: string,
  target: Target,
  targetId?: string,
): Promise<void> {
  const db = getFirestore();
  const actor = await db.doc(`users/${fromUid}`).get();
  const actorName = (actor.data()?.name as string | undefined) ?? "Someone";
  await db.collection(`users/${toUid}/notifications`).add({
    kind,
    actorName,
    // Lets deleteAccount remove the notifications this player caused.
    actorId: fromUid,
    text,
    target,
    ...(targetId ? { targetId } : {}),
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  });
  await push(toUid, kind, `${actorName}${text}`, target, targetId);
}

/**
 * Sends the notification to the player's phones as a push, unless they turned
 * that kind off. Phones that no longer exist are dropped from their list. Off
 * on the local emulators: Cloud Messaging has no emulator.
 */
async function push(
  toUid: string,
  kind: Kind,
  body: string,
  target: Target,
  targetId?: string,
): Promise<void> {
  if (process.env.FUNCTIONS_EMULATOR === "true") return;
  const settingsRef = getFirestore().doc(`users/${toUid}/private/settings`);
  const settings = (await settingsRef.get()).data() ?? {};
  const pref = PREF_FOR[kind];
  if (pref && settings.notifications?.[pref] === false) return;
  const tokens: string[] = Array.isArray(settings.fcmTokens) ? settings.fcmTokens : [];
  if (tokens.length === 0) return;

  try {
    const res = await getMessaging().sendEachForMulticast({
      tokens,
      notification: { title: "CueUp", body },
      data: { target, ...(targetId ? { targetId } : {}) },
      android: { priority: "high", notification: { icon: "ic_notification" } },
    });
    const gone = res.responses
      .map((r, i) => (r.success ? null : { code: r.error?.code, token: tokens[i] }))
      .filter((x) => x !== null && (
        x.code === "messaging/registration-token-not-registered" ||
        x.code === "messaging/invalid-registration-token"))
      .map((x) => x!.token);
    if (gone.length > 0) {
      await settingsRef.update({ fcmTokens: FieldValue.arrayRemove(...gone) });
    }
  } catch (e) {
    // A push that fails must not lose the in-app notification.
    console.warn("push failed", e);
  }
}

export const onChallengeCreated = onDocumentCreated("challenges/{id}", async (event) => {
  const c = event.data?.data();
  if (!c) return;
  await notify(
    c.toId,
    c.fromId,
    "challenge",
    ` challenged you to ${c.format}.`,
    "challengeIncoming",
    event.params.id,
  );
});

/**
 * A challenge was declined or cancelled: tell the other player. A decline
 * carries the reason the player picked, if any. A cancel names who cancelled
 * (the app writes `cancelledBy`); one without it is not announced.
 */
export const onChallengeUpdated = onDocumentUpdated("challenges/{id}", async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!before || !after || before.status === after.status) return;

  if (after.status === "declined") {
    const reason = typeof after.declineReason === "string" ? ` ${after.declineReason}.` : "";
    await notify(after.fromId, after.toId, "challenge", ` declined your challenge.${reason}`, "play");
  } else if (after.status === "cancelled" && typeof after.cancelledBy === "string") {
    const by = after.cancelledBy as string;
    const other = by === after.fromId ? after.toId : after.fromId;
    await notify(other, by, "challenge", " cancelled your match.", "play");
  }
});

export const onFriendshipCreated = onDocumentCreated("friendships/{id}", async (event) => {
  const f = event.data?.data();
  if (!f || f.status !== "pending") return;
  await notify(f.userB, f.userA, "friendRequest", " sent you a friend request.", "friendRequests");
});

export const onMatchCreated = onDocumentCreated("matches/{id}", async (event) => {
  const m = event.data?.data();
  if (!m) return;
  const to = m.enteredBy === m.playerA ? m.playerB : m.playerA;
  await notify(to, m.enteredBy, "result", " entered a result. Confirm it.", "confirmResult", event.params.id);
});

export const onMatchUpdated = onDocumentUpdated("matches/{id}", async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!before || !after || before.status === after.status) return;
  if (after.status !== "confirmed" && after.status !== "disputed") return;
  // Tell the player who entered the score what happened to it.
  const entered = after.enteredBy as string;
  const other = entered === after.playerA ? after.playerB : after.playerA;
  const text =
    after.status === "confirmed" ? " confirmed your result." : " disputed your result.";
  await notify(entered, other, "result", text, "feed", event.params.id);
});
