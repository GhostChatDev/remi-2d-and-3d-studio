export const meta = {
  name: 'remi-send-to-ghost-code',
  description: 'One tap in Remi makes the repository and puts the whole game in it as one commit, checked file by file; switched off by default; judged and mended',
  phases: [
    { title: 'Save', detail: 'whole-game save in one commit, and the check that nothing is left out' },
    { title: 'Route', detail: 'server route: common part from Remi home, sums, repository, save' },
    { title: 'Remi', detail: 'list of sums at build time, the button and the hand-over' },
    { title: 'Card', detail: 'the card in Ghost Chat, then Ghost Code with that repository and only the wish' },
    { title: 'Judge', detail: 'one attacker, one person' },
    { title: 'Mend' },
    { title: 'Second look' },
  ],
}
const S = '/tmp/claude-0/s/718680101925/scratchpad'
const COMMON = `
You work for the owner of Ghost Chat and Remi Studio (not a developer: every word a person reads is short, plain, no long dashes, no jargon).
THE JOB: one tap "Send to Ghost Code" in Remi Studio makes a new repository on the person's own GitHub, puts the WHOLE game in it by code (no AI, no credits), and opens Ghost Code with that repository picked and only the person's big wish in the message box. Nothing is sent to an AI and nothing is paid before the person taps Send there.
Read ${S}/ai/job4.md first: it holds what was measured, the owner's own words and what is decided. Keep to it; if something there turns out wrong when tried, do the better thing and say so.
Places:
- Ghost Chat: worktree /home/user/wt/gc (local branch, newest main plus four safety fixes for Remi's order). Its AGENTS.md rules hold: at most 400 changed lines of code per part (tests and docs do not count), tests first (red before, green after, red again when the fix is taken out), nothing under .github/, never weaken, skip or delete a test.
- Remi: worktree /home/user/wt/r3 (local branch remi-send). Page code is ES5 in web/remi/page, Node tests in web/remi/tests/*.test.js, browser parts in web/remi/tests/browser.cjs. A built page to try with lies in ${S}/ai/page, its work folder in ${S}/ai/work; copy it to a folder of your own below ${S}/send before you change it. web/remi/tools/build.js --page builds only the page.
- Do NOT touch /home/user/wt/r1, /home/user/wt/r2, /home/user/ghost-chat: others work there. Scratch only below ${S}/send.
Hard rules: commit locally in small commits, never push, never open a pull request, never merge. No paid call of any kind, no real GitHub repository is made and no real token is used: a pretend GitHub on this computer stands in. Nobody's private data in files. No model names in commits. End each commit message with these two lines:
Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Gj35KLE4hjeswQukc2YGRx
PR_LIMITS, ASSET_TYPES, FILE_ASSET_TYPES and the normal commit stay as they are. Everything new is behind one switch that is off by default; with the switch off every page and answer is byte for byte as before.
The machine is shared by three jobs: run parts of tests side by side but at most 3 processes, commands under about a minute where possible, stop only processes you started yourself. Run every test your change can reach (npm run test:affected in Ghost Chat, not the whole suite; the whole suite is run later by somebody else) and npx tsc --noEmit. Report real numbers; "not checked" when not checked.`
const DONE = { type: 'object', properties: {
  summary: { type: 'string' }, files: { type: 'array', items: { type: 'string' } }, commits: { type: 'array', items: { type: 'string' } },
  linesOfCode: { type: 'string', description: 'changed lines of code per part, tests and docs not counted' }, tests: { type: 'string' },
  contract: { type: 'string', description: 'exact names, shapes and errors the next builder needs' }, weak: { type: 'array', items: { type: 'string' } } },
  required: ['summary', 'files', 'commits', 'linesOfCode', 'tests', 'contract', 'weak'] }
const VERDICT = { type: 'object', properties: { mark: { type: 'number' }, summary: { type: 'string' },
  faults: { type: 'array', items: { type: 'object', properties: { title: { type: 'string' }, weight: { type: 'string', enum: ['must', 'should', 'nice'] }, how: { type: 'string', description: 'how it was shown, exact steps' }, where: { type: 'string' }, fix: { type: 'string' } }, required: ['title', 'weight', 'how', 'where', 'fix'] } },
  good: { type: 'array', items: { type: 'string' } }, notChecked: { type: 'array', items: { type: 'string' } } }, required: ['mark', 'summary', 'faults', 'good', 'notChecked'] }

