// The skills in .agents/skills: short enough, alike in form, and true. Every call, section, file, class and name in them must be there in this tree.
// Run: node --test design/source/skills.test.js      After a change of a skill: node design/source/make-skills.js
const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');
const { ROOT, SOURCE, COPIES, skills, copies, copyFaults, page, parse, make } = require('./make-skills.js');
const { world, faultsOf, faultsOfAll, namedInAgents, LIMITS } = require('./check-skills.js');

const all = skills();
const names = all.map((s) => s.name);
const read = (...parts) => fs.readFileSync(path.join(ROOT, ...parts), 'utf8');
const known = world();

for (const skill of all) test(`${skill.name}: right form, and all it names is there`, async () => assert.deepEqual(faultsOf(skill, await known), []));

test('all skills together stay small, and no two have the same job', () => assert.deepEqual(faultsOfAll(all), []));

test('the copies for the other apps are the same to the last letter, with nothing more in them (if not: node design/source/make-skills.js)', () => {
  assert.ok(COPIES.includes('.claude/skills'));
  assert.ok(copies().length >= all.length * COPIES.length);
  assert.deepEqual(copyFaults(), []);
});

test('the list in .agents/skills/README.md is the one of today (if not: make-skills.js again)', () => {
  assert.ok(read(SOURCE, 'README.md') === page(), 'run make-skills.js again');
  for (const s of all) assert.ok(page().includes(`| \`${s.name}\` | ${s.description} |`), s.name);
});

test('AGENTS.md leads to every skill, and to none that is not there', () => {
  const said = new Set(namedInAgents());
  assert.ok(said.size > 10, `${said.size} named`);
  assert.deepEqual([...said].filter((name) => !names.includes(name)), [], 'named, but nobody wrote it');
  assert.deepEqual(names.filter((name) => !said.has(name)), [], 'written, but AGENTS.md does not name it');
  assert.match(read('AGENTS.md'), /`\.agents\/skills\/<name>\/SKILL\.md`/, 'how to open one');
});

test('a kind of new game leaves out only skills that exist', () => {
  for (const kind of fs.readdirSync(path.join(ROOT, 'starters'), { withFileTypes: true }).filter((d) => d.isDirectory())) {
    const without = JSON.parse(read('starters', kind.name, 'starter.json')).without ?? [];
    assert.deepEqual(without.filter((name) => !names.includes(name)), [], kind.name);
  }
});

// ---- the check itself: a good skill passes, and each single mistake is found

