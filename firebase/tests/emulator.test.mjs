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
import firebase from "firebase/compat/app";
import "firebase/compat/firestore";
import "firebase/compat/storage";

// The server's clock, the way the app stamps every document.
const now = () => firebase.firestore.FieldValue.serverTimestamp();

const PROJECT = "demo-cueup";
const rules = readFileSync(new URL("../firestore.rules", import.meta.url), "utf8");
const storageRules = readFileSync(new URL("../storage.rules", import.meta.url), "utf8");

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT,
    firestore: { rules, host: "127.0.0.1", port: 8080 },
    storage: { rules: storageRules, host: "127.0.0.1", port: 9199 },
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

// A profile and its username claim in one batch, the way the app saves it.
function createProfile(db, uid, overrides = {}) {
  const p = profile({ rating: 600, ...overrides });
  const batch = db.batch();
  batch.set(db.doc(`users/${uid}`), p);
  if (typeof p.handle === "string" && p.handle.length > 0 && !p.handle.includes("/")) {
    batch.set(db.doc(`handles/${p.handle}`), { uid });
  }
  return batch.commit();
}

const sameUtcDay = (a, b) =>
  a.getUTCFullYear() === b.getUTCFullYear() &&
  a.getUTCMonth() === b.getUTCMonth() &&
  a.getUTCDate() === b.getUTCDate();

// The count the app would put on the next stamp: one more than today's, or 1.
async function nextCount(uid, kind) {
  let count = 1;
  await env.withSecurityRulesDisabled(async (ctx) => {
    const s = (await ctx.firestore().doc(`users/${uid}/limits/${kind}`).get()).data();
    if (s && sameUtcDay(s.at.toDate(), new Date())) count = (s.count ?? 0) + 1;
  });
  return count;
}

// A write sent together with the cooldown stamp the rules ask for, the way
// the app sends it. `ref` is the id of the document the stamp is for (the
// last part of the first path).
async function paced(db, uid, kind, writes, ref = writes[0][0].split("/").pop()) {
  const count = await nextCount(uid, kind);
  const batch = db.batch();
  batch.set(db.doc(`users/${uid}/limits/${kind}`), { at: now(), ref, count });
  for (const [path, data] of writes) batch.set(db.doc(path), data);
  return batch.commit();
}

// Pretends the player's last action of this kind was `seconds` ago (a minute
// by default), so the cooldown is over and a test can check something else.
async function cooledDown(uid, kind, { seconds = 60, count } = {}) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx
      .firestore()
      .doc(`users/${uid}/limits/${kind}`)
      .set({ at: new Date(Date.now() - seconds * 1000), ref: "old", ...(count ? { count } : {}) });
  });
}

// cooledDown, then paced.
async function send(db, uid, kind, writes, ref) {
  await cooledDown(uid, kind);
  return paced(db, uid, kind, writes, ref);
}

test("a new profile must select an allowed rating and have an empty record", async () => {
  const db = env.authenticatedContext("ali").firestore();
  await assertFails(createProfile(db, "ali", { rating: 2500 }));
  await assertFails(createProfile(db, "ali", { rating: 1800 }));
  await assertFails(createProfile(db, "ali", { wins: 500 }));
  await assertFails(createProfile(db, "ali", { isAdmin: true }));
  await assertFails(createProfile(db, "ali", { name: "x".repeat(51), nameLower: "x".repeat(51) }));
  await assertFails(
    createProfile(db, "ali", { photoUrl: "https://tracker.example/pixel.png" }),
  );
  await assertSucceeds(createProfile(db, "ali", { createdAt: now() }));
  await assertFails(db.doc("users/ali").update({ rating: 900 }));

  for (const rating of [200, 900, 1200, 1600, 2000, 2400]) {
    const uid = `player_${rating}`;
    await assertSucceeds(
      createProfile(env.authenticatedContext(uid).firestore(), uid, {
        handle: uid,
        rating,
      }),
    );
  }
});

test("two players cannot share a username", async () => {
  const kay = env.authenticatedContext("kay").firestore();
  const lou = env.authenticatedContext("lou").firestore();
  const profileOf = (name, handle) => ({ name, nameLower: name.toLowerCase(), handle });

  await assertSucceeds(createProfile(kay, "kay", profileOf("Kay", "kay_pool")));
  // The same username, even in other letters, is taken.
  await assertFails(createProfile(lou, "lou", profileOf("Lou", "kay_pool")));
  await assertFails(createProfile(lou, "lou", profileOf("Lou", "Kay_Pool")));
  // A profile with no claim, or a claim for someone else's profile, is refused.
  await assertFails(lou.doc("users/lou").set(profile({ ...profileOf("Lou", "lou_pool") })));
  const stealer = lou.batch();
  stealer.set(lou.doc("users/lou"), profile(profileOf("Lou", "lou_pool")));
  stealer.set(lou.doc("handles/lou_pool"), { uid: "kay" });
  await assertFails(stealer.commit());
  // Nobody can take the username over or delete it from the owner.
  await assertFails(lou.doc("handles/kay_pool").set({ uid: "lou" }));
  await assertFails(lou.doc("handles/kay_pool").delete());
  // Names that look official, and odd shapes, are not allowed.
  for (const handle of ["cueup", "admin", "ab", "a".repeat(21), "has space", "dots.not.ok"]) {
    await assertFails(createProfile(lou, "lou", profileOf("Lou", handle)));
  }
  // Anyone can check one username, but cannot list them all.
  await assertSucceeds(lou.doc("handles/kay_pool").get());
  await assertFails(lou.collection("handles").get());
  await assertSucceeds(createProfile(lou, "lou", profileOf("Lou", "lou_pool")));
});

