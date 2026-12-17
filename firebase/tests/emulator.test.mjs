// Run with:  npm run emulators   (from firebase/tests, needs Java)
//
// Checks the product rules against the real Firestore, Auth and Functions
// emulators: a client cannot move a rating or confirm its own result, a result
// counts only after the opponent confirms, and phone numbers stay private.

import assert from "node:assert/strict";
import { after, before, test } from "node:test";
import { readFileSync } from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";

const PROJECT = "demo-cueup";
const rules = readFileSync(new URL("../firestore.rules", import.meta.url), "utf8");

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT,
    firestore: { rules, host: "127.0.0.1", port: 8080 },
  });
});

after(async () => {
  await env.cleanup();
});

const profile = (overrides = {}) => ({
  name: "Ali",
  nameLower: "ali",
  handle: "ali",
  city: "Lahore",
  rating: 1200,
  wins: 0,
  losses: 0,
  ...overrides,
});

test("a new profile must start at 1200", async () => {
  const db = env.authenticatedContext("ali").firestore();
  await assertFails(db.doc("users/ali").set(profile({ rating: 1800 })));
  await assertSucceeds(db.doc("users/ali").set(profile()));
});

test("a player cannot change their own rating", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("users/bob").set(profile({ name: "Bob" }));
  });
  const db = env.authenticatedContext("bob").firestore();
  await assertFails(db.doc("users/bob").update({ rating: 2000 }));
  await assertSucceeds(db.doc("users/bob").update({ city: "Karachi" }));
});

test("nobody can read another player's private data", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx
      .firestore()
      .doc("users/cara/private/contact")
      .set({ phone: "+923001234567" });
  });
  await assertFails(
    env.authenticatedContext("dan").firestore().doc("users/cara/private/contact").get(),
  );
  await assertSucceeds(
    env.authenticatedContext("cara").firestore().doc("users/cara/private/contact").get(),
  );
});

test("signed-out visitors can read nothing", async () => {
  await assertFails(env.unauthenticatedContext().firestore().doc("users/ali").get());
});

test("a match can be entered but never confirmed by a client", async () => {
  const ali = env.authenticatedContext("ali").firestore();
  const match = {
    playerA: "ali",
    playerB: "bob",
    framesA: 3,
    framesB: 1,
    enteredBy: "ali",
    status: "awaitingConfirm",
  };
  await assertSucceeds(ali.doc("matches/m1").set(match));
  // Not even the opponent can flip it from the app. A function does that.
  await assertFails(ali.doc("matches/m1").update({ status: "confirmed" }));
  await assertFails(
    env.authenticatedContext("bob").firestore().doc("matches/m1").update({ status: "confirmed" }),
  );
  // Cannot enter an already-confirmed result either.
  await assertFails(ali.doc("matches/m2").set({ ...match, status: "confirmed" }));
});

test("only the two players can read a match", async () => {
  await assertSucceeds(env.authenticatedContext("bob").firestore().doc("matches/m1").get());
  await assertFails(env.authenticatedContext("eve").firestore().doc("matches/m1").get());
});

test("a report can name betting but cannot be read back", async () => {
  const db = env.authenticatedContext("ali").firestore();
  await assertSucceeds(
    db.collection("reports").add({ reporterId: "ali", targetId: "x", reason: "betting" }),
  );
  await assertFails(
    db.collection("reports").add({ reporterId: "ali", targetId: "x", reason: "gift" }),
  );
});

test("posts are visible to the author, friends and CueUp only", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc("friendships/fay_gus").set({ userA: "fay", userB: "gus", status: "accepted" });
    await db.doc("friendships/fay_hal").set({ userA: "hal", userB: "fay", status: "pending" });
    await db.doc("posts/p1").set({ authorId: "fay", text: "hi", createdAt: new Date() });
    await db.doc("posts/p1/comments/c1").set({ byId: "fay", text: "yo" });
    await db.doc("posts/p2").set({ authorId: "cue", text: "news", createdAt: new Date() });
  });
  const read = (uid, path) => env.authenticatedContext(uid).firestore().doc(path).get();

  await assertSucceeds(read("fay", "posts/p1")); // author
  await assertSucceeds(read("gus", "posts/p1")); // accepted friend (id order is fay_gus)
  await assertFails(read("hal", "posts/p1")); // request not accepted yet
  await assertFails(read("ivy", "posts/p1")); // stranger
  await assertSucceeds(read("ivy", "posts/p2")); // CueUp announcements

  // Comments follow the post.
  await assertSucceeds(read("gus", "posts/p1/comments/c1"));
  await assertFails(read("ivy", "posts/p1/comments/c1"));

  // The feed query asks for specific authors, the way the app does.
  const gus = env.authenticatedContext("gus").firestore();
  await assertSucceeds(gus.collection("posts").where("authorId", "in", ["gus", "cue", "fay"]).get());
  // Asking for everyone's posts is refused.
  await assertFails(gus.collection("posts").get());
  await assertFails(gus.collection("posts").where("authorId", "in", ["gus", "ivy"]).get());

  // A stranger cannot comment or give Shabash.
  const ivy = env.authenticatedContext("ivy").firestore();
  await assertFails(ivy.collection("posts/p1/comments").add({ byId: "ivy", text: "hey" }));
  await assertFails(ivy.doc("posts/p1/shabash/ivy").set({ at: new Date() }));
  await assertSucceeds(gus.collection("posts/p1/comments").add({ byId: "gus", text: "hey" }));
});

