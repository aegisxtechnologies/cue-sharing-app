import assert from "node:assert/strict";
import { test } from "node:test";
import { eloDelta } from "./elo";

test("equal ratings move by half of K", () => {
  assert.equal(eloDelta(1200, 1200, true), 12);
  assert.equal(eloDelta(1200, 1200, false), -12);
});

test("an upset moves more than an expected win", () => {
  assert.ok(eloDelta(1200, 1400, true) > eloDelta(1400, 1200, true));
});

test("winner and loser changes cancel out at equal ratings", () => {
  assert.equal(eloDelta(1300, 1300, true) + eloDelta(1300, 1300, false), 0);
});