phase('Save')
const save = await agent(`${COMMON}
YOUR PART (A), Ghost Chat only: lib/github/whole-save.ts and what it needs. A function that takes a Github client, a repository that was just made (full name, branch), a commit message and a list of files {path, bytes, executable}, and saves them as ONE commit on top of the repository's first commit.
- Any type of file as bytes: sounds, fonts, 3D models, .res, .zip, .icns. Nothing is cut, turned into text or changed (line endings, UTF-8). Own limits for this save, stated in one place (count, one file, all together), generous for a game (860 files, 26 MB today; think of 3D models), below GitHub's own (100 MB a file).
- Build one git pack in code (blobs, trees, commit; look at what lib already has: lib/code/git-agent.ts, lib/github/zip.ts, gitBlobSha) and send it once by smart HTTP git-receive-pack to github.com with the person's token. The token stays inside lib/github/client.ts as today: never in an address, an error, a log. Fixed host, no redirects followed with the token. The branch moves only if it still stands at the commit seen before; a refused or cut answer is told apart from done, and an unclear end is settled by looking, not by sending again blindly.
- The author is the person's no-reply address (noreplyAuthor). Paths go through cleanPath; two paths that differ only in case, or a file that is also a folder, are refused with a plain reason. No .git and no .github/workflows.
- The check that nothing was left out: before sending, the list path + git name + mode + size. After, read GitHub's own tree of the branch's commit (recursive; truncated = read folder by folder) and compare both ways. Missing, extra or different = not done, with the names. Only a full match is done.
- Also measure once the other way (git trees with inline text plus blobs) by counting its requests, so the choice stands on numbers; do not build it.
Tests with REAL git: a small server on 127.0.0.1 around git http-backend (or git receive-pack --stateless-rpc) with a bare repository, plus a pretend API for tree reading out of that same bare repository; git fsck --strict must be clean and a clone must equal the files byte by byte, executable bits too. Cases: the whole real game (make one from ${S}/ai/page/project/*.zip), a 3D model, a font, an empty file, names with spaces and accents, a branch that moved meanwhile, a cut line, a refusal in the report-status, a file dropped on purpose (the check must catch it), a token that must not show anywhere. How a test reaches the pretend host must not open a way in the live code. Commit.`, { label: 'whole save in one commit', phase: 'Save', schema: DONE })

phase('Remi')
const remi = await agent(`${COMMON}
YOUR PART (D), Remi only (/home/user/wt/r3). Write web/remi/SEND.md first: the contract of the messages, short and exact, in the way of web/remi/ASK.md and page/ghost.js.
- Ghost Chat's hello {type:'ghostchat:remi', agents, ...} gets send:true when it offers this. Without it all stays as it is today.
- remi:send {type, id, agent, name, wish, build, kind, files} after a tap of the person: files = made.files of page/share.js project() (only what differs from the fixed parts, bytes as Uint8Array), wish = the big wish only (at most 4,000 letters, may be empty), build = the id from the new project/list.json. Answers {type:'ghostchat:remi-send', id, step?|ok, repo?, error?}: steps so that Remi can say what is going on, errors sign_in, github (not connected), stopped, renewed (another build), too_big, bad_request, failed. While Ghost Chat's own card waits for the person, no clock runs out in Remi.
- web/remi/tools/build.js writes project/list.json: build id; per part its size and sha256; per kind the full list of files of the finished project with path, size, git blob name and mode as they are in the parts (before the person's files are laid on top), so that a server can check each byte. Executable bits: see what tools/studio.gd makes and what the zips keep; a script that must be executable has to be so in the repository. Small and quick to make.
- page/share.js: the project as {files, build, kind} for sending, sharing the code with project(); nothing twice.
- The button. In the box "Build" (page/builder.js), where today a wish for a big thing is built "with Ghost Gamer" by copying an order, the first button becomes "Send to Ghost Code" when it is offered, with one line below: it makes a repository on your GitHub with the whole game in it, costs nothing, and you see the price before anything is built. One tap; the rest happens in Ghost Chat's card. The order way stays reachable as the smaller choice (for somebody who has a repository) and is the only one when it is not offered. Also reachable without any wish (from the place where the Godot project is offered, "Keep").
- After ok the game remembers its repository (with the game on the shelf, not in remi.json that others get by link). The next tap says "Open in Ghost Code" with the repository's name and sends {type:'remi:open', id, agent, repo, wish}: never a second repository, never an overwrite; and an honest line that later changes in Remi are not in the repository yet, with "Send as a new repository" as the small choice. A copied game does not inherit it.
- Measure made.files: bytes as sent, for all three kinds, with painted moves, own sounds. If it can pass 3.5 MB, say how it is packed (one zip by Remi.zip) so that it fits a request of 4.5 MB, and what is said when it does not.
Node tests for contract, list and button; one browser part "send" on desk and phone with a pretend Ghost Chat around the frame, as the part "ask" does it. The finished list must equal, file by file, what project() gives as zip, for all three kinds. Look at your pictures. Commit.`, { label: 'Remi side', phase: 'Remi', schema: DONE })