test("changing a username claims the new one and releases the old one", async () => {
  const max = env.authenticatedContext("max").firestore();
  const nia = env.authenticatedContext("nia").firestore();
  const profileOf = (name, handle) => ({ name, nameLower: name.toLowerCase(), handle });
  await createProfile(max, "max", profileOf("Max", "max_one"));
  await createProfile(nia, "nia", profileOf("Nia", "nia_one"));

  // Changing it without claiming the new one is refused.
  await assertFails(max.doc("users/max").update({ handle: "max_two" }));
  // So is claiming one that Nia holds.
  const grab = max.batch();
  grab.update(max.doc("users/max"), { handle: "nia_one" });
  grab.set(max.doc("handles/nia_one"), { uid: "max" });
  await assertFails(grab.commit());
  // Claiming a new one without letting go of the old one would hoard names.
  const hoard = max.batch();
  hoard.update(max.doc("users/max"), { handle: "max_two" });
  hoard.set(max.doc("handles/max_two"), { uid: "max" });
  await assertFails(hoard.commit());
  // The proper change: claim the new one, release the old one.
  const change = max.batch();
  change.update(max.doc("users/max"), { handle: "max_two" });
  change.set(max.doc("handles/max_two"), { uid: "max" });
  change.delete(max.doc("handles/max_one"));
  await assertSucceeds(change.commit());
  // The old one is free for anyone now.
  await assertSucceeds(
    createProfile(env.authenticatedContext("oz").firestore(), "oz", profileOf("Oz", "max_one")),
  );
});

test("a profile from before usernames were claimed can still be edited", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    // A one-letter username, never claimed.
    await ctx.firestore().doc("users/old").set(profile({ name: "Old", nameLower: "old", handle: "o" }));
  });
  const old = env.authenticatedContext("old").firestore();
  await assertSucceeds(old.doc("users/old").update({ city: "Quetta" }));
  // It can claim the username it already has. Someone else cannot take it first.
  await assertSucceeds(old.doc("users/old").update({ handle: "o" }));
});

test("a player cannot change their own rating", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("users/bob").set(profile({ name: "Bob", nameLower: "bob", handle: "bob" }));
  });
  const db = env.authenticatedContext("bob").firestore();
  // The lower-case copy used for search must match the name.
  await assertFails(db.doc("users/bob").update({ name: "Bobby" }));
  await assertSucceeds(db.doc("users/bob").update({ name: "Bobby", nameLower: "bobby" }));
  await assertFails(db.doc("users/bob").update({ rating: 2000 }));
  await assertFails(db.doc("users/bob").update({ wins: 99 }));
  await assertFails(db.doc("users/bob").update({ bestBreak: 147 }));
  await assertFails(db.doc("users/bob").update({ verified: true }));
  await assertSucceeds(db.doc("users/bob").update({ city: "Karachi" }));
});

test("nobody can make themselves someone's friend", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("users/vic").set(profile({ name: "Vic", nameLower: "vic", handle: "vic" }));
  });
  const eve = env.authenticatedContext("eve").firestore();
  const request = (path, data, ref) => send(eve, "eve", "friendRequest", [[path, data]], ref);
  // Eve names herself on both sides of the eve_vic document, to accept it herself.
  await assertFails(request("friendships/eve_vic", { userA: "eve", userB: "eve", status: "pending" }));
  // A request under someone else's pair id.
  await assertFails(request("friendships/abc_vic", { userA: "eve", userB: "vic", status: "pending" }));
  // Straight to accepted.
  await assertFails(request("friendships/eve_vic", { userA: "eve", userB: "vic", status: "accepted" }));
  // A normal request works, but only Vic can accept it.
  await assertSucceeds(
    request("friendships/eve_vic", { userA: "eve", userB: "vic", status: "pending", createdAt: now() }),
  );
  await assertFails(eve.doc("friendships/eve_vic").update({ status: "accepted" }));
  const vic = env.authenticatedContext("vic").firestore();
  await assertFails(vic.doc("friendships/eve_vic").update({ status: "accepted", userA: "zed" }));
  await assertSucceeds(vic.doc("friendships/eve_vic").update({ status: "accepted" }));
});

test("strangers cannot challenge a player who takes challenges from friends only", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc("users/sam/private/settings").set({ challengeAudience: "friends" });
    await db.doc("users/tia/private/settings").set({ challengeAudience: "anyone" });
  });
  const rob = env.authenticatedContext("rob").firestore();
  const challenge = (to) => ({
    fromId: "rob",
    toId: to,
    format: "15 reds",
    frames: 3,
    clubId: "1",
    when: "Tonight",
    message: "",
    status: "pending",
    createdAt: now(),
  });
  let n = 0;
  const ask = (data) => send(rob, "rob", "challenge", [[`challenges/rob${n++}`, data]]);
  await assertFails(ask(challenge("sam")));
  await assertFails(ask(challenge("nobody-set-anything")));
  await assertSucceeds(ask(challenge("tia")));
  // The format ends up in a notification, so it must be one the app offers.
  await assertFails(ask({ ...challenge("tia"), format: "15 reds. Send money to 0300" }));
  await assertFails(ask(challenge("rob")));
});

