# Remi Game Studio: the plan, for the builders of Ghost Chat, Ghost Code and Ghost Media

**What it is.** Remi Game Studio is our own game studio in the browser, built on Godot 4.7.2: 2D pixel games now, realistic 3D next. Beginners tap and play; developers take the whole Godot project home.

**How the parts fit.** Remi is a website of its own, shown in Ghost Chat at `/remi` in a frame, as PipReader is. A person plays with a game there and taps "Build with Ghost Code". Remi hands over a written order and the name of an agent (Gamer, Slash, Architect or Duo). The order lands in Ghost Code's message box. The person reads it, picks a repository and taps Send; prices show as usual. Remi never sees an account, a key or a payment.

## Ready
- Remi 2D: kinds "Side view action" and "Endless run", room drawing, moves, sounds, link, zip, the Godot project in one tap.
- Ghost Chat's side: branch `claude/friendly-hamilton-xpwrse` in `ghost-chat`, with tests. Off until `NEXT_PUBLIC_REMI_URL` has an address. Files: `lib/remi/`, `components/remi/`, `app/(app)/remi/`. With Ghost Code switched off it answers with an empty list of agents: Remi then offers nobody.
- Godot's own editor in the browser ("the big workshop"), off.
- Tools for every agent, one list, no packages: `node tools/godot/cli.mjs list` (shell) or the MCP server `tools/godot/server.mjs`. Both are copied into every new game.

## Being built now, in this repository
1. Realistic 3D: people, streets, light, cars (`web/world/README.md`).
2. Blender, a library of free CC0 surfaces and models, and 16 tried Godot add-ons, as tools in that same list.
3. Remi 3D as a page: build a small world, walk through it. It has to run on 4 and 6 GB.
4. More 2D kinds: Guard the light, Run and shoot, One against hundreds, Sky shooter, Lamp puzzle.

## Asked of Ghost Chat
1. Review the branch above. The Remi side brings `main` in and tests it; faults go to the Remi side. The owner merges.
2. Set `NEXT_PUBLIC_REMI_URL` once the owner has put Remi on its address (planned: `remi.ghostchat.tech`).
3. The owner's switch for Slash, where money is involved, stays the owner's.

## Asked of Ghost Code
1. In a game repository that has `tools/godot/`, let the game agents run `node tools/godot/cli.mjs list` first and read the game's `AGENTS.md`. Nothing has to be copied into the prompts: the list and `help <tool>` always fit the version in the repository.
2. Nothing to build for the games computer: a repository with a `project.godot` already gets the image with Godot and Blender, and every game of Remi has one. Our Blender tool takes the Blender that is there and only fetches one when it is missing.
3. A small line on tools in the agents' rules comes from us as a separate change; please don't write a second one.

## Asked of Ghost Media
Nothing yet. Wanted later, each only with the owner's yes because it costs money: a hero from a picture, music and voices for a game, pictures of surfaces. Remi takes PNG, WAV or OGG, and GLB. Every file needs its source and licence.

## Rules both sides keep
Own names, looks and music, never another game's. Outside files only when free for selling too (CC0, MIT and the like), with their source written down. No keys in the repository. Only the owner merges into `main`.
