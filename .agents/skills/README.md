# Skills: one short page for each job

A skill is the shortest way from a job to a result that a player loves: the steps, the exact calls, what good looks like, the real traps. The handbook says why.

**For an agent whose app knows no skills:** take the job from the list, open `.agents/skills/<name>/SKILL.md`, follow it. `node tools/godot/cli.mjs handbook routes job="camera"` names the skill for a job.

<!-- skills: made by design/source/make-skills.js -->
| Skill | What it makes, and when to take it |
|---|---|
| `creature-rpg` | Builds a small RPG where you meet, win over and raise your own creatures, with turn battles, maps and drawn sprites. Use when they say "monster collecting", "turn-based battles", "catch and train", "a creature game". |
| `fighting-game` | Builds a duel of two fighters in 2D or 3D, with fair moves as data, a computer rival and proof of the balance. Use when they want a fighting game, a versus game, combos, "one against one", a new fighter or move. |
| `fix-errors` | Finds and mends what is broken, from red text and crashes to a slow or frozen game. Use when somebody says "it crashes", "there is an error", "it lags", "the hero is gone". |
| `foes-and-bosses` | Makes enemies that warn before they hit, a second and third kind, and a boss with phases. Use when somebody says "add an enemy", "make a boss", "the foes are boring", "unfair" or "too easy". |
| `game-feel` | Makes running, jumping, hitting and the camera feel right, by numbers and films. Use when somebody says "it feels floaty", "stiff", "make him heavier", "hits have no punch", "the camera is annoying". |
| `hero-by-code` | Draws a pixel hero or foe as data and bakes all his moves in minutes. Use when they say "make my own character", "pixel hero", "change how he looks", and no picture is at hand. |
| `hero-from-pictures` | Turns two painted pictures, or one the person has, into a hero with 25 moves, painted or pixel. Use when they say "use my picture", "here is my character", "draw me a hero", and you can make images. |
| `look-and-light` | Gives a game one look, few colours, a painted room with depth and moving light, effects with a meaning. Use when they say "make it beautiful", "it looks boring", "art style", "lighting". |
| `menus-and-saves` | Makes title, pause, settings, health on the screen, own keys and a save that survives a crash. Use when somebody says "add a menu", "save the progress", "change the controls", "the text is too small". |
| `moves-and-animation` | Makes a new move from key poses, or mends a stiff or sliding one, and proves it on film. Use when they say "add an attack", "better animation", "the run looks wrong", "it feels floaty or stiff". |
| `play-and-look` | Plays the running game with real buttons, takes pictures and films, runs the tests, so you know instead of hope. Use when asked "does it work", "test it", "show me", and after every change of code. |
| `review-a-game` | Plays a game like a stranger and says honestly what is good, what stops people and what to mend first, with pictures. Use when they say "review my game", "is it fun", "playtest", "too hard", "what is missing". |
| `rooms-and-levels` | Draws rooms and levels as text, teaches one idea in four beats, and lets a bot prove the way. Use when they say "add a level", "next room", "make it longer", "too hard", "too easy", or ask for a map. |
| `ship-it` | Gets a game ready to give away or sell, with exports, a web page that was really played, credits, licences and store pictures. Use when they say "export", "put it on itch.io", "Steam page", "let my friends play it". |
| `sound-and-music` | Makes sound effects, blows with weight and a tune of the game's own, all by code. Use when somebody says "add music", "the hits sound weak", "sound for the coin", "it is so quiet", or before a game goes out. |
| `start-a-game` | Turns an idea into a small game that already plays, in the person's own colours and words. Use when they say "make me a game", "I have an idea for a game", "new project", or name a game they love. |
| `story-and-talk` | Gives a game a reason, people who talk, choices that are remembered, quests and endings. Use when somebody says "add a story", "an NPC that talks", "dialogue", "a quest", "different endings". |
| `three-d` | Starts a small 3D game of your own with a person who runs and jumps, a camera on an arm, gray boxes in metres and light. Use when they say "3D game", "third person", "low poly", "a world to walk in" or "add 3D models". |
<!-- end of skills -->