phase('Route')
const route = await agent(`${COMMON}
Part A is built: ${JSON.stringify(save)}
Remi's side is built: ${JSON.stringify(remi)} (contract /home/user/wt/r3/web/remi/SEND.md)
YOUR PART (B), Ghost Chat: the server side. A route (for example app/api/remi/send/route.ts) and lib/remi/whole-game.ts.
- Signed in, only from this site's own page (as app/api/github/repos/new/route.ts), rate limit, the same daily number for new repositories (one shared count, 20 a day), the switch on, the GitHub login the card named.
- The body: the person's part (as Remi packs it), kind, build id, name, private. Everything in it is a stranger's: count, sizes, unpacking limits (no zip bomb), paths by cleanPath AND only where a game of Remi has files of its own (never .git, .github, .claude, AGENTS.md or other files that tell an agent or a machine what to do, unless Remi's own maker writes them there: look at what made.files really holds and allow just that).
- The common part comes from REMI_ORIGIN only (fixed address, no redirects, time and size limits), checked against project/list.json by size and sha256, and each file by its git name; another build id = renewed. Joined exactly as Remi.zip.join and lay do. Nothing is made on GitHub before all of it is complete and checked. May be kept in memory between requests if small and safe.
- Then makeRepo, then the whole save. If the save fails after the repository was made: say so honestly, and a second tap goes on with the same repository (only if it is still as GitHub made it: one first commit; proven by looking, and by something signed by the server or stored, not by the browser's word) instead of making a second. Never delete a repository.
- maxDuration that fits; measure memory and time with the real 19 MB of parts and the pretend GitHub.
- The answer: repository, commit, number of files and bytes that were read back. Errors as short codes with plain words in a strings file.
Tests as in part A's way, with a pretend Remi home on 127.0.0.1 and the real git server. Attack cases included. Commit.`, { label: 'server route', phase: 'Route', schema: DONE })

phase('Card')
const card = await agent(`${COMMON}
Built so far: A ${JSON.stringify(save)}
B ${JSON.stringify(route)}
D ${JSON.stringify(remi)}
YOUR PART (C), Ghost Chat: lib/remi/bridge.ts, components/remi/ and the way into /code.
- remiMessage learns remi:send and remi:open (exact origin, window, shape, sizes; bytes really bytes), only after a tap (userActivation, as the safety fixes do it), only with the switch on; the hello says send:true then. Without the switch all is as before.
- The card on Ghost Chat's own page, over the frame, in Ghost Chat's own look (DESIGN.md, the components NewRepo uses): name (already filled from the game, checked by repoNameOf), private already chosen, "Make it", "Not now". One line: the whole game, how many files, on your GitHub as <login>, costs nothing. While it works: what is happening in plain words; a second tap does nothing. Signed out or GitHub not connected: the ways that exist already, and the game is not lost on the way back (it stays in Remi; the next tap goes on). Errors say what to do. A repository that was made but not filled: "Go on" with the same one.
- When done: /code opens with this repository picked (see how NewRepo.tsx and the picker choose one) and the agent of the order and ONLY the wish in the box, nothing sent. An empty wish: the box is empty, the repository picked. remi:open does the same without making anything; a repository that is gone or not the person's says so.
- Keep it reachable by keyboard and screen reader, 390 wide phone, light and dark, 44 px taps, all languages rules the repository has for strings.
- docs: the switch, how to try it.
If C needs more than 400 lines of code, cut it into two whole parts, each its own commit. Browser tests in the way the repository has them, with a pretend Remi frame.
Then the whole way once, for real, on this computer: Remi's built page in Ghost Chat's page, the pretend GitHub, tap, card, Make it, /code open; clone the repository and check with Godot headless (see /home/user/wt/r3 for how the tools find Godot) that the game opens and its own tests pass. Film it with Playwright into ${S}/send/deliver (one short film phone, one desk, a few pictures). Look at them. Commit.`, { label: 'card and the whole way', phase: 'Card', schema: DONE })

