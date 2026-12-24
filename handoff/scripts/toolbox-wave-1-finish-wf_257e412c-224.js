export const meta = {
  name: 'toolbox-wave-1-finish',
  description: 'Finish the six packages that a usage limit cut off (tool doors, pixel ground, explosions and machines, painted worlds, real sound, skills), then review and mend each until a strict reviewer gives at least 9 of 10 (two rounds at most)',
  phases: [{ title: 'Finish' }, { title: 'Review' }, { title: 'Mend' }],
}
const S = '/tmp/claude-0/s/718680101925/scratchpad/bp'
const G = S + '/gaps'
const T = '/root/.claude/projects/-home-user-ghost-chat/e6e89fd4-1e41-5e17-9319-b759890aface/subagents/workflows'
const COMMON = (k) => `The repo is a blueprint studio for making original 2D and 3D games in Godot 4.7 with the feel of the great ones; any AI coding agent uses it. The owner is no developer; their words: "you should install all tools on godot mcp, skills, art, all tools we need to make 3d and 2d games feel like dust an elysian tail, tekken 8, dead cell, megaman zero 4, contra, metal slug", "Dont stop until it feels 10", "build the tools, all tools need to make games 10/10". No whole games: tools, kits, art, benches.
YOUR WORKTREE: /home/user/wt/${k}, branch bp/${k}. Work only there. Never push, merge, stash, or touch another worktree. Scratch: ${S}/${k}/ with your own XDG_DATA_HOME.
READ FIRST: ${G}/PLAN.md section 2 (common rules, all of them hold) and section 10 (changes), the contract named below, section 6 for outside material; AGENTS.md; proof/arcade/CONTRACT.md (rules, and "Shapes that several parts share"); CONTENTS.md only by grep. If ${S}/${k}/NOTES-FROM-THE-COORDINATOR.md exists, read it too.
LICENCES are a hard gate: only what section 6 names, at the pinned commit, data only, licence file copied byte for byte. Never run outside code. The network allows mainly github.com, raw.githubusercontent.com, codeload.github.com.
THE MACHINE is shared by eight agents on 4 cores, 30 GB of disk for all: everything under nice -n 15; every run longer than 20 s goes through "flock ${S}/heavy.lock"; never the whole suite; stop only processes you started; remove your own large scratch files when done. Tests of yours under 60 s each.
BEAUTY counts as much as tests: look at (or measure the sound of) your own results large, name what is ugly, make it better, look again. Compare with what a player who loves these games expects, not with what was there before.
Typed GDScript, plain words, no em dashes, no names, looks or tunes of existing games. No model names in files or commits. Commit OFTEN, in steps of at most 400 lines of our own code, each green alone: work may be cut off at any time and only commits are safe. Trailer:

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Gj35KLE4hjeswQukc2YGRx
`
const TAKE = (t) => `THE ONE BEFORE YOU WAS CUT OFF in the middle by a usage limit. Take over: git log bp/all.., git status and git diff in the worktree (uncommitted changes are theirs: finish and commit what is good), the scratch folder, and the end of their transcript ${T}/${t} (one JSON object a line; read only the last 60 lines or so, cut to the texts, with a short python script). Don't do again what is done.`
const PARTS = [
  { k: 'doors', what: `STEP 0 of PLAN.md section 3 (shelf doors) with three extra parts: the Godot tools use the real shelf; a judge of ugly pictures (look judge); one command that says whether everything is ready (studio ready).`,
    job: `${TAKE('wf_f2dbe685-a8c/agent-abbb8397aaff489e0.jsonl')} You are the mender. The builder's report: ${G}/build_doors.json. The reviewer's findings: ${G}/review_doors.json. Mend every real one.` },
  { k: 'ground', what: `CONTRACT 6 "ground" of PLAN.md: slopes and unrepeated pixel ground, lamps, words to a place.`,
    job: `${TAKE('wf_f2dbe685-a8c/agent-a38da25a2539303ea.jsonl')} You are the mender. The builder's report: ${G}/build_ground.json. The reviewer's findings: ${G}/review_ground.json (mark 6.5: ground 8, rooms 6.5, lamps 3). Mend every real one, the light of the lamps first.` },
  { k: 'bang', what: `CONTRACT 3 "bang" of PLAN.md: kits bang and mech, explosions and machines.`,
    job: `${TAKE('wf_f2dbe685-a8c/agent-af21da57758cf86ce.jsonl')} You are the mender. The builder's report: ${G}/build_bang.json. The reviewer's findings: ${G}/review_bang.json. Mend every real one.` },
  { k: 'place', what: `CONTRACT 1 "place" of PLAN.md: tools/pictures/place.py, a painted world from a few pictures. There is no picture maker here: say clearly that no real AI picture was tried.`,
    job: `${TAKE('wf_185e62d3-287/agent-a19e556b383d0fa9b.jsonl')} You are the builder and were nearly done: finish, run the tests, bring ${S}/place/handover.md up to date. What the coordinator sees in tests/place/look.jpg: beautiful light and trees; weak: the same willow, fence, ring stone and cloud come back within one screen or two, the earth below the grass is one dark band, and the step in the ground at the middle is a straight cut. Mend these three.` },
  { k: 'band', what: `CONTRACT 7 "sound" of PLAN.md: a real band, real air, voices. The branch is called "band" because an old folder "sound" exists. Nobody here can hear, so measure all a listener would complain about (tuning, clicks, loop seams, level jumps, mud below 250 Hz, harsh 2 to 5 kHz, dead endings, equal loudness and timing). Two tunes with a theme that one can hum.`,
    job: `${TAKE('wf_185e62d3-287/agent-a0433399e509714c0.jsonl')} You are the builder: finish the package, with the three mp3 files for the owner in ${S}/band/hear/ (both tunes, and a sound board of one minute), and ${S}/band/handover.md.` },
  { k: 'skills', what: `THE SKILLS: ${S}/skills/CONTRACT.md. 18 short job files (.agents/skills) for any coding agent, with checks.`,
    job: `${TAKE('wf_21527795-263/agent-adc1145eb8b6bbea0.jsonl')} You are the mender. Three fresh agents tried the skills: ${S}/skills/res_try_a.md, res_try_b.md, res_try_c.md; writers' reports: res_write_art.md, res_write_play.md, res_write_kinds.md there. Check each stumble; mend the real ones in the skills, AGENTS.md, handbook, and in tools or kits when the fault is there. Then read all 18 as one voice, run make-skills.js, make-contents.js if a chapter changed, the tests of design/source, tools/godot/tests/handbook*, test_studio, test_starters.` },
]
const REVIEW = { type: 'object', required: ['ready', 'mark', 'ran', 'beauty', 'findings'], properties: {
  ready: { type: 'boolean' }, mark: { type: 'number', description: '0-10 beside the games the owner named; 9 means a player who loves them would not notice a difference in quality of this one thing (for a pure tool: an agent would not wish for a better one)' }, ran: { type: 'string' }, beauty: { type: 'string', description: 'what you saw or measured in which file, and why this mark' },
  findings: { type: 'array', items: { type: 'object', required: ['severity', 'where', 'problem', 'proof'], properties: { severity: { type: 'string', enum: ['must', 'should'] }, where: { type: 'string' }, problem: { type: 'string' }, proof: { type: 'string' } } } } } }