test("spam is slowed down: one document per stamp, and a cooldown between stamps", async () => {
  const spam = env.authenticatedContext("spam").firestore();
  const challenge = (to) => ({
    fromId: "spam", toId: to, format: "15 reds", frames: 3, clubId: "1",
    when: "Tonight", message: "", status: "pending", createdAt: now(),
  });
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("users/target1/private/settings").set({ challengeAudience: "anyone" });
    await ctx.firestore().doc("users/target2/private/settings").set({ challengeAudience: "anyone" });
  });
  await cooledDown("spam", "challenge");

  // No stamp at all: refused.
  await assertFails(spam.doc("challenges/c1").set(challenge("target1")));
  // A stamp made for another document does not cover this one.
  await assertFails(paced(spam, "spam", "challenge", [["challenges/c1", challenge("target1")]], "c2"));
  // One stamp, two challenges in one batch (a burst): refused.
  const burst = spam.batch();
  burst.set(spam.doc("users/spam/limits/challenge"), { at: now(), ref: "c1", count: 1 });
  burst.set(spam.doc("challenges/c1"), challenge("target1"));
  burst.set(spam.doc("challenges/c2"), challenge("target2"));
  await assertFails(burst.commit());
  // A stamp with a made-up time (to look old, or far in the future): refused.
  const backdated = spam.batch();
  backdated.set(spam.doc("users/spam/limits/challenge"), { at: new Date(2000, 0, 1), ref: "c1", count: 1 });
  backdated.set(spam.doc("challenges/c1"), challenge("target1"));
  await assertFails(backdated.commit());

  // One challenge with its stamp: fine.
  await assertSucceeds(paced(spam, "spam", "challenge", [["challenges/c1", challenge("target1")]]));
  // Straight away again: the stamp cannot be replaced yet, so nothing goes out.
  await assertFails(paced(spam, "spam", "challenge", [["challenges/c2", challenge("target2")]]));
  // The stamp cannot be deleted to start over.
  await assertFails(spam.doc("users/spam/limits/challenge").delete());
  // After the cooldown it works again.
  await cooledDown("spam", "challenge");
  await assertSucceeds(paced(spam, "spam", "challenge", [["challenges/c2", challenge("target2")]]));

  // Each kind has its own cooldown, and a stamp for something else is no use.
  await assertFails(
    paced(spam, "spam", "friendRequest", [["challenges/c3", challenge("target2")]], "c3"),
  );
  await assertFails(spam.doc("users/spam/limits/madeup").set({ at: now(), ref: "x" }));
  // Nobody can write or read another player's stamps.
  await assertFails(
    env.authenticatedContext("other").firestore().doc("users/spam/limits/challenge").get(),
  );
  await assertFails(
    env.authenticatedContext("other").firestore().doc("users/spam/limits/post").set({ at: now(), ref: "p" }),
  );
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

const challengeFor = (status) => ({
  fromId: "bob",
  toId: "ali",
  format: "15 reds",
  frames: 3,
  clubId: "1",
  when: "Tonight",
  message: "",
  status,
});

test("a match can be entered but never confirmed by a client", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc("challenges/m1").set(challengeFor("accepted"));
    await db.doc("challenges/m2").set(challengeFor("accepted"));
    await db.doc("challenges/m3").set(challengeFor("pending"));
  });
  const ali = env.authenticatedContext("ali").firestore();
  const match = () => ({
    playerA: "ali",
    playerB: "bob",
    framesA: 3,
    framesB: 1,
    highBreak: 40,
    format: "15 reds",
    frames: 3,
    clubId: "1",
    enteredBy: "ali",
    status: "awaitingConfirm",
    playedAt: now(),
  });
  // Not for a challenge that was never accepted, or that does not exist.
  await assertFails(ali.doc("matches/m3").set(match()));
  await assertFails(ali.doc("matches/nochallenge").set(match()));
  // Not against someone else, not a draw, not with a preset rating change.
  await assertFails(ali.doc("matches/m1").set({ ...match(), playerB: "zed" }));
  await assertFails(ali.doc("matches/m1").set({ ...match(), framesB: 3 }));
  await assertFails(ali.doc("matches/m1").set({ ...match(), ratingDeltaA: 400 }));
  await assertSucceeds(ali.doc("matches/m1").set(match()));
  // Not even the opponent can flip it from the app. A function does that.
  await assertFails(ali.doc("matches/m1").update({ status: "confirmed" }));
  await assertFails(
    env.authenticatedContext("bob").firestore().doc("matches/m1").update({ status: "confirmed" }),
  );
  // Cannot enter an already-confirmed result either.
  await assertFails(ali.doc("matches/m2").set({ ...match(), status: "confirmed" }));

  // Challenge moves: only Ali (challenged) accepts, Bob cannot accept his own.
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("challenges/c9").set(challengeFor("pending"));
  });
  const bob = env.authenticatedContext("bob").firestore();
  await assertFails(bob.doc("challenges/c9").update({ status: "accepted" }));
  await assertFails(ali.doc("challenges/c9").update({ status: "accepted", toId: "zed" }));
  await assertSucceeds(ali.doc("challenges/c9").update({ status: "accepted" }));
  // Marked played only once a result exists.
  await assertFails(ali.doc("challenges/c9").update({ status: "played" }));
  await assertSucceeds(ali.doc("challenges/m1").update({ status: "played" }));
});

test("only the two players can read a match", async () => {
  await assertSucceeds(env.authenticatedContext("bob").firestore().doc("matches/m1").get());
  await assertFails(env.authenticatedContext("eve").firestore().doc("matches/m1").get());
});

test("a report can name betting but cannot be read back", async () => {
  const db = env.authenticatedContext("ali").firestore();
  const report = (id, data) => send(db, "ali", "report", [[`reports/${id}`, data]]);
  await assertSucceeds(
    report("r1", { reporterId: "ali", targetId: "x", reason: "betting", createdAt: now() }),
  );
  await assertFails(report("r2", { reporterId: "ali", targetId: "x".repeat(200), reason: "spam" }));
  await assertFails(report("r3", { reporterId: "ali", targetId: "x", reason: "gift" }));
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
  await assertFails(
    send(ivy, "ivy", "comment", [["posts/p1/comments/i1", { byId: "ivy", text: "hey", createdAt: now() }]]),
  );
  await assertFails(ivy.doc("posts/p1/shabash/ivy").set({ at: new Date() }));
  await assertSucceeds(
    send(gus, "gus", "comment", [["posts/p1/comments/g1", { byId: "gus", text: "hey", createdAt: now() }]]),
  );
  // An empty or huge comment is refused.
  await assertFails(
    send(gus, "gus", "comment", [["posts/p1/comments/g2", { byId: "gus", text: "", createdAt: now() }]]),
  );
  // The post's author can remove someone else's comment on their post.
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("posts/p1/comments/c2").set({ byId: "gus", text: "rude" });
  });
  await assertFails(ivy.doc("posts/p1/comments/c2").delete());
  await assertSucceeds(env.authenticatedContext("fay").firestore().doc("posts/p1/comments/c2").delete());
});

