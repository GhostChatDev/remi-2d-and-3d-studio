// `game` as it was really used once: the new game of `studio new side-action`, played to its goal. The help shows it, and tests/played.test.mjs plays it,
// so it can not grow old. [the words typed after "game", what the answer said, what was thought then]
export const STORY = [
  [['start'], '[step 1; game/main.tscn]', 'state shows the actions, a shot the title: "press jump".'],
  [['input', 'tap jump', 'show=scene.mode'], 'scene.mode = 1', 'It plays. A first foe stands at x 440, a block before it at 224.'],
  [['until', 'hero.position.x > 390', 'do=hold right,hold jump at 65 for 20', 'show=hero.hp,foe#2.st'], 'foe#2.st = "warn"', 'Over the block, and the foe lifts its arm: cut first.'],
  [['step', 'n=130', 'do=release right,tap attack at 2,tap attack at 14,tap attack at 26,tap attack at 54,tap attack at 66,tap attack at 78,tap attack at 90', 'show=foe#2.hp,hero.hp'], 'foe#2 is gone', 'strip around=hero showed which cuts hit.'],
  [['until', 'hero.position.x > 636', 'do=hold right', 'show=hero.position'], 'Vector2(638, 240)', 'Below the plank; a shot showed it and the words "jump off walls".'],
  [['until', 'hero.on_floor', 'n=90', 'do=release right at 1,hold jump at 2 for 24', 'show=hero.position'], 'Vector2(645, 192)', 'On the plank.'],
  [['until', 'hero.st == "wall"', 'n=60', 'do=hold left,hold jump for 20', 'show=hero.position'], 'Vector2(598, 142)', 'It hangs on the wall. The first try failed here: jump was still held, so the next one was no new press; hence 20, not 24.'],
  [['until', 'hero.on_floor', 'n=90', 'do=release left,hold jump for 22,hold left at 12', 'show=hero.position,foe.position'], 'Vector2(584, 128)', 'Up. The second foe comes.'],
  [['until', 'hero.position.x - foe.position.x < 30', 'n=60', 'show=foe.st'], 'foe.st = "warn"', 'Near enough.'],
  [['step', 'n=130', 'do=release left,tap attack at 1,tap attack at 13,tap attack at 25,tap attack at 53,tap attack at 65,tap attack at 77,tap attack at 89', 'show=foe,hero.hp'], 'foe is gone', 'Now the gap: too wide for a jump.'],
  [['until', 'hero.position.x < 398', 'do=hold left'], 'True after', 'At the edge.'],
  [['until', 'hero.on_floor', 'n=120', 'do=hold jump at 1 for 24,tap dash at 26', 'show=hero.position'], 'Vector2(243, 128)', 'Jump, and a dash at the top of it.'],
  [['until', 'scene.mode == 3', 'n=60'], 'True after', 'Won. A shot says "you are there".'],
  [['record', 'tests/played/won.json'], 'tests/played/won.json', 'From now on replay tells whether a change of the rules still lets it be won.'],
  [['stop'], 'stopped', ''],
];

const typed = (word) => (/[\s><"$#]/.test(word) ? `'${word}'` : word);
export const told = () => STORY.map(([words, seen, thought]) => `  game ${words.map(typed).join(' ')}\n      ${[seen, thought].filter(Boolean).join('   ')}`).join('\n');
