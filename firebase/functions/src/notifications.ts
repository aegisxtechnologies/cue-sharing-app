import { FieldValue, getFirestore } from "firebase-admin/firestore";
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
  await db.collection(`users/${toUid}/notifications`).add({
    kind,
    actorName: (actor.data()?.name as string | undefined) ?? "Someone",
    text,
    target,
    ...(targetId ? { targetId } : {}),
    read: false,
    createdAt: FieldValue.serverTimestamp(),
  });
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