test("posts carry only real results and the server's time", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc("matches/won").set({
      playerA: "uma", playerB: "val", framesA: 3, framesB: 1, highBreak: 52,
      format: "15 reds", frames: 3, clubId: "1", enteredBy: "uma", status: "confirmed",
    });
    await db.doc("matches/waiting").set({
      playerA: "uma", playerB: "val", framesA: 3, framesB: 0, highBreak: 0,
      format: "15 reds", frames: 3, clubId: "1", enteredBy: "uma", status: "awaitingConfirm",
    });
  });
  const uma = env.authenticatedContext("uma").firestore();
  const result = (overrides = {}) => ({
    authorId: "uma", kind: "result", text: "", opponentId: "val",
    scoreMine: 3, scoreTheirs: 1, format: "15 reds", highBreak: 52, clubId: "1",
    matchId: "won", audience: "friends", createdAt: now(), ...overrides,
  });
  const post = (id, data) => send(uma, "uma", "post", [[`posts/${id}`, data]]);
  await assertSucceeds(post("r1", result()));
  await assertFails(post("r2", result({ scoreMine: 9 }))); // made-up score
  await assertFails(post("r3", result({ matchId: "waiting", scoreTheirs: 0, highBreak: 0 }))); // not confirmed
  await assertFails(
    send(env.authenticatedContext("wes").firestore(), "wes", "post", [["posts/r4", result({ authorId: "wes" })]]),
  );

  const text = { authorId: "uma", kind: "text", text: "hi", audience: "friends" };
  await assertFails(post("t1", { ...text, createdAt: new Date(2099, 0, 1) })); // pinned to the top
  await assertFails(post("t2", { ...text, createdAt: now(), likes: 9999 }));
  await assertFails(post("t3", { ...text, createdAt: now(), text: "x".repeat(2001) }));
  await assertSucceeds(post("t4", { ...text, createdAt: now() }));
  // A post with no stamp, or in a burst of two under one stamp, is refused.
  await assertFails(uma.doc("posts/t5").set({ ...text, createdAt: now() }));
  await cooledDown("uma", "post");
  await assertFails(
    paced(uma, "uma", "post", [["posts/t6", { ...text, createdAt: now() }], ["posts/t7", { ...text, createdAt: now() }]]),
  );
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

  const challenge = (from, to) => ({
    fromId: from,
    toId: to,
    format: "15 reds",
    frames: 3,
    clubId: "1",
    when: "Tonight",
    message: "",
    status: "pending",
    createdAt: now(),
  });

  // Leo cannot ask Kim for friendship, challenge her or enter a result with her.
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("users/kim").set(profile({ name: "Kim", nameLower: "kim", handle: "kim" }));
    // An old request doc gone, so Leo could try again.
    await ctx.firestore().doc("friendships/kim_leo").delete();
  });
  await assertFails(
    send(leo, "leo", "friendRequest", [["friendships/kim_leo", { userA: "leo", userB: "kim", status: "pending" }]]),
  );
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("friendships/kim_leo").set({ userA: "kim", userB: "leo", status: "accepted" });
  });
  await assertFails(send(leo, "leo", "challenge", [["challenges/b1", challenge("leo", "kim")]]));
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
  await assertSucceeds(send(mia, "mia", "challenge", [["challenges/b2", challenge("mia", "kim")]]));
  // The blocker can still contact the player they blocked, and the list stays private.
  await assertSucceeds(send(kim, "kim", "challenge", [["challenges/b3", challenge("kim", "leo")]]));
  await assertFails(leo.doc("users/kim/blocked/leo").get());
});

