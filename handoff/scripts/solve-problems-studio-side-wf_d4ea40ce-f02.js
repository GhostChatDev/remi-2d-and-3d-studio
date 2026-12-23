export const meta = {
  name: 'solve-problems-studio-side',
  description: 'Solve all problems found on the studio side (too big for Ghost Code, red checks without a screen, new game beside a README, ready start game, tools without a screen, picture tools that lose files, true words), one agent at a time, then strict review and mending',
  phases: [{ title: 'Build' }, { title: 'Review' }, { title: 'Mend' }],
}
const S = '/tmp/claude-0/s/718680101925/scratchpad/bp'
const W = '/home/user/wt/road'
const BASE = `THE STUDIO is a blueprint repo that any AI coding agent uses to make original 2D and 3D Godot 4.7.2 games: handbook chapters, kits, shelf, own Godot tools (tools/godot: MCP server and shell command cli.mjs), tools/studio.gd (new, check, shelf, add), tools/pictures. The owner (no developer) said today: "Solve all problems and fix risks". The problems and the exact work stand in /home/user/wt/all/REMI-STUDIO-STAGE-2.md: read its head, "What I checked", and part (A) whole. You work ONLY in the worktree ${W} (branch bp/road, made from bp/all).
RULES. Read the repo's AGENTS.md first and only what it sends you to. Tests first: see each new test red, then green; never weaken, skip or delete a test or check. Typed GDScript; simple words in all texts; no new packages. One step, one commit, at most about 400 lines of code; each commit message ends with
Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Gj35KLE4hjeswQukc2YGRx
Never push, never stash, never touch another worktree (read them only), never .github. No names, looks or music of existing games. No outside code run, no paid calls. Limits: studio AGENTS.md under 6,000 characters, a game's AGENTS.md at most 3,000, tools/list of the MCP server at most 14,000.
MACHINE: 4 cores shared with a page builder and an engine build. Use nice -n 15; Godot runs, exports and suites over 20 s through flock ${S}/heavy.lock; own XDG_DATA_HOME=${S}/road/xdg; long runs in the background, in parallel parts where they do not disturb each other, never sleeping for them without need. Scratch ${S}/road/. Pictures with xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy. Tests: proof/run-tests.sh [words] in the repo; tools/godot: node --test --test-concurrency=2 tests/*.test.mjs; handbook: node design/source/make-contents.js, check-chapters.js, check-links.js, node --test design/source/<one>.test.js.
Say honestly what was not checked.`
phase('Build')
const one = await agent(`${BASE}

YOU ARE BUILDER 1. Build A1, A2, A3 and A4 completely, in that order, each with its red test first.
Extra to the plan: A1: also measure a shallow clone, and make sure "new", "check" and the handbook work from the small archive; the test stays quick. A2: look for more places than the listed eight. A4: make the template once for real in ${S}/road/template and act on it as Ghost Code would (CI=1, no xvfb-run in the PATH, only files from the folder): check, play by cli.mjs, change one number, check again; note seconds, files, size. Then make the template folder a git repo with ONE commit in ${S}/road/template (not pushed).
Leave the tree clean and all tests of what you touched green. Report at most 300 words: commits, numbers, what is not checked.`, { label: 'build:light and ready game', phase: 'Build' })
const two = await agent(`${BASE}

BUILDER 1 REPORTS:
${one}

YOU ARE BUILDER 2. First JOIN into bp/road (git merge --no-ff, one by one): bp/doors, bp/place, bp/skills. They were paused; read ${S}/PAUSED.md, and look with git status and git diff in /home/user/wt/place and /home/user/wt/skills at the few files left open there: take them over by hand where they are finished and good. bp/doors and bp/place merge clean; bp/skills conflicts in CONTENTS.md (made anew by make-contents.js), kit/stage, tests/test_starters.gd, starters/side-action, tools/studio.gd: keep the MEANING of both sides, bp/road's newest rules win where they truly disagree, no test lost from either side (compare the lists of test names before and after). Work through open findings in ${S}/gaps/review_doors.json that the doors mender had not finished (git log shows what is done).
Then build A5, A6 and A7 completely, red tests first. A7 also: AGENTS.md of the studio points to skills for each job within its limit; every command named in the skills is run once by a test or by you.
Last: the whole suite of what is touched, tools/godot, tools/pictures and the handbook green; the archive still under 40 MB. Tree clean. Report at most 350 words.`, { label: 'build:join and tools', phase: 'Build' })
const REVIEW = { type: 'object', required: ['ready', 'mark', 'tried', 'findings'], properties: { ready: { type: 'boolean' }, mark: { type: 'number' }, tried: { type: 'string' }, findings: { type: 'array', items: { type: 'object', required: ['severity', 'where', 'problem', 'proof'], properties: { severity: { type: 'string', enum: ['must', 'should'] }, where: { type: 'string' }, problem: { type: 'string' }, proof: { type: 'string' } } } } } }
const reports = `BUILDER 1:\n${one}\n\nBUILDER 2:\n${two}`
let last = reports, reviews = []
for (let r = 1; r <= 2; r++) {
  const review = await agent(`${BASE}

YOU ARE THE STRICT REVIEWER, round ${r}. Do not change ${W}; clone it to ${S}/road/review${r}. REPORTS:
${last}
Be Ghost Code (limits in the plan's list "What I checked"): unpack only the archive, no screen, CI=1, no Pillow at first; make a game, change it, check it, make a hero from a drawing you make by code with hero.py order and cut, see what comes next, what would be lost. Then check: does every test really go red when the mend is taken out (try the most important five); was a test or check weakened or lost in the join (compare with bp/all, bp/doors, bp/place, bp/skills); does our own strict machine stay strict; are the words true; is any A1 to A7 point missing. At most 12 findings with proof, worst first; mark 0 to 10; ready only without a "must".`, { label: `review:${r}`, phase: 'Review', schema: REVIEW })
  if (!review) break
  reviews.push(review)
  if (review.ready && review.mark >= 9 || !review.findings.length) break
  last = await agent(`${BASE}

YOU ARE THE MENDER, round ${r}. REPORTS:
${reports}
FINDINGS:
${JSON.stringify(review)}
Check each, mend all real ones, red tests first, say with proof where one is not real. All touched suites green, tree clean. Report at most 300 words.`, { label: `mend:${r}`, phase: 'Mend' })
}
return { one, two, reviews, last }