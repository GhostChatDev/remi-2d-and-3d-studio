// A copied game is a text that somebody else may have written. Only what the panel could have made gets in.
"use strict";
const test = require("node:test"), assert = require("node:assert/strict");
const { game } = require("./game.js");

const g = game();
const load = (text) => JSON.parse(JSON.stringify(g.clean(JSON.parse(text))));
const first = load("null");

test("something that is no game gives the first game", () => {
  for (const text of ["null", "7", '"ice"', "[]", "{}", "true"]) assert.deepEqual(load(text), first, text);
});

test("wrong keys do not come in", () => {
  assert.deepEqual(load('{"cheat":true,"mode":"won","hp":999}'), first);
});

test("wrong types do not come in", () => {
  const text = '{"element":["fire"],"hour":["dusk"],"weather":{},"speed":"9","jump":null,"health":[3],"foes":true,"tough":{},"boss":"x","rooms":"boss"}';
  assert.deepEqual(load(text), first);
  assert.deepEqual(load('{"rooms":[1,null,["boss"],{},"nowhere"]}'), first);
});

test("names that every object has are no element, hour or room", () => {
  for (const name of ["__proto__", "constructor", "toString", "hasOwnProperty"]) {
    assert.deepEqual(load(`{"element":"${name}","hour":"${name}","weather":"${name}","rooms":["${name}"]}`), first, name);
  }
});

test("__proto__ changes nothing, here or in the game", () => {
  assert.deepEqual(load('{"__proto__":{"element":"fire","health":1},"rooms":["__proto__"]}'), first);
  assert.equal(({}).element, undefined);
});

test("numbers stay within the sliders", () => {
  const s = load('{"speed":99,"jump":-1,"health":1000.7,"foes":1e308,"tough":0,"boss":-5}');
  assert.deepEqual([s.speed, s.jump, s.health, s.foes, s.tough, s.boss], [1.6, 0.85, 12, 2, 0.5, 0.25]);
});

test("a thousand rooms become at most fourteen, with one boss at the end", () => {
  const rooms = Array.from({ length: 1000 }, (_, i) => (i % 3 ? "quay" : "boss"));
  const s = load(JSON.stringify({ rooms }));
  assert.ok(s.rooms.length <= 14);
  assert.equal(s.rooms.filter((r) => r === "boss").length, 1);
  assert.equal(s.rooms.at(-1), "boss");
});

test("whatever was loaded can be played", () => {
  const h = game();
  Object.assign(h.G.set, h.clean(JSON.parse('{"element":"__proto__","hour":"constructor","rooms":["toString"]}')));
  h.start();
  h.G.keys.blade = true;
  for (let i = 0; i < 30; i++) h.step();
});