test("a My clubs post is seen by club members and friends, nobody else", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    // Nat and Oli are in club c1. Quin is Nat's friend only. Pat is a stranger.
    await db.doc("clubs/c1/members/nat").set({ at: new Date(), uid: "nat" });
    await db.doc("clubs/c1/members/oli").set({ at: new Date(), uid: "oli" });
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
  await assertSucceeds(
    send(as("oli"), "oli", "comment", [["posts/cp1/comments/o1", { byId: "oli", text: "nice", createdAt: now() }]]),
  );
  await assertFails(
    send(as("pat"), "pat", "comment", [["posts/cp1/comments/p1", { byId: "pat", text: "hi", createdAt: now() }]]),
  );
  await assertSucceeds(as("oli").doc("posts/cp1/shabash/oli").set({ at: new Date() }));
  await assertFails(as("pat").doc("posts/cp1/shabash/pat").set({ at: new Date() }));

  // Posting: a club post must name a club the author is in, and cannot be moved later.
  const nat = as("nat");
  const mine = { authorId: "nat", kind: "text", text: "x", audience: "clubs", createdAt: now() };
  const natPost = (id, data) => send(nat, "nat", "post", [[`posts/${id}`, data]]);
  await assertSucceeds(natPost("n1", { ...mine, clubId: "c1" }));
  await assertFails(natPost("n2", { ...mine, clubId: "c2" })); // not a member
  await assertFails(natPost("n3", mine)); // no club named
  await assertFails(natPost("n4", { ...mine, audience: "everyone" }));

  // The copies of one "My clubs" post share a stamp: <id>_0, <id>_1, <id>_2, no more.
  const copy = { ...mine, clubId: "c1", groupId: "g9" };
  await assertSucceeds(
    send(nat, "nat", "post", [["posts/g9_0", copy], ["posts/g9_1", copy], ["posts/g9_2", copy]], "g9"),
  );
  await assertFails(
    send(nat, "nat", "post", [["posts/g8_0", copy], ["posts/g8_1", copy], ["posts/g8_2", copy], ["posts/g8_3", copy]], "g8"),
  );
  await assertFails(send(nat, "nat", "post", [["posts/other_0", copy]], "g7"));
  await assertFails(nat.doc("posts/cp1").update({ audience: "friends" }));
  await assertFails(nat.doc("posts/cp1").update({ clubId: "c2" }));
  await assertSucceeds(nat.doc("posts/cp1").update({ text: "club night, edited" }));
  await assertFails(nat.doc("posts/cp1").update({ kind: "result" }));

  // Joining needs a real club.
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("clubs/c1").set({ name: "Club 1" });
  });
  const join = (who, path, ref, body = { at: new Date(), uid: path.split("/").pop() }) =>
    send(as(who), who, "join", [[path, body]], ref);
  // A membership must name the player (the app finds a player's clubs by it).
  await assertFails(join("pat", "clubs/c1/members/pat", "c1", { at: new Date() }));
  await assertFails(join("pat", "clubs/c1/members/pat", "c1", { at: new Date(), uid: "oli" }));
  await assertSucceeds(join("pat", "clubs/c1/members/pat", "c1"));
  await assertFails(join("pat", "clubs/fake/members/pat", "fake"));
  await assertFails(join("pat", "clubs/c1/members/oli", "c1"));
  // A player lists their own memberships across clubs, nobody else's.
  const patDb = as("pat");
  const patClubs = await assertSucceeds(
    patDb.collectionGroup("members").where("uid", "==", "pat").get(),
  );
  assert.deepEqual(patClubs.docs.map((d) => d.ref.parent.parent.id), ["c1"]);
  await assertFails(patDb.collectionGroup("members").where("uid", "==", "oli").get());
  await assertFails(patDb.collectionGroup("members").get());
  // The club screen checks which friends are members.
  await assertSucceeds(
    patDb.collection("clubs/c1/members").where("__name__", "in", ["oli", "pat"]).get(),
  );
  // Joining without a stamp is refused (joins are limited per day).
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("clubs/c2").set({ name: "Club 2" });
  });
  await assertFails(as("pat").doc("clubs/c2/members/pat").set({ at: new Date() }));
});

test("each kind of action has a daily maximum, and the count cannot be faked", async () => {
  const max = env.authenticatedContext("maxed").firestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("users/maxed-target/private/settings").set({ challengeAudience: "anyone" });
  });
  const challenge = () => ({
    fromId: "maxed", toId: "maxed-target", format: "15 reds", frames: 3, clubId: "1",
    when: "Tonight", message: "", status: "pending", createdAt: now(),
  });
  const sendWithCount = (id, count) => {
    const batch = max.batch();
    batch.set(max.doc("users/maxed/limits/challenge"), { at: now(), ref: id, count });
    batch.set(max.doc(`challenges/${id}`), challenge());
    return batch.commit();
  };
  // 29 already today (20 seconds ago, so the cooldown is over): number 30 is fine.
  await cooledDown("maxed", "challenge", { seconds: 20, count: 29 });
  await assertSucceeds(sendWithCount("m30", 30));
  // 30 today: the 31st is refused, even after the cooldown.
  await cooledDown("maxed", "challenge", { seconds: 20, count: 30 });
  await assertFails(sendWithCount("m31", 31));
  // Claiming it is a new day (count 1) or skipping numbers does not work.
  await assertFails(sendWithCount("m31", 1));
  await assertFails(sendWithCount("m31", 12));
  // A new stamp must start at 1.
  const fresh = env.authenticatedContext("fresh").firestore();
  await assertFails(fresh.doc("users/fresh/limits/post").set({ at: now(), ref: "p", count: 5 }));
  // Club suggestions are limited too, and checked.
  const suggest = (id, data) => send(max, "maxed", "suggestion", [[`clubSuggestions/${id}`, data]]);
  const good = { suggestedBy: "maxed", name: "New club", area: "DHA", city: "Karachi", ownerPhone: "", createdAt: now() };
  await assertSucceeds(suggest("s1", good));
  await assertFails(suggest("s2", { ...good, suggestedBy: "someone-else" }));
  await assertFails(suggest("s3", { ...good, name: "x".repeat(81) }));
  await assertFails(max.doc("clubSuggestions/s4").set(good)); // no stamp
});

test("display names cannot pose as the CueUp team", async () => {
  const as = (uid) => env.authenticatedContext(uid).firestore();
  const named = (name, handle) => ({ name, nameLower: name.toLowerCase(), handle });
  for (const [i, name] of ["CueUp Support", "Cue Up", "Admin Ali", "Official PBSA", "Moderator", "Ali (staff)"].entries()) {
    await assertFails(createProfile(as(`imp${i}`), `imp${i}`, named(name, `imp_user${i}`)));
  }
  // Ordinary names that only contain those letters are fine.
  await assertSucceeds(createProfile(as("adm"), "adm", named("Adminah Khan", "adminah_k")));
  // Renaming to an official-looking name is refused too.
  await assertFails(as("adm").doc("users/adm").update({ name: "CueUp", nameLower: "cueup" }));
  await assertSucceeds(as("adm").doc("users/adm").update({ city: "Quetta" }));
});

