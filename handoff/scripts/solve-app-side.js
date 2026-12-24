export const meta = {
  name: 'solve-problems-app-side',
  description: 'Solve the problems found on the Ghost Chat side: Ghost Code knows a studio game, own drawing as the hero, play links, eyes in the sandbox, tunes saved; one agent at a time, each change small and tested, then strict review and mending',
  phases: [{ title: 'Build' }, { title: 'Review' }, { title: 'Mend' }],
}
const S = '/tmp/claude-0/s/718680101925/scratchpad/bp'
const W = '/home/user/wt/app'
const BASE = `THE APP: GhostChatDev/ghost-chat (Next.js, TypeScript). Its AGENTS.md rules hold for you: at most 400 lines of code a change, tests first, never .github, never weaken a test, money changes alone. The owner (no developer) said today: "Solve all problems and fix risks". The problems and the exact work stand in /home/user/wt/all/REMI-STUDIO-STAGE-2.md, head, "What I checked" and part (B); line numbers there are of commit 709d238, main has moved since: find things by name.
You work ONLY in the worktree ${W}, branch claude/sweet-tu-0a1524-5ff590, begun from the newest origin/main. One item of the plan = one commit (complete and green alone), in the order given to you, so that each can become a pull request of its own later. Commit messages in plain words, ending with
Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Gj35KLE4hjeswQukc2YGRx
Never push, open no pull request, never stash. No real model, picture, sandbox or money calls, no secrets opened, no dev server on a public port. For every other person of the app all stays as it is today, letter for letter, except what the plan names. Security first where a person's file, a path, a workflow text or a server is touched.
MACHINE: 4 cores shared: nice -n 15; the whole test suite and npm ci through flock ${S}/heavy.lock; while building run only the tests that reach your change (npm run test:affected), the whole suite and npx tsc --noEmit once at the end; compare failures with untouched main before you call one your own. Scratch ${S}/appfix/. The studio repo is at /home/user/wt/road (read only) if you need a real game of the studio.
Say honestly what was not checked.`
phase('Build')
const one = await agent(`${BASE}\n\nYOU ARE BUILDER 1. Set the worktree up (npm ci), note which tests fail on untouched main. Then build B2, B1 and B6 completely, each with its red test first. Report at most 300 words: commits with code line counts, real test numbers, what is not checked.`, { label: 'build:drawing, studio game, tunes', phase: 'Build' })
const two = await agent(`${BASE}\n\nBUILDER 1 REPORTS:\n${one}\n\nYOU ARE BUILDER 2. Build B3, B4 and B5 completely, each with its red test first. B3 and B4: really export a game (make one with the studio, Godot 4.7.2 is on this machine) and open what comes out in Chromium through the app's own preview server: it must run for a person, not stop, no driver inside. B5: code and tests with safe ways out; the real sandbox try stays "not checked". Report at most 300 words.`, { label: 'build:links and eyes', phase: 'Build' })
const REVIEW = { type: 'object', required: ['ready', 'mark', 'findings'], properties: { ready: { type: 'boolean' }, mark: { type: 'number' }, findings: { type: 'array', items: { type: 'object', required: ['severity', 'where', 'problem', 'proof'], properties: { severity: { type: 'string', enum: ['must', 'should'] }, where: { type: 'string' }, problem: { type: 'string' }, proof: { type: 'string' } } } } } }
let last = `BUILDER 1:\n${one}\n\nBUILDER 2:\n${two}`
const reports = last, reviews = []
for (let r = 1; r <= 2; r++) {
  const review = await agent(`${BASE}\n\nYOU ARE THE STRICT REVIEWER, round ${r}. Change nothing in ${W} (work in a clone under ${S}/appfix/review${r}). REPORTS:\n${last}\nCheck each commit against its item: behaviour, a test that goes red when the mend is taken out, line limit, green alone. Attack it: paths with .. or links, a text named .png, huge pictures, a photo that ends in the repository or a log, a hostile repository that pretends to be a studio game to get its words into the prompt or a command run, the preview server giving out secrets, the published workflow with odd file names, holds and refunds of pictures, agents that must not get playtest, web games changed by accident. At most 12 findings with proof, worst first; mark 0 to 10; ready only without a "must".`, { label: `review:${r}`, phase: 'Review', schema: REVIEW })
  if (!review) break
  reviews.push(review)
  if (review.ready && review.mark >= 9 || !review.findings.length) break
  last = await agent(`${BASE}\n\nYOU ARE THE MENDER, round ${r}. REPORTS:\n${reports}\nFINDINGS:\n${JSON.stringify(review)}\nCheck each, mend all real ones, red tests first, in small commits named after the item; say with proof where one is not real. Whole suite and type check at the end with real numbers. Report at most 300 words.`, { label: `mend:${r}`, phase: 'Mend' })
}
return { one, two, reviews, last }
