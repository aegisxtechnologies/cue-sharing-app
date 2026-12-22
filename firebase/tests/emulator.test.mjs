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

// The server's clock, the way the app stamps every document.
const now = () => firebase.firestore.FieldValue.serverTimestamp();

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

// A write sent together with the cooldown stamp the rules ask for. `ref` is
// the id of the document the stamp is for (the last part of the first path).
function paced(db, uid, kind, writes, ref = writes[0][0].split("/").pop()) {
  const batch = db.batch();
  batch.set(db.doc(`users/${uid}/limits/${kind}`), { at: now(), ref });
  for (const [path, data] of writes) batch.set(db.doc(path), data);
  return batch.commit();
}

// Pretends the player's last action of this kind was a minute ago, so the
// cooldown is over and a test can check something else.
async function cooledDown(uid, kind) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await ctx
      .firestore()
      .doc(`users/${uid}/limits/${kind}`)
      .set({ at: new Date(Date.now() - 60_000), ref: "old" });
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
  burst.set(spam.doc("users/spam/limits/challenge"), { at: now(), ref: "c1" });
  burst.set(spam.doc("challenges/c1"), challenge("target1"));
  burst.set(spam.doc("challenges/c2"), challenge("target2"));
  await assertFails(burst.commit());
  // A stamp with a made-up time (to look old, or far in the future): refused.
  const backdated = spam.batch();
  backdated.set(spam.doc("users/spam/limits/challenge"), { at: new Date(2000, 0, 1), ref: "c1" });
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
  await assertSucceeds(as("pat").doc("clubs/c1/members/pat").set({ at: new Date() }));
  await assertFails(as("pat").doc("clubs/fake/members/pat").set({ at: new Date() }));
  await assertFails(as("pat").doc("clubs/c1/members/oli").set({ at: new Date() }));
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
