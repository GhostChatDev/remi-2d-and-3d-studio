export const meta = {
  name: 'two-looks-for-3d-people',
  description: 'The painted look and the ink look for 3D fighters are finished by their artists, then an art director marks them and the artists mend, two rounds, aiming at 9 of 10',
  phases: [{ title: 'Finish' }, { title: 'Judge' }, { title: 'Mend' }],
}
const S = '/tmp/claude-0/s/718680101925/scratchpad/bp'
const T = '/root/.claude/projects/-home-user-ghost-chat/e6e89fd4-1e41-5e17-9319-b759890aface/subagents/workflows/wf_2a8234a8-66f'
const BASE = `The repo is a blueprint studio for making original 2D and 3D games in Godot 4.7 (Compatibility renderer, 60 steps a second) with the feel of the great ones; any AI coding agent uses it. The owner is no developer. They marked faults of our old 3D people in red (${S}/people/OWNER-MARKED.jpg: skirt with holes; head, beard, shoulders, wrist guards; hair and moustache) and said: "Fix swarm better art.. focus on godot engine games.." and "Dont stop until it feels 10". Study of Godot games: ${S}/look3d/godot-games.md (lessons 1 to 4 and 8 matter most here).
Two looks go on and BOTH go into the toolbox: "painted" (sculpted and painted, worktree /home/user/wt/look2) and "ink" (drawn 3D, worktree /home/user/wt/look3). Later one tool for people gets both as finishes, so that an agent makes new people by data alone: keep build, clothes, hair, beard, gear and colours in data, and the code of the look apart from the three people.
THE MACHINE is shared by eight agents on 4 cores: everything under nice -n 15; every run longer than 20 s through "flock ${S}/heavy.lock"; stop only processes you started; remove your own large scratch files when done. Own XDG_DATA_HOME. Never push, merge, stash, or touch a worktree that is not yours. The network allows mainly github.com and raw.githubusercontent.com. Never run outside code. Nothing copied from others' games: no names, looks or people. No model names in files or commits. Adults only, dressed.
Commit OFTEN: work may be cut off at any time and only commits are safe. Trailer:

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01Gj35KLE4hjeswQukc2YGRx
`
const LOOKS = [
  { n: 2, name: 'painted', t: 'agent-a3635785b1a1d8e5b.jsonl', seen: 'stance.png and fight.png are very strong: whole skirt, whole beard and hair, wrist guards, warm harbour light. Weak: hands like mitts, dark dirty patches between the legs of the trousers and inside the shorts, a dark flap hanging beside the skirt, eyes are black smudges at game size, braces that float at the neck like a collar, the sash knot, shoulders of the boxer in stance.' },
  { n: 3, name: 'ink', t: 'agent-a62c5d4d078414101.jsonl', seen: 'pics/p10_fight.png and p9_strip.png are very strong: it looks like a page that moves, with a drawn crowd. Weak: the skirt becomes two balloons between the legs, the raised arms of the crowd are all the same tube with a cut end, flecks of black noise in shadows, the beard of the bald man is grey mush, the smear of the arm in the fourth picture is a flat board, faces from the side have hardly an eye.' },
]
const DELIVER = (l) => `DELIVER in ${S}/look3d/look${l.n}/: (1) fight.png 1920x1080: two of the three (bohdan: bald, beard, wrist guards; tavita: orange skirt, tattoo; ramiro: moustache, red gloves) in a blow that lands, game camera; (2) stance.png 1920x1080: all three in poses of their own; (3) faces.png 1920x1080: three faces large, one in pain or shouting; (4) strip.png: 8 pictures of one punch at game size; (5) film.mp4: 6 s of a small fight, 1280x720; (6) note.md, at most 40 lines: how it is made, what it costs (triangles, draw calls, ms here), what is faked, what it takes to make it the rule for all people, what still looks wrong. All code committed in the worktree, tree clean.`
const JUDGE = { type: 'object', required: ['looks', 'board'], properties: { board: { type: 'string' },
  looks: { type: 'array', items: { type: 'object', required: ['name', 'still', 'motion', 'faces', 'mark', 'seen', 'mend'], properties: { name: { type: 'string', enum: ['painted', 'ink'] }, still: { type: 'number' }, motion: { type: 'number' }, faces: { type: 'number' }, mark: { type: 'number' }, seen: { type: 'string' },
    mend: { type: 'array', items: { type: 'string' }, description: 'ordered, worst first, at most 10: what keeps it under 9, in which picture and where, and how to mend it' } } } } } }
let reports = await parallel(LOOKS.map(l => () => agent(`${BASE}
YOU ARE THE ARTIST of the look "${l.name}", worktree /home/user/wt/look${l.n}, branch bp/look${l.n}. The one before you was cut off in the middle by a usage limit. Take over: git log, git status, git diff (uncommitted work is theirs: commit first what runs), scratch ${S}/look3d/look${l.n}/, and the end of their transcript ${T}/${l.t} (one JSON object a line; only the last 60 lines or so, cut to the texts, with a short python script). Don't do again what is done.
WHAT THE COORDINATOR SEES: ${l.seen}
Work like a painter: at least four rounds of "what is ugliest now, mend it, look again", large and at game size; then the film.
${DELIVER(l)}
Final report at most 250 words, honest, with the paths.`, { label: `artist:${l.name}`, phase: 'Finish' })))
const rounds = []
for (let n = 1; n <= 2; n++) {
  const verdict = await agent(`${BASE}
YOU ARE THE ART DIRECTOR, round ${n}. Change nothing in the worktrees. Pictures, films and notes: ${S}/look3d/look2 (painted) and ${S}/look3d/look3 (ink). Reports of the artists:
${JSON.stringify(reports)}
${rounds.length ? `Your list of the round before; check each point first:\n${JSON.stringify(rounds[rounds.length - 1])}\n` : ''}Look at every picture large and at 25 percent (as on a phone), take pictures out of the films with ffmpeg and look at them in order. Judge with hard eyes beside the best 3D fighters and the best stylised indie games: would a player stop and say "wow, what is this?"; does it read in half a second; do faces live; does it hold in motion; can other agents repeat it by data; does it run in this renderer. No politeness; both are marked for themselves, they don't compete. 9 means: a player who loves these games would believe it comes from a good studio.
Make one board ${S}/look3d/board.png (1920 wide, two rows: fight, stance and one face of each, small labels with the names) for the owner.`, { label: `art director:${n}`, phase: 'Judge', schema: JUDGE })
  if (!verdict) break
  verdict.looks.forEach(x => log(`round ${n}, ${x.name}: ${x.mark}`))
  rounds.push(verdict)
  const open = LOOKS.filter(l => { const v = verdict.looks.find(x => x.name === l.name); return v && v.mark < 9 })
  if (!open.length) break
  reports = await parallel(LOOKS.map(l => () => {
    const v = verdict.looks.find(x => x.name === l.name)
    if (!open.includes(l)) return Promise.resolve(`${l.name}: unchanged, mark ${v && v.mark}`)
    return agent(`${BASE}
YOU ARE THE ARTIST of the look "${l.name}", worktree /home/user/wt/look${l.n}, round ${n + 1}. The art director's verdict:
${JSON.stringify(v)}
Mend it, the worst first, looking large and at game size after each step; then make all pictures and the film anew.
${DELIVER(l)}
Final report at most 250 words: what changed, what is still wrong, paths.`, { label: `mend:${l.name}:${n}`, phase: 'Mend' })
  }))
}
return { reports, rounds }