return await parallel(PARTS.map(p => async () => {
  const first = await agent(`${COMMON(p.k)}\nTHE PACKAGE: ${p.what}\n\n${p.job}\nTests first, tree clean at the end, ${S}/${p.k}/handover.md up to date. Report in at most 400 words: what is there or changed, tests seen, numbers, paths of pictures and sounds, what is still weak, not checked, and which findings you did not mend and why.`, { label: `finish:${p.k}`, phase: 'Finish' })
  if (!first) return { part: p.k, failed: 'finish' }
  const rounds = []
  let last = first
  for (let n = 1; n <= 2; n++) {
    const review = await agent(`You are the strict reviewer of one package. ${COMMON(p.k)}\nTHE PACKAGE: ${p.what}\n\nTHE LAST REPORT:\n${last}\n${rounds.length ? `\nTHE FINDINGS OF THE ROUND BEFORE (check that each is truly mended, then look for what is now the weakest thing):\n${JSON.stringify(rounds[rounds.length - 1].review.findings)}\n` : `\nOLDER FINDINGS, if the file exists: ${G}/review_${p.k}.json. Check that each is truly mended.\n`}\nDon't change the worktree: work in a clone under ${S}/${p.k}review/. Check the claims yourself: read the code, run its tests, break the important things on purpose to see a test go red, use it as a newcomer with only the words of the hand-over, make NEW results with other data than the builder's and look at them large (for sound: measure them, and look at pictures of loudness, pitch and spectrum). Check licences and byte equality of outside files, sizes, limits, commit sizes, that no copied outside code is inside. Mark honestly like an art director who has seen the best games, no politeness, no fixed step up from round to round. Only real findings with proof, the worst first, at most 10; "must" is what would hurt a user or keeps the mark under 9.`, { label: `review:${p.k}:${n}`, phase: 'Review', schema: REVIEW })
    if (!review) break
    log(`${p.k}, round ${n}: mark ${review.mark}, ${review.findings.length} findings`)
    rounds.push({ review })
    if (!review.findings.length || (review.ready && review.mark >= 9)) break
    const mended = await agent(`${COMMON(p.k)}\nTHE PACKAGE: ${p.what}\n\nYou are the mender, round ${n}. The last report:\n${last}\n\nThe reviewer's mark and findings:\n${JSON.stringify(review)}\n\nCheck each one; mend all real ones (tests first, small commits), beauty faults too: look, change, look again, and ask what would make this one thing a 9. Say which you did not mend and why. Tree clean at the end, ${S}/${p.k}/handover.md up to date. Report in at most 350 words: what changed, tests seen, paths of pictures and sounds, what is still weak or not checked.`, { label: `mend:${p.k}:${n}`, phase: 'Mend' })
    if (!mended) break
    rounds[rounds.length - 1].mended = mended
    last = mended
  }
  return { part: p.k, first, rounds }
}))