// The game's rules loaded into a fresh world of their own, without a page or a screen.
"use strict";
const fs = require("node:fs"), path = require("node:path"), vm = require("node:vm");
const root = path.join(__dirname, "..");
const read = (f) => fs.readFileSync(path.join(root, f), "utf8");

// seed: Math.random in there gives the same numbers every time. change: rewrites the source, to prove that a test bites.
function game(seed = 1, change = (s) => s) {
  let r = seed * 7919 + 1;
  const random = () => { r = (r * 1103515245 + 12345) % 2147483648; return r / 2147483648; };
  const world = vm.createContext({ console });
  vm.runInContext("Math.random = null", world);
  world.random = random;
  vm.runInContext("Math.random = random", world);
  const names = "G, step, start, build, clean, makeFoe, WATER, GROUND, DEFAULTS, LIMITS, ELEMENTS, ROOMS, CUTS, rank";
  vm.runInContext(change(read("engine.js")) + `;globalThis.X = { ${names} };`, world);
  return { ...world.X, random };
}
module.exports = { game, read, root };
