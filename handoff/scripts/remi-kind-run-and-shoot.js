export const meta = {
  name: 'remi-kind-run-and-shoot',
  description: 'Remi Studio page: the kind "Run and shoot", whole: eight directions, kettles that spit sparks, a boss, three beginnings; played by a judge, mended',
  phases: [{title:'Build'},{title:'Judge'},{title:'Mend'}],
}
const W='/home/user/wt/kinds', D='/tmp/claude-0/s/869624382866/scratchpad/kinds'
const C=`Work ONLY in the git worktree ${W} (its own copy, detached at the newest state). Other helpers work in /home/user/remi-2d-and-3d-studio: never touch that folder. Local commits in ${W} are wanted (small, plain messages, each ending with the usual lines of this session); never push, never open a pull request.
The owner (not a developer; users are beginners AND developers) wants Remi Studio's page (web/remi) to offer more kinds of games. Endless run is the model of how a kind is added: commit 7613195 and starters/endless-run. Read web/remi/README.md, that commit's stat, and of the plans: ${D}/plan-5.md (sections common, kinds "run-shoot", pieces 9 and 10, doubts) and the part about it in ${D}/plan-4.md. Line numbers there are old; the code has changed since (apps, touch kit, shelf, device.js), so look first.
THE KIND: "Run and shoot": run, jump and shoot in eight directions on a wet roof at night; the first kettle that spits sparks (one sees them coming, jumps or ducks), a flying one so that one shoots upwards, a gap, two at once, one that charges, at the end something big that steams (a boss with phases). The room is drawn in Room exactly as today and Remi checks the way. Several rooms do not exist yet: do it with one long room, do not build several rooms. It has to be more than Jump and fight with another button: weight of the shot, recoil, muzzle light, sparks on wet stone, steam, a rhythm of run, duck and shoot, a shot of its own for holding the button.
RULES: a kind is a thin layer over side-action; games of the older kinds keep the very same text, links and files; first choices never change later; kits under proof/arcade/kit stay unchanged; pixel art of our own, original names; one table choices.json; Undo leads back; works by thumb, keyboard and pad, on a phone at 360 wide and sideways; link, page, zip, Godot project and apps (tools/apps) work for it too; packed studio under 40 MB (it stands at about 39.65: measure early, and make room by honest means such as leaving out pictures nobody needs in the pack, never by raising the limit); a starter's AGENTS.md at most 3,000 characters, studio AGENTS.md under 6,000. Never weaken, skip or delete a test, never raise a limit. No outside code or art, nothing that costs money, no em dashes in texts people read, no names of AI models in any file. Plain English a beginner understands.
COMPUTER: 4 cores shared with two other jobs: one Godot or browser at a time, with nice, no waiting loops, split slow test runs. Chromium and Playwright are installed (require('playwright')). Godot: /opt/godot/Godot_v4.7.2-stable_linux.x86_64. Judge pictures by looking at them, never from code. Stop only processes you started, by id. Say honestly what is weak and not checked.`
const OUT={type:'object',properties:{summary:{type:'string'},commits:{type:'array',items:{type:'string'}},tests:{type:'string'},packedMegabytes:{type:'number'},pictures:{type:'array',items:{type:'string'}},weak:{type:'array',items:{type:'string'}},notChecked:{type:'array',items:{type:'string'}}},required:['summary','commits','tests','packedMegabytes','pictures','weak','notChecked']}
const J={type:'object',properties:{mark:{type:'number'},good:{type:'array',items:{type:'string'}},faults:{type:'array',maxItems:16,items:{type:'object',properties:{what:{type:'string'},where:{type:'string'},mend:{type:'string'},weight:{type:'string',enum:['must','should','nice']}},required:['what','where','mend','weight']}}},required:['mark','good','faults']}
phase('Build')
const a=await agent(`${C}
BUILD STEP 1: the starter starters/run-shoot, playable and tested by itself: gun, foes, shots, boss, sounds, bot that wins, bot that stands still and loses. Then the card on the page, its dials, its wishes in words, three beginnings (each a different place and mood), keys and thumbs. Make a film of 20 seconds (${D}/deliver/run-and-shoot.mp4, with sound) and pictures of the page.`,{label:'build: the game and its card',phase:'Build',schema:OUT})
const b=await agent(`${C}
STEP 1 is done: ${JSON.stringify(a)}
BUILD STEP 2: make it whole: Show me, tips, Remi's talk, checks of the way, link, page, zip, Godot project equal to the one of tools/studio.gd, apps, order for the builders, README, all tests of web/remi, starters and design/source green. Then play it yourself in the browser on a phone size and a computer size and polish what does not feel good. Film and pictures anew.`,{label:'build: whole on the page',phase:'Build',schema:OUT})
let last=b||a, js=[]
for(let r=1;r<=2;r++){
  phase('Judge')
  const j=await agent(`${C}
YOU ARE THE JUDGE, you made none of it and change nothing in ${W}. Round ${r}. Made: ${JSON.stringify(last).slice(0,6000)} ${r>1?'The round before: '+JSON.stringify(js[js.length-1]):''}
Build the page into a folder of your own, use it as two people: a beginner of 12 years on a phone (360 wide, thumbs only, reads little) and a developer on a computer (takes the project, reads the code, breaks things: strange links, Undo in the middle, switching kinds back and forth, old games). Play until the boss falls. Is it FUN in the first minute, readable, fair, pretty? Compare with the kinds Jump and fight and Endless run. Mark 0 to 10, the weakest part counts, faults with exact place and mend.`,{label:`judge, round ${r}`,phase:'Judge',schema:J})
  if(!j) break
  js.push(j); log(`Round ${r}: ${j.mark}, ${j.faults.length} faults`)
  if(!j.faults.some(f=>f.weight!=='nice')) break
  phase('Mend')
  last=await agent(`${C}
YOU MEND, round ${r}. State: ${JSON.stringify(last).slice(0,6000)}
THE JUDGE: ${JSON.stringify(j)}
Check each claim first, mend every "must" and "should" at its root with a test first where possible, keep what is good, run all tests of web/remi, starters and design/source, measure the packed size, film and pictures anew into ${D}/deliver, commit locally.`,{label:`mend, round ${r}`,phase:'Mend',schema:OUT})||last
}
return {a,b,judged:js,last}