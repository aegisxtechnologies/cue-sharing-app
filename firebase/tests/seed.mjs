// Fills the LOCAL emulator database with invented clubs and pros, so the app
// has something to show. Run it after `npm run dev` is up (from firebase/tests):
//
//     npm run seed
//
// It only ever talks to the emulator on 127.0.0.1, never to a real project.
// Everything here is made up (CLAUDE.md rule 6): sample data only.

import { initializeTestEnvironment } from "@firebase/rules-unit-testing";

const env = await initializeTestEnvironment({
  projectId: "demo-cueup",
  firestore: { host: "127.0.0.1", port: 8080 },
});

const clubs = {
  "sample-1": {
    name: "Green Baize Club", area: "Gulberg", city: "Lahore", tables: 8,
    hours: "12 PM to 2 AM", about: "Sample club. Eight full-size snooker tables.",
  },
  "sample-2": {
    name: "Corner Pocket Snooker", area: "DHA Phase 5", city: "Karachi", tables: 6,
    hours: "2 PM to 3 AM", about: "Sample club. Six tables and a small cafe.",
  },
  "sample-3": {
    name: "Century Break Hall", area: "F-7", city: "Islamabad", tables: 5,
    hours: "3 PM to 1 AM", about: "Sample club. Quiet hall, five tables.",
  },
  "sample-4": {
    name: "Blue Ball Club", area: "Saddar", city: "Rawalpindi", tables: 4,
    hours: "1 PM to 12 AM", about: "Sample club. Four tables, friendly league nights.",
  },
};

const pros = {
  "sample-pro-1": {
    name: "Sample Pro One", city: "Lahore", tag: "Sample",
    bio: "Invented player for testing. Not a real person.", source: "Sample",
  },
  "sample-pro-2": {
    name: "Sample Pro Two", city: "Karachi", tag: "Sample",
    bio: "Invented player for testing. Not a real person.", source: "Sample",
  },
  "sample-pro-3": {
    name: "Sample Pro Three", city: "Islamabad", tag: "Sample",
    bio: "Invented player for testing. Not a real person.", source: "Sample",
  },
};

await env.withSecurityRulesDisabled(async (ctx) => {
  const db = ctx.firestore();
  for (const [id, data] of Object.entries(clubs)) await db.doc(`clubs/${id}`).set(data);
  for (const [id, data] of Object.entries(pros)) await db.doc(`proPlayers/${id}`).set(data);
});

console.log(`Seeded ${Object.keys(clubs).length} clubs and ${Object.keys(pros).length} pros.`);
await env.cleanup();