test("a blocked player cannot reach the player who blocked them", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    // Kim blocked Leo. Mia is a normal friend of Kim.
    await db.doc("users/kim/blocked/leo").set({ at: new Date() });
    await db.doc("friendships/kim_leo").set({ userA: "kim", userB: "leo", status: "accepted" });
    await db.doc("friendships/kim_mia").set({ userA: "kim", userB: "mia", status: "accepted" });
    await db.doc("posts/kp").set({ authorId: "kim", text: "hi", createdAt: new Date() });
    await db.doc("posts/lp").set({ authorId: "leo", text: "yo", createdAt: new Date() });
  });
  const leo = env.authenticatedContext("leo").firestore();
  const mia = env.authenticatedContext("mia").firestore();
  const kim = env.authenticatedContext("kim").firestore();

  // Leo cannot ask Kim for friendship, challenge her or enter a result with her.
  await assertFails(
    leo.doc("friendships/kim_leo2").set({ userA: "leo", userB: "kim", status: "pending" }),
  );
  await assertFails(
    leo.collection("challenges").add({ fromId: "leo", toId: "kim", status: "pending" }),
  );
  await assertFails(
    leo.doc("matches/blocked1").set({
      playerA: "leo",
      playerB: "kim",
      enteredBy: "leo",
      status: "awaitingConfirm",
    }),
  );
  // Even if an old friendship document is still there, Leo cannot see Kim's posts.
  await assertFails(leo.doc("posts/kp").get());
  // Kim does not see the blocked player's posts either.
  await assertFails(kim.doc("posts/lp").get());

  // Everyone else is unaffected.
  await assertSucceeds(mia.doc("posts/kp").get());
  await assertSucceeds(
    mia.collection("challenges").add({ fromId: "mia", toId: "kim", status: "pending" }),
  );
  // The blocker can still contact the player they blocked, and the list stays private.
  await assertSucceeds(
    kim.collection("challenges").add({ fromId: "kim", toId: "leo", status: "pending" }),
  );
  await assertFails(leo.doc("users/kim/blocked/leo").get());
});

test("a My clubs post is seen by club members and friends, nobody else", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    // Nat and Oli are in club c1. Quin is Nat's friend only. Pat is a stranger.
    await db.doc("clubs/c1/members/nat").set({ at: new Date() });
    await db.doc("clubs/c1/members/oli").set({ at: new Date() });
    await db.doc("friendships/nat_quin").set({ userA: "nat", userB: "quin", status: "accepted" });
    const post = { authorId: "nat", text: "club night", createdAt: new Date() };
    await db.doc("posts/cp1").set({ ...post, audience: "clubs", clubId: "c1", groupId: "g1" });
    await db.doc("posts/fp1").set({ ...post, audience: "friends", clubId: "c1" });
  });
  const as = (uid) => env.authenticatedContext(uid).firestore();

  await assertSucceeds(as("nat").doc("posts/cp1").get()); // author
  await assertSucceeds(as("quin").doc("posts/cp1").get()); // friend
  await assertSucceeds(as("oli").doc("posts/cp1").get()); // club member, not a friend
  await assertFails(as("pat").doc("posts/cp1").get()); // stranger
  // A friends-only post is not opened to the club just because it names one.
  await assertFails(as("oli").doc("posts/fp1").get());

  // The two feed queries the app runs.
  await assertSucceeds(
    as("oli")
      .collection("posts")
      .where("audience", "==", "clubs")
      .where("clubId", "in", ["c1"])
      .get(),
  );
  await assertFails(
    as("pat")
      .collection("posts")
      .where("audience", "==", "clubs")
      .where("clubId", "in", ["c1"])
      .get(),
  );
  // Without naming the audience the query could return friends-only posts.
  await assertFails(as("oli").collection("posts").where("clubId", "in", ["c1"]).get());
  await assertSucceeds(
    as("quin").collection("posts").where("authorId", "in", ["quin", "cue", "nat"]).get(),
  );

  // Members can comment and give Shabash. Strangers cannot.
  await assertSucceeds(as("oli").collection("posts/cp1/comments").add({ byId: "oli", text: "nice" }));
  await assertFails(as("pat").collection("posts/cp1/comments").add({ byId: "pat", text: "hi" }));
  await assertSucceeds(as("oli").doc("posts/cp1/shabash/oli").set({ at: new Date() }));
  await assertFails(as("pat").doc("posts/cp1/shabash/pat").set({ at: new Date() }));

  // Posting: a club post must name a club the author is in, and cannot be moved later.
  const nat = as("nat");
  const mine = { authorId: "nat", text: "x", audience: "clubs" };
  await assertSucceeds(nat.collection("posts").add({ ...mine, clubId: "c1" }));
  await assertFails(nat.collection("posts").add({ ...mine, clubId: "c2" })); // not a member
  await assertFails(nat.collection("posts").add(mine)); // no club named
  await assertFails(nat.collection("posts").add({ ...mine, audience: "everyone" }));
  await assertFails(nat.doc("posts/cp1").update({ audience: "friends" }));
  await assertFails(nat.doc("posts/cp1").update({ clubId: "c2" }));
  await assertSucceeds(nat.doc("posts/cp1").update({ text: "club night, edited" }));
});

