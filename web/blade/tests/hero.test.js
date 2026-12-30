// hero.json and hero.webp are a pack that anybody may replace. These say what the game needs of it.
"use strict";
const test = require("node:test"), assert = require("node:assert/strict");
const fs = require("node:fs"), path = require("node:path"), vm = require("node:vm");
const { game, read, root } = require("./game.js");

const hero = JSON.parse(read("hero.json"));

// The clips the game asks for, read from the game itself: how fast each runs (art.js) and every cut (engine.js).
function asked() {
  const pace = read("art.js").match(/const PACE = (\{[^}]*\});/);
  assert.ok(pace, "art.js no longer has PACE");
  return [...new Set([...Object.keys(vm.runInNewContext(`(${pace[1]})`)), ...Object.keys(game().CUTS)])];
}

// Width and height from a WebP file's header.
function size(file) {
  const b = fs.readFileSync(file), kind = b.toString("ascii", 12, 16);
  assert.equal(b.toString("ascii", 8, 12), "WEBP");
  if (kind === "VP8X") return [b.readUIntLE(24, 3) + 1, b.readUIntLE(27, 3) + 1];
  if (kind === "VP8L") { const v = b.readUInt32LE(21); return [(v & 0x3fff) + 1, ((v >>> 14) & 0x3fff) + 1]; }
  return [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff];
}

test("the hero has a name and a height", () => {
  assert.ok(typeof hero.name === "string" && hero.name.trim().length > 0);
  assert.ok(hero.height > 0);
});

test("every clip the game asks for is there", () => {
  const clips = asked();
  assert.ok(clips.length >= 18, clips.join(" "));
  for (const c of clips) assert.ok(Array.isArray(hero.clips[c]) && hero.clips[c].length > 0, `no clip ${c}`);
});

// A ZIP of the studio comes without the picture (.gitattributes): there this is not checked.
const zip = !fs.existsSync(path.join(root, "hero.webp")) && !fs.existsSync(path.join(root, "..", "..", ".git"));
test("every frame lies inside the picture and says where the feet and the hand are", { skip: zip && "NOT CHECKED: a ZIP copy has no hero.webp" }, () => {
  const [wide, high] = size(path.join(root, "hero.webp"));
  for (const [clip, frames] of Object.entries(hero.clips)) frames.forEach((f, i) => {
    const at = `${clip} ${i}`;
    assert.ok(f.w > 0 && f.h > 0 && f.x >= 0 && f.y >= 0 && f.x + f.w <= wide && f.y + f.h <= high, at);
    assert.ok([f.ox, f.oy, ...f.hand].every(Number.isFinite) && f.hand.length === 2, at);
  });
});