## Which app finds them where
Two folders reach them all: this one, and `.claude/skills/`, a copy made by a program. A new game gets both.

| App | Folder of the project | Where that is written | How we know (22 December 2026) |
|---|---|---|---|
| Codex | `.agents/skills` | [developers.openai.com](https://developers.openai.com/codex/skills) | tried: 0.179.0 lists them, also from a subfolder. It showed only the names, not the descriptions |
| Gemini CLI | `.agents/skills` | [geminicli.com](https://geminicli.com/docs/cli/skills/) | tried: 0.74.1 lists them once the folder is trusted |
| OpenCode | `.agents/skills`, `.claude/skills` | [opencode.ai](https://opencode.ai/docs/skills/) | tried: 1.19.6 finds both folders and shows each skill once |
| Claude Code | `.claude/skills` | [code.claude.com](https://code.claude.com/docs/en/skills) | page read, it never names `.agents`; `claude plugin validate .claude/skills` is content (2.1.355) |
| VS Code, Copilot | `.agents/skills`, `.claude/skills` | [docs.github.com](https://docs.github.com/en/copilot/concepts/customizations/agent-skills), [VS Code](https://code.visualstudio.com/docs/agents/reference/agent-skills-reference) | pages read. GitHub names both folders; VS Code promises only `.github/skills` for Copilot, which we do not fill |
| Zed | `.agents/skills` | [zed.dev](https://zed.dev/docs/ai/skills) | page read |
| Cline | `.claude/skills` | [docs.cline.bot](https://docs.cline.bot/customization/skills) | page read |
| Cursor | `.agents/skills`, `.claude/skills` | [cursor.com](https://cursor.com/docs/context/skills) | words of the page seen in a search only |
| Windsurf, now Devin Desktop | `.agents/skills` | [docs.devin.ai](https://docs.devin.ai/desktop/cascade/skills) | search only |
| Junie, Kilo Code, Roo Code, Amp, Antigravity | `.agents/skills` | [Junie](https://junie.jetbrains.com/docs/agent-skills.html), [Kilo](https://kilo.ai/docs/agent-behavior/skills), [Roo](https://docs.roocode.com/features/skills), [Amp](https://ampcode.com/news/agent-skills), [Antigravity](https://antigravity.google/docs/skills/) | search only |
| Ghost Code | none | | `AGENTS.md` names the skill of each job, in a game too |

"Tried" means: the app listed two made-up skills in an empty project. Nobody has clicked through the apps, and no model has worked with a skill in each of them. Whether an app that reads both folders shows a skill twice is known only for OpenCode.

## Add or change one
1. `.agents/skills/<name>/SKILL.md`, never the copy. The name alone must say the job: some apps show nothing else.
2. Form: front matter with `name` and `description` (what it makes, then "Use when ..." in words people type, at most 220 characters, no `: `). Then `# Title`, the result in one line, and four parts: `## Do this` (numbered steps with the exact calls), `## Good looks like` (3 to 6 facts one can see, hear or measure), `## Traps` (only real ones), `## Read more` (at most 4 sections, as `handbook read "36 §2"`). At most 4,000 characters. All descriptions together: 3,600.
3. Do every step yourself in a fresh game (`tools/studio.gd -- new`), and write down what you typed and saw.
4. `node design/source/make-skills.js <name>` copies it, renews the list above and says what is wrong. `node --test design/source/skills.test.js` must be green.
5. A new one: its name into the column Skill of `AGENTS.md`. A kind of game that has no use for it: `without` in its `starters/<kind>/starter.json`.

**What the check reads.** Everything in `` `...` `` and in ``` blocks: tools, ops, keys, commands, paths, classes, functions, names with `_`. Each must be in this tree. What the reader fills in or makes stands in `<...>`: `tests/test_<rule>.gd`. A remark in a block comes after two spaces and `#`. A name of the engine that no code of ours uses: look it up with `docs`, then add it to `ENGINE` in `design/source/check-skills.js`. It can not check whether a number is true or a step is wise. That is what step 3 is for.