// --- Cloud Functions (needs the functions emulator on :5001) ---------------

const AUTH = "http://127.0.0.1:9099";
const FUNCTIONS = `http://127.0.0.1:5001/${PROJECT}/us-central1`;

async function signUp(name) {
  const res = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ email: `${name}@example.test`, password: "password123" }),
  });
  const body = await res.json();
  return { uid: body.localId, token: body.idToken };
}

async function call(token, name, data) {
  const res = await fetch(`${FUNCTIONS}/${name}`, {
    method: "POST",
    headers: { "content-type": "application/json", authorization: `Bearer ${token}` },
    body: JSON.stringify({ data }),
  });
  return { status: res.status, body: await res.json() };
}

test("confirmMatch: only the opponent confirms, and the rating moves once", async () => {
  const ali = await signUp("flow-ali");
  const bob = await signUp("flow-bob");
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc(`users/${ali.uid}`).set(profile({ name: "Ali" }));
    await db.doc(`users/${bob.uid}`).set(profile({ name: "Bob" }));
    await db.doc("matches/flow").set({
      playerA: ali.uid,
      playerB: bob.uid,
      framesA: 3,
      framesB: 1,
      enteredBy: ali.uid,
      status: "awaitingConfirm",
    });
  });

  // The player who entered the score cannot confirm it.
  const self = await call(ali.token, "confirmMatch", { matchId: "flow" });
  assert.equal(self.status, 403);

  // The opponent can.
  const ok = await call(bob.token, "confirmMatch", { matchId: "flow" });
  assert.equal(ok.status, 200);

  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const a = (await db.doc(`users/${ali.uid}`).get()).data();
    const b = (await db.doc(`users/${bob.uid}`).get()).data();
    const m = (await db.doc("matches/flow").get()).data();
    assert.equal(a.rating, 1212); // equal ratings: +K/2
    assert.equal(b.rating, 1188);
    assert.equal(a.wins, 1);
    assert.equal(b.losses, 1);
    assert.equal(m.status, "confirmed");
  });

  // Confirming again changes nothing.
  const again = await call(bob.token, "confirmMatch", { matchId: "flow" });
  assert.equal(again.status, 400);
});

test("disputeMatch leaves both ratings alone", async () => {
  const cat = await signUp("dis-cat");
  const dave = await signUp("dis-dave");
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc(`users/${cat.uid}`).set(profile({ name: "Cat" }));
    await db.doc(`users/${dave.uid}`).set(profile({ name: "Dave" }));
    await db.doc("matches/dis").set({
      playerA: cat.uid,
      playerB: dave.uid,
      framesA: 3,
      framesB: 0,
      enteredBy: cat.uid,
      status: "awaitingConfirm",
    });
  });
  const res = await call(dave.token, "disputeMatch", { matchId: "dis" });
  assert.equal(res.status, 200);
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    assert.equal((await db.doc("matches/dis").get()).data().status, "disputed");
    assert.equal((await db.doc(`users/${cat.uid}`).get()).data().rating, 1200);
    assert.equal((await db.doc(`users/${dave.uid}`).get()).data().rating, 1200);
  });
});