const GOOD = `---
name: try-it
description: Makes a lamp that swings. Use when somebody says "hang a lamp" or wants light that moves.
---
# A lamp that swings

A lamp hangs in the room and its light moves over the wall.

## Do this
1. Start: tool \`game op=start\`, in a shell \`node tools/godot/cli.mjs game start\`. Then \`game until "hero.position.x > 300" do="hold right" show=hero.hp\`.
2. Read \`game/data.gd\` and \`kit/look/film.gd\`; \`ActFeel.preset()\` makes the numbers, \`jump_height\` is one. Write \`tests/test_<rule>.gd\`.
3. Look (41 §9):
\`\`\`
godot --headless -s tools/studio.gd -- check rules          # the fast ones
godot --headless -s kit/draw/tools/draw.gd -- body=game/hero_body.gd look=shots/look.png
python3 tools/pictures/hero.py cut <picture> --out art/hero
\`\`\`

## Good looks like
- The lamp swings 20 px to each side.
- The wall answers in the same step.
- \`check\` ends with \`CHECK: PASS\`.

## Traps
- A lamp behind a wall lights nothing. Next: \`play-and-look\`.

## Read more
- \`handbook read "36 §2"\`: blows
- \`handbook read "24 §9"\`: a lit room
`;
const BAD = [
  ['another name than its folder', 'name: try-it', 'name: try-that', /name: .*try-that/],
  ['no word when to take it', 'Use when somebody', 'For whoever', /"Use when/],
  ['a long description', 'Makes a lamp', `Makes ${'a very '.repeat(30)}long lamp`, /description: \d+ characters/],
  ['a colon that breaks YAML', 'Makes a lamp', 'Makes: a lamp', /YAML/],
  ['a blank in < > in the description', 'a lamp that', 'a <lamp> that', /< and >/],
  ['a long body', '# A lamp that swings\n', `# A lamp that swings\n${'More and more words. '.repeat(200)}\n`, /\d+ characters, at most 4000/],
  ['no result in one line', 'A lamp hangs in the room and its light moves over the wall.\n', '', /result in one line/],
  ['a part is missing', '## Traps', '## Dangers', /parts: Do this, Good looks like, Traps, Read more/],
  ['steps without numbers', /^\d\. /gm, '- ', /numbered steps/],
  ['two facts only', '- The wall answers in the same step.\n', '', /3 to 6/],
  ['no number to measure', 'swings 20 px to', 'swings to', /a number/],
  ['a dash that nobody types', 'nothing. Next', 'nothing \u2014 next', /dash/],
  ['a section that is gone', '36 §2', '36 §77', /36 §77/],
  ['a section that is gone, in the text', '41 §9', '41 §99', /41 §99/],
  ['a whole chapter', '36 §2', '36 all', /whole chapter/],
  ['five sections to read', '24 §9', '24 §1-4', /at most 4/],
  ['a tool that is gone', '`game op=start`', '`gmae op=start`', /gmae/],
  ['an op that is gone', 'cli.mjs game start', 'cli.mjs game begin', /begin/],
  ['a key that is gone', 'show=hero.hp', 'shows=hero.hp', /shows/],
  ['a call without a key that it needs', 'cli.mjs game start', 'cli.mjs look move', /look move: "move"/],
  ['only the door of apps with tools', ', in a shell `node tools/godot/cli.mjs game start`', '', /node tools\/godot\/cli\.mjs/],
  ['a file that is gone', 'game/data.gd', 'game/dates.gd', /game\/dates\.gd/],
  ['a folder that is gone', 'tests/test_<rule>', 'exams/test_<rule>', /exams/],
  ['a file name alone that is gone', '`check` ends', '`dates.gd` ends', /dates\.gd/],
  ['a class that is gone', 'ActFeel.preset()', 'ActFeeling.preset()', /ActFeeling/],
  ['a function that is gone', 'ActFeel.preset()', 'ActFeel.presets()', /ActFeel has no presets/],
  ['a function of another class', 'ActFeel.preset()', 'ActFeel.look_points()', /ActFeel has no look_points/],
  ['a key of data that is gone', 'jump_height', 'jump_highness', /jump_highness/],
  ['a command of the studio that is gone', '-- check rules', '-- examine rules', /examine/],
  ['a kind of game that is not there', '-- check rules', '-- new moon-walk ../x', /moon-walk/],
  ['a thing that is not on the shelf', '-- check rules', '-- add knihgt', /knihgt/],
  ['a word that a script does not know', 'look=shots', 'looks=shots', /looks=/],
  ['a script that is gone', 'kit/draw/tools/draw.gd', 'kit/draw/tools/paint.gd', /paint\.gd/],
  ['a command of the picture tool that is gone', 'hero.py cut', 'hero.py slice', /slice/],
  ['an option of the picture tool that is gone', '--out art/hero', '--to art/hero', /--to/],
  ['a skill that is gone', '`play-and-look`', '`play-and-looking`', /play-and-looking/],
  ['a fence that never ends', /```\n\n## Good/, '\n## Good', /```/],
];

test('a good skill has no faults', async () => assert.deepEqual(faultsOf(parse('try-it', GOOD), await known), []));
for (const [what, from, to, says] of BAD) {
  test(`the check finds: ${what}`, async () => {
    const text = GOOD.replace(from, () => to);
    assert.notEqual(text, GOOD, 'the sample was changed');
    const faults = faultsOf(parse('try-it', text), await known);
    assert.ok(faults.some((f) => says.test(f)), `${says} in:\n${faults.join('\n') || 'nothing'}`);
  });
}

test('the check finds: no front matter, two of the same job, too many words in all', () => {
  assert.throws(() => parse('try-it', GOOD.replace('---\n', '')), /front matter/);
  const one = parse('try-it', GOOD), two = parse('light-it', GOOD.replace('name: try-it', 'name: light-it').replace('Makes a lamp', 'Hangs a lamp'));
  assert.match(faultsOfAll([one, two]).join('\n'), /light-it.*same job|try-it.*same job/);
  const many = Array.from({ length: 20 }, (_, i) => ({ ...one, name: `s${i}`, description: `Use when ${`w${i}x `.repeat(50)}` }));
  assert.match(faultsOfAll(many).join('\n'), new RegExp(`descriptions together.*at most ${LIMITS.descriptions}`));
});

test('a word that is no skill writes nothing and shows how to use it', () => {
  const { status, stdout } = require('child_process').spawnSync(process.execPath, [path.join(__dirname, 'make-skills.js'), '--help'], { encoding: 'utf8' });
  assert.equal(status, 2);
  assert.match(stdout, /no skill is called --help\. usage: .*There is: .*play-and-look/);
});

test('the check finds: a copy that was changed, one too many, one missing', () => {
  const box = fs.mkdtempSync(path.join(require('os').tmpdir(), 'skills-'));
  const put = (file, text) => { fs.mkdirSync(path.dirname(path.join(box, file)), { recursive: true }); fs.writeFileSync(path.join(box, file), text); };
  try {
    put('.agents/skills/try-it/SKILL.md', GOOD);
    put('.claude/skills/try-it/SKILL.md', `${GOOD}\n`);
    assert.match(copyFaults(box).join(), /\.claude\/skills\/try-it\/SKILL\.md is not the same/);
    put('.claude/skills/old-one/SKILL.md', GOOD);
    put('.claude/skills/try-it/more.md', 'x');
    assert.match(copyFaults(box).join(), /old-one\/SKILL\.md has no source.*more\.md has no source/);
    put('.agents/skills/README.md', fs.readFileSync(path.join(ROOT, SOURCE, 'README.md'), 'utf8'));
    make(box);
    assert.deepEqual(copyFaults(box), [], 'make-skills.js mends all of it');
    assert.match(fs.readFileSync(path.join(box, SOURCE, 'README.md'), 'utf8'), /-->\n.*\n\|---\|---\|\n\| `try-it` \| Makes a lamp[^\n]*\n<!--/, 'and writes the list');
    fs.rmSync(path.join(box, '.claude'), { recursive: true });
    assert.match(copyFaults(box).join(), /try-it\/SKILL\.md is missing/);
  } finally { fs.rmSync(box, { recursive: true, force: true }); }
});
