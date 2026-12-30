// The bot finishes every room, and the first game with each element. A bot can be unlucky: one of three seeds has to do it.
"use strict";
const test = require("node:test"), assert = require("node:assert/strict");
const { game } = require("./game.js");
const { play } = require("./bot.js");

const { ROOMS, ELEMENTS, DEFAULTS } = game();

function finishes(set) {
  const tries = [];
  for (const seed of [1, 2, 3]) {
    const r = play(set, seed);
    if (r.won) return;
    tries.push(r);
  }
  assert.fail(`no seed finished: ${JSON.stringify(tries)}`);
}

for (const room of Object.keys(ROOMS)) test(`room ${room} can be finished`, () => finishes({ rooms: [room] }));
for (const element of Object.keys(ELEMENTS)) test(`the first game can be finished with ${element}`, () => finishes({ element, rooms: DEFAULTS.rooms }));
