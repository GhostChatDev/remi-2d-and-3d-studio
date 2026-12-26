# Remi Studio: faults found by a hunt on 26 December 2026. None fixed yet.

Paths are under `web/remi/`. `web/` belongs to main and was not touched from the frog branch. A fix needs the owner's yes.

| # | What happens | Where |
|---|---|---|
| 1 | "Don't …" does the opposite: "don't add holes" adds holes, "don't remove the coins" removes them, "don't call it Bob" names it Bob | `page/wish.js:286-307`: `name`, `kind`, `road`, `shooting` run before the "not" check |
| 2 | A complaint turns the dial the wrong way: "jumping is too hard" lowers the jump, "it shakes so much" shakes more, "so loud" is louder | `page/wish.js:26, 38-46, 121, 128-130, 256-258` |
| 3 | A drawn room is lost after another kind of game and 20 changes and a reload: it lives only in Undo | `page/app.js:99-111`, `page/shelf.js:17` |
| 4 | "jump higher but not the same" throws; in the Build box every later change is then not saved | `page/named.js:186-191` (return `!!w && …`), `page/app.js:121` saves after `show()` |
| 5 | Drawing a room stutters: each cell rebuilds the room (95-128 ms with a 4x slowed processor, not measured on a phone) | `godot/bridge.gd:235-247`, `page/app.js:124-129` |
| 6 | Two fingers to move the paper also stamp a block (or erase, with the broom) | `page/paper.js:40-47` |
| 7 | On a phone, swiping on a room picture does not scroll the Name tool | `page/tools.css:90`: add `.begin .map { touch-action: manipulation }` |
| 8 | "copy the game and make it night" also changes the original; "too high, undo" does nothing; "undo all" takes one step | `page/app.js:316-324`, `page/wish.js:20` |
| 9 | "add a dog called Rex" renames the game to Rex | `page/wish.js:103` |
| 10 | A game deleted after Stop with a paid try ready stays on the shelf (seen with the pretend helper) | `page/helper.js:398-403` |
| 11 | "harder jumps" is heard as Dutch and answered about sound | `page/words.js:123, 214-221` |

**For the merge of `claude/frog-game`:** kit `touch` has two new static vars, so `tests/godot/test_eyes.gd` is red there until `"TchPad.wish"` and `"TchPad.editing"` are added to `SAME` (line 8). Both are a player's settings, the same for every room.

**Tests at the hunt:** 253 unit tests and the other Godot and browser tests passed.