phase('Judge')
const built = `A ${JSON.stringify(save)}\nB ${JSON.stringify(route)}\nC ${JSON.stringify(card)}\nD ${JSON.stringify(remi)}`
const judges = await parallel([
  () => agent(`${COMMON}
You are a strict judge, an attacker. You built none of it and change no file of the two worktrees. Built: ${built}
Try to break it for real, with your own scripts: lose a file without it being noticed; get a half save called done; make two repositories with one tap, two tabs, a reload, a cut line; overwrite anything that is there; make the browser's or Remi's word trusted where the server has to look; send to a repository of somebody else; leak the token (errors, logs, addresses, redirects); zip bombs, paths, case twins, agent files (AGENTS.md, .claude, .github) smuggled in by a shared game; a frame that posts without a tap; something paid without a tap on Send; the switch off but not all off; memory and time on the server; the 400 line rule per part and honest tests (take the fix out, is the test red?). Mark 0 to 10; every fault with exact proof.`, { label: 'judge: attacker', phase: 'Judge', schema: VERDICT }),
  () => agent(`${COMMON}
You are a strict judge, a person of 14 who has made a first game in Remi and wants "a story and a second level". You know no code. You built none of it and change no file of the two worktrees. Built: ${built}
Start it as the last builder did and use it on a 390 wide phone and on a desk, light and dark, with pictures you really look at: is it clear what happens, is it one tap as promised, what does a repository mean to you, what do you see while it works, what if GitHub is not connected, what if you tap Not now, tap twice, come back the next day, change the game in Remi afterwards and tap again? Is every sentence short and true? Count the taps and seconds from the wish to Ghost Code ready to Send, and say where one can go. Then open the made repository like a game maker: does the game start, do its tests pass, does the README help the next agent? Mark 0 to 10; every fault with exact proof.`, { label: 'judge: person', phase: 'Judge', schema: VERDICT }),
])
phase('Mend')
const mend = await agent(`${COMMON}
Built: ${built}
Two judges found: ${JSON.stringify(judges)}
Mend every must and should, and the nice ones that are cheap. A test for each, red before. A fault you do not agree with: say why, with proof. Keep the parts at or below 400 lines of code each; if a mend goes over, make it a part of its own. Then the affected tests of both worktrees, tsc, the browser part "send", and the whole way once more. Films and pictures anew into ${S}/send/deliver if something seen has changed. Commit.`, { label: 'mend', phase: 'Mend', schema: DONE })
phase('Second look')
const again = await agent(`${COMMON}
You are a fresh strict judge and change no file of the two worktrees. Two judges found ${JSON.stringify(judges)} and the builder says ${JSON.stringify(mend)}. Check each must and should yourself, by running it, not by reading the report. Then look for what the mends broke, and try the whole way once on phone and desk. Mark 0 to 10; every fault with exact proof.`, { label: 'second judge', phase: 'Second look', schema: VERDICT })
let last = null
if (again && again.faults.some(f => f.weight !== 'nice')) last = await agent(`${COMMON}
The second judge found: ${JSON.stringify(again)}. Mend every must and should, a test for each, red before. Then affected tests, tsc, the browser part "send" and the whole way once more. Commit.`, { label: 'mend 2', phase: 'Second look', schema: DONE })
return { save, remi, route, card, judges, mend, again, last }