test("a profile photo must be the player's own upload", async () => {
  const own = env.authenticatedContext("pic").firestore();
  await createProfile(own, "pic", { name: "Pic", nameLower: "pic", handle: "pic_one" });
  const url = (uid, host = "https://firebasestorage.googleapis.com") =>
    `${host}/v0/b/cueup-b02a0.firebasestorage.app/o/avatars%2F${uid}%2Favatar.jpg?alt=media&token=abc`;
  await assertSucceeds(own.doc("users/pic").update({ photoUrl: url("pic") }));
  await assertSucceeds(own.doc("users/pic").update({ photoUrl: url("pic", "http://10.0.2.2:9199") }));
  // Someone else's photo, another server, or a path trick: refused.
  await assertFails(own.doc("users/pic").update({ photoUrl: url("someone") }));
  await assertFails(own.doc("users/pic").update({ photoUrl: url("pic", "https://evil.example") }));
  await assertFails(own.doc("users/pic").update({ photoUrl: url("pic%2F..%2Fsomeone") }));

  // The phones for push notifications: a list, at most 10.
  const tokens = (n) => Array.from({ length: n }, (_, i) => `token-${i}`);
  await assertSucceeds(own.doc("users/pic/private/settings").set({ fcmTokens: tokens(10) }));
  await assertFails(own.doc("users/pic/private/settings").set({ fcmTokens: tokens(11) }));
  await assertFails(own.doc("users/pic/private/settings").set({ fcmTokens: "not-a-list" }));
});

test("moderators review reports, disputes and suggestions; players cannot", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc("admins/mod1").set({ note: "added in the console" });
    await db.doc("reports/mr1").set({ reporterId: "rep", targetId: "mpost", reason: "betting" });
    await db.doc("disputes/md1").set({ disputedBy: "x", matchId: "m", match: {} });
    await db.doc("clubSuggestions/ms1").set({ suggestedBy: "rep", name: "Club", ownerPhone: "0300" });
    await db.doc("posts/mpost").set({ authorId: "bad", kind: "text", text: "bet with me" });
    await db.doc("posts/mpost/comments/mc1").set({ byId: "bad", text: "x" });
  });
  const mod = env.authenticatedContext("mod1").firestore();
  const rep = env.authenticatedContext("rep").firestore();

  // Nobody makes themselves a moderator.
  await assertFails(rep.doc("admins/rep").set({}));
  await assertFails(rep.doc("admins/mod1").get());
  await assertSucceeds(mod.doc("admins/mod1").get());

  // Players cannot read any of it, not even their own report.
  for (const path of ["reports/mr1", "disputes/md1", "clubSuggestions/ms1"]) {
    await assertFails(rep.doc(path).get());
    await assertSucceeds(mod.doc(path).get());
  }
  await assertFails(rep.collection("reports").get());
  await assertSucceeds(mod.collection("reports").get());

  // A moderator resolves a report (only the resolution fields, stamped by them).
  await assertFails(mod.doc("reports/mr1").update({ reason: "spam" }));
  await assertFails(mod.doc("reports/mr1").update({ status: "resolved", resolvedBy: "someone", resolvedAt: now() }));
  await assertFails(rep.doc("reports/mr1").update({ status: "resolved", resolvedBy: "rep", resolvedAt: now() }));
  await assertSucceeds(mod.doc("reports/mr1").update({ status: "resolved", resolvedBy: "mod1", resolvedAt: now() }));
  await assertFails(mod.doc("reports/mr1").delete());

  // A moderator opens and removes the reported post and its comments.
  await assertSucceeds(mod.doc("posts/mpost").get());
  await assertSucceeds(mod.collection("posts/mpost/comments").get());
  await assertFails(rep.collection("posts/mpost/comments").get());
  await assertFails(rep.doc("posts/mpost").delete());
  await assertSucceeds(mod.doc("posts/mpost/comments/mc1").delete());
  await assertSucceeds(mod.doc("posts/mpost").delete());
  // But cannot list everyone's posts, or touch ratings.
  await assertFails(mod.collection("posts").get());
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("users/rated").set(profile({ name: "Rated", nameLower: "rated", handle: "rated" }));
  });
  await assertFails(mod.doc("users/rated").update({ rating: 2400 }));

  // Clubs: moderators add them, players cannot.
  const club = { name: "New Club", area: "DHA", city: "Karachi", tables: 6, hours: "2 PM to 2 AM", about: "" };
  await assertFails(rep.doc("clubs/newc").set(club));
  await assertFails(mod.doc("clubs/newc").set({ ...club, owner: "me" }));
  await assertSucceeds(mod.doc("clubs/newc").set(club));
  // Suggestions and disputes are removed once handled.
  await assertFails(rep.doc("clubSuggestions/ms1").delete());
  await assertSucceeds(mod.doc("clubSuggestions/ms1").delete());
  await assertSucceeds(mod.doc("disputes/md1").delete());
});

test("a username in use cannot be let go of", async () => {
  const own = env.authenticatedContext("owner1").firestore();
  await createProfile(own, "owner1", { name: "Owner", nameLower: "owner", handle: "owner_one" });
  // Deleting the claim while the profile still shows it would let someone copy it.
  await assertFails(own.doc("handles/owner_one").delete());
});

