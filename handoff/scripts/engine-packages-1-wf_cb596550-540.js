export const meta = {
  name: 'engine-packages-1',
  description: 'Two packages out of the engine source: light (true colours, 2D glow, marks on the ground) and even (smooth motion on every screen, feet on stairs, springs): built, then strictly reviewed and mended, two rounds at most',
  phases: [{ title: 'Build' }, { title: 'Review' }, { title: 'Mend' }],
}
const S = '/tmp/claude-0/s/718680101925/scratchpad/bp'
const P = S + '/sources/PLAN.md'
const COMMON = (k) => `The repo is a blueprint studio for making original 2D and 3D games in Godot 4.7.2 (Compatibility renderer) with the feel of the great ones; any AI coding agent uses it. The owner is no developer; their words: "read godot too. My repo thats forked. Get their codes study it and implement on our repo", "Build the tools, all tools need to make games 10/10", "Dont stop until it feels 10". No whole games: tools, kits, art, benches.
YOUR WORKTREE: /home/user/wt/${k}, branch bp/${k}. Work only there. Never push, merge, stash, or touch another worktree. Scratch: ${S}/${k}/ with your own XDG_DATA_HOME (${S}/${k}/xdg).
READ FIRST: ${P}: sections 1, 2 and the contract "${k}" in section 3, and the studies beside it that it names; ${S}/gaps/PLAN.md section 2 (common rules, all of them hold); AGENTS.md; proof/arcade/CONTRACT.md; CONTENTS.md only by grep. Sources of the engine: /home/user/ghostchatdev/godot-4.7.2 (what we use) and /home/user/ghostchatdev/godot (the owner's fork, 4.9-dev), other projects in ${S}/outside: read only, never run anything of them. Ported code keeps its notice in a THIRD-PARTY file beside it.
THE MACHINE is shared by many agents on 4 cores, 28 GB of disk for all: everything under nice -n 15; every run longer than 20 s through "flock ${S}/heavy.lock"; never the whole suite; stop only processes you started; remove your own large scratch files. Tests of yours under 60 s each.
BEAUTY counts as much as tests: make pictures before and after of real scenes of this repo, look at them large, name what is ugly, make it better, look again.
Typed GDScript, plain words, no em dashes, no names or looks of existing games. No model names in files or commits. Commit OFTEN in steps of at most 400 lines of our own code, each green alone: work may be cut off at any time and only commits are safe. Trailer:

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Gj35KLE4hjeswQukc2YGRx
`
const REVIEW = { type: 'object', required: ['ready', 'mark', 'ran', 'beauty', 'findings'], properties: {
  ready: { type: 'boolean' }, mark: { type: 'number', description: '0-10; 9 means a player who loves the great games, or an agent who uses it, would not wish for a better one' }, ran: { type: 'string' }, beauty: { type: 'string', description: 'what you saw or measured in which file, and why this mark' },
  findings: { type: 'array', items: { type: 'object', required: ['severity', 'where', 'problem', 'proof'], properties: { severity: { type: 'string', enum: ['must', 'should'] }, where: { type: 'string' }, problem: { type: 'string' }, proof: { type: 'string' } } } } } }
return await parallel(['light', 'even'].map(k => async () => {
  const built = await agent(`${COMMON(k)}\nBuild the package "${k}" completely as its contract says. Where the contract rests on something not checked (section 7), try it first and say what came out; if it does not hold, build what does. Final report, at most 400 words: what is there with the calls, commits, tests seen, numbers, picture paths, what is weak, not checked. Hand-over (CONTRACT.md block, chapter text, AGENTS.md line, credits) in ${S}/${k}/handover.md.`, { label: `build:${k}`, phase: 'Build' })
  if (!built) return { part: k, failed: 'builder' }
  const rounds = []
  let last = built
  for (let n = 1; n <= 2; n++) {
    const review = await agent(`You are the strict reviewer of the package "${k}", round ${n}. ${COMMON(k)}\nTHE LAST REPORT:\n${last}\n${rounds.length ? `\nTHE FINDINGS OF THE ROUND BEFORE (check that each is truly mended, then look for what is now the weakest thing):\n${JSON.stringify(rounds[rounds.length - 1].review.findings)}\n` : ''}\nDon't change the worktree: work in a clone under ${S}/${k}review/. Check the claims yourself: read the code, compare with the engine source, run its tests, break the important things on purpose to see a test go red, run the tests of the kits and games it changed, use it as a newcomer with only the words of the hand-over, make NEW pictures and measurements with other data than the builder's and look at them large, web build where it matters. Check licences and notices, sizes, commit sizes. Mark honestly, no politeness, no fixed step up from round to round. Only real findings with proof, the worst first, at most 10; "must" is what would hurt a user or keeps the mark under 9.`, { label: `review:${k}:${n}`, phase: 'Review', schema: REVIEW })
    if (!review) break
    log(`${k}, round ${n}: mark ${review.mark}, ${review.findings.length} findings`)
    rounds.push({ review })
    if (!review.findings.length || (review.ready && review.mark >= 9)) break
    const mended = await agent(`${COMMON(k)}\nYou are the mender of the package "${k}", round ${n}. The last report:\n${last}\n\nThe reviewer's mark and findings:\n${JSON.stringify(review)}\n\nCheck each one; mend all real ones (tests first, small commits), beauty faults too, and ask what would make this one thing a 9. Say which you did not mend and why. Tree clean at the end, ${S}/${k}/handover.md up to date. Report in at most 350 words: what changed, tests seen, picture paths, what is still weak or not checked.`, { label: `mend:${k}:${n}`, phase: 'Mend' })
    if (!mended) break
    rounds[rounds.length - 1].mended = mended
    last = mended
  }
  return { part: k, built, rounds }
}))