test("private settings, notifications, blocked and hidden lists are the owner's alone", async () => {
  const sam = env.authenticatedContext("sam2").firestore();
  const eve = env.authenticatedContext("eve2").firestore();
  // Settings: only known fields and values, only the settings document.
  await assertSucceeds(sam.doc("users/sam2/private/settings").set({ challengeAudience: "anyone" }));
  await assertSucceeds(
    sam.doc("users/sam2/private/settings").set({ notifications: { challenges: false, results: true } }, { merge: true }),
  );
  await assertFails(sam.doc("users/sam2/private/settings").set({ challengeAudience: "everyone" }));
  await assertFails(sam.doc("users/sam2/private/settings").set({ isAdmin: true }));
  await assertFails(sam.doc("users/sam2/private/settings").set({ notifications: { junk: "x".repeat(1000) } }));
  await assertFails(sam.doc("users/sam2/private/other").set({ challengeAudience: "anyone" }));
  await assertFails(sam.doc("users/sam2/private/settings").delete());
  await assertFails(eve.doc("users/sam2/private/settings").set({ challengeAudience: "anyone" }));
  await assertFails(eve.doc("users/sam2/private/settings").get());

  // Notifications: the owner can only mark one read.
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().doc("users/sam2/notifications/n1").set({ text: " hi", read: false });
  });
  await assertFails(sam.doc("users/sam2/notifications/n1").update({ text: " sent you money" }));
  await assertFails(sam.doc("users/sam2/notifications/n2").set({ text: " fake", read: false }));
  await assertFails(eve.doc("users/sam2/notifications/n1").get());
  await assertFails(eve.doc("users/sam2/notifications/n1").update({ read: true }));
  await assertSucceeds(sam.doc("users/sam2/notifications/n1").update({ read: true }));
  await assertFails(sam.doc("users/sam2/notifications/n1").update({ read: false }));
  await assertFails(sam.doc("users/sam2/notifications/n1").delete());

  // Blocked and hidden lists.
  await assertSucceeds(sam.doc("users/sam2/blocked/eve2").set({ at: now() }));
  await assertFails(sam.doc("users/sam2/blocked/sam2").set({ at: now() })); // yourself
  await assertFails(sam.doc("users/sam2/blocked/x1").set({ at: new Date(2000, 0, 1) })); // own clock
  await assertFails(sam.doc("users/sam2/blocked/x2").set({ at: now(), note: "x" }));
  await assertFails(eve.doc("users/sam2/blocked/eve2").delete()); // undoing someone's block
  await assertFails(eve.doc("users/sam2/blocked/eve2").get());
  await assertSucceeds(sam.doc("users/sam2/hidden/p1").set({ at: now() }));
  await assertFails(eve.doc("users/sam2/hidden/p2").set({ at: now() }));
  await assertFails(eve.doc("users/sam2/hidden/p1").get());
});

test("a text post cannot carry a score to pass for a result", async () => {
  const tom = env.authenticatedContext("tom").firestore();
  const fake = {
    authorId: "tom", kind: "text", text: "won!", audience: "friends", createdAt: now(),
    opponentId: "someone", scoreMine: 5, scoreTheirs: 0,
  };
  await assertFails(send(tom, "tom", "post", [["posts/tf1", fake]]));
  await assertFails(send(tom, "tom", "post", [["posts/tf2", { ...fake, kind: "breakScore", breakValue: 147 }]]));
});

// --- Cloud Storage (profile photos) ----------------------------------------

const upload = (task) => new Promise((resolve, reject) => task.then(resolve, reject));

test("profile photos: owner only, small images only, no SVG", async () => {
  const store = (uid) => env.authenticatedContext(uid).storage();
  const bytes = new Uint8Array([0xff, 0xd8, 0xff, 0xd9]);
  await assertSucceeds(upload(store("pia").ref("avatars/pia/me.jpg").put(bytes, { contentType: "image/jpeg" })));
  await assertSucceeds(store("quinn").ref("avatars/pia/me.jpg").getMetadata()); // others can see it
  await assertFails(env.unauthenticatedContext().storage().ref("avatars/pia/me.jpg").getMetadata());
  // Not into someone else's folder, and nobody else can remove it.
  await assertFails(upload(store("quinn").ref("avatars/pia/x.jpg").put(bytes, { contentType: "image/jpeg" })));
  await assertFails(store("quinn").ref("avatars/pia/me.jpg").delete());
  // SVG can carry scripts; anything but JPEG, PNG and WebP is refused.
  await assertFails(upload(store("pia").ref("avatars/pia/me.svg").put(bytes, { contentType: "image/svg+xml" })));
  await assertFails(upload(store("pia").ref("avatars/pia/me.jpg").put(bytes, { contentType: "image/svg+xml" })));
  await assertFails(upload(store("pia").ref("avatars/pia/notes.txt").put(bytes, { contentType: "text/plain" })));
  // Odd file names and big files are refused.
  await assertFails(upload(store("pia").ref("avatars/pia/../../x.jpg").put(bytes, { contentType: "image/jpeg" })));
  await assertFails(upload(store("pia").ref("avatars/pia/" + "a".repeat(60) + ".jpg").put(bytes, { contentType: "image/jpeg" })));
  const big = new Uint8Array(2 * 1024 * 1024 + 10);
  await assertFails(upload(store("pia").ref("avatars/pia/big.jpg").put(big, { contentType: "image/jpeg" })));
  // Nothing outside avatars/.
  await assertFails(upload(store("pia").ref("other/pia.jpg").put(bytes, { contentType: "image/jpeg" })));
  // The owner can remove their own photo.
  await assertSucceeds(store("pia").ref("avatars/pia/me.jpg").delete());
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
      highBreak: 64,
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
    // The best break is kept on the profile, so the app needs no match list.
    assert.equal(a.bestBreak, 64);
    assert.equal(b.bestBreak, 64);
    assert.equal(m.status, "confirmed");
  });

  // Confirming again changes nothing.
  const again = await call(bob.token, "confirmMatch", { matchId: "flow" });
  assert.equal(again.status, 400);
});

test("deleteAccount removes everything the player left behind", async () => {
  const gone = await signUp("del-gone");
  const stay = await signUp("del-stay");
  const g = gone.uid;
  const s = stay.uid;
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc(`users/${g}`).set(profile({ name: "Gone", nameLower: "gone", handle: "gone_one" }));
    await db.doc(`users/${s}`).set(profile({ name: "Stay", nameLower: "stay", handle: "stay_one" }));
    await db.doc("handles/gone_one").set({ uid: g });
    await db.doc(`users/${g}/private/settings`).set({ challengeAudience: "anyone" });
    // Stay's post, with Gone's comment and Shabash on it.
    await db.doc("posts/delp").set({ authorId: s, kind: "text", text: "hi" });
    await db.doc("posts/delp/comments/c1").set({ byId: g, text: "nice" });
    await db.doc("posts/delp/comments/c2").set({ byId: s, text: "thanks" });
    await db.doc(`posts/delp/shabash/${g}`).set({ at: new Date(), by: g });
    await db.doc("clubs/delc").set({ name: "Club" });
    await db.doc(`clubs/delc/members/${g}`).set({ at: new Date(), uid: g });
    await db.doc(`clubs/delc/members/${s}`).set({ at: new Date(), uid: s });
    await db.doc("reports/delr").set({ reporterId: g, targetId: "x", reason: "spam" });
    await db.doc("clubSuggestions/dels").set({ suggestedBy: g, name: "X" });
    await db.doc("disputes/deld").set({ disputedBy: g, matchId: "m", match: { enteredBy: s } });
    await db.doc(`users/${s}/notifications/fromgone`).set({ actorId: g, text: " hi", read: false });
    await db.doc(`users/${s}/notifications/fromother`).set({ actorId: "other", text: " hi", read: false });
  });

  const res = await call(gone.token, "deleteAccount", {});
  assert.equal(res.status, 200);

  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const exists = async (path) => (await db.doc(path).get()).exists;
    for (const path of [
      `users/${g}`, `users/${g}/private/settings`, "handles/gone_one",
      "posts/delp/comments/c1", `posts/delp/shabash/${g}`, `clubs/delc/members/${g}`,
      "reports/delr", "clubSuggestions/dels", "disputes/deld", `users/${s}/notifications/fromgone`,
    ]) {
      assert.equal(await exists(path), false, `${path} should be deleted`);
    }
    // Other players' things stay.
    for (const path of [
      `users/${s}`, "posts/delp", "posts/delp/comments/c2", `clubs/delc/members/${s}`,
      `users/${s}/notifications/fromother`,
    ]) {
      assert.equal(await exists(path), true, `${path} should stay`);
    }
  });
});

test("confirmMatch: after 3 rated results in a day, the same pair stops moving ratings", async () => {
  const una = await signUp("farm-una");
  const vic = await signUp("farm-vic");
  const recent = new Date(Date.now() - 60 * 60 * 1000);
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc(`users/${una.uid}`).set(profile({ name: "Una" }));
    await db.doc(`users/${vic.uid}`).set(profile({ name: "Vic" }));
    // Three rated results today already (in both orders).
    for (const [i, [a, b]] of [[una, vic], [vic, una], [una, vic]].entries()) {
      await db.doc(`matches/farm${i}`).set({
        playerA: a.uid, playerB: b.uid, framesA: 1, framesB: 0, enteredBy: a.uid,
        status: "confirmed", ratingDeltaA: 12, ratingDeltaB: -12, confirmedAt: recent,
      });
    }
    await db.doc("matches/farm3").set({
      playerA: una.uid, playerB: vic.uid, framesA: 1, framesB: 0, enteredBy: una.uid,
      status: "awaitingConfirm",
    });
  });
  const ok = await call(vic.token, "confirmMatch", { matchId: "farm3" });
  assert.equal(ok.status, 200);
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const m = (await db.doc("matches/farm3").get()).data();
    assert.equal(m.status, "confirmed");
    assert.equal(m.ratingCapped, true);
    assert.equal(m.ratingDeltaA, 0);
    const u = (await db.doc(`users/${una.uid}`).get()).data();
    assert.equal(u.rating, 1200); // unchanged
    assert.equal(u.wins, 1); // the win still counts
  });
});

test("disputeMatch takes the result back, keeps a record and leaves ratings alone", async () => {
  const cat = await signUp("dis-cat");
  const dave = await signUp("dis-dave");
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc(`users/${cat.uid}`).set(profile({ name: "Cat" }));
    await db.doc(`users/${dave.uid}`).set(profile({ name: "Dave" }));
    await db.doc("challenges/dis").set({ fromId: cat.uid, toId: dave.uid, status: "played" });
    await db.doc("matches/dis").set({
      playerA: cat.uid,
      playerB: dave.uid,
      framesA: 3,
      framesB: 0,
      enteredBy: cat.uid,
      status: "awaitingConfirm",
    });
  });
  // Only the reasons the app offers.
  const bad = await call(dave.token, "disputeMatch", { matchId: "dis", reason: "pay me" });
  assert.equal(bad.status, 400);

  const res = await call(dave.token, "disputeMatch", { matchId: "dis", reason: "Wrong frame count" });
  assert.equal(res.status, 200);
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    // The result is gone and the match is upcoming again (re-enter the score).
    assert.equal((await db.doc("matches/dis").get()).exists, false);
    assert.equal((await db.doc("challenges/dis").get()).data().status, "accepted");
    // Staff keep a record.
    const records = (await db.collection("disputes").where("matchId", "==", "dis").get()).docs;
    assert.equal(records.length, 1);
    assert.equal(records[0].data().reason, "Wrong frame count");
    assert.equal(records[0].data().disputedBy, dave.uid);
    assert.equal((await db.doc(`users/${cat.uid}`).get()).data().rating, 1200);
    assert.equal((await db.doc(`users/${dave.uid}`).get()).data().rating, 1200);
  });
  // Players cannot read the record.
  await assertFails(env.authenticatedContext(cat.uid).firestore().collection("disputes").get());
});

test("a decline reason comes from the app's list, and only the canceller is named", async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc("challenges/dr1").set(challengeFor("pending")); // bob -> ali
    await db.doc("challenges/dr2").set(challengeFor("accepted"));
  });
  const ali = env.authenticatedContext("ali").firestore();
  const bob = env.authenticatedContext("bob").firestore();
  await assertFails(ali.doc("challenges/dr1").update({ status: "declined", declineReason: "Send me money" }));
  await assertFails(ali.doc("challenges/dr1").update({ status: "accepted", declineReason: "Busy this week" }));
  await assertSucceeds(ali.doc("challenges/dr1").update({ status: "declined", declineReason: "Busy this week" }));

  await assertFails(bob.doc("challenges/dr2").update({ status: "cancelled", cancelledBy: "ali" }));
  await assertSucceeds(bob.doc("challenges/dr2").update({ status: "cancelled", cancelledBy: "bob" }));
});
