// No sentence may stand the page still: a pattern with a repeat inside a repeat tries every way to cut "hahahaha" and never ends. Each line here is read as while somebody types.
'use strict';
const { test } = require('node:test'), assert = require('node:assert'), path = require('path'), { spawnSync } = require('child_process');
const PAGE = process.env.REMI_PAGE || path.join(__dirname, '../page'), MOST = 400;      // ms for one line, on a slow machine too; what is wrong here takes seconds, then hours

const READS = `
  const p = (f) => require(process.argv[1] + '/' + f), C = p('choices.js'), wish = p('wish.js'), named = p('named.js'), H = p('helper.js'), words = p('words.js'), fs = require('fs');
  const first = C.first(), games = [first, C.change(first, { kind: 'endless-run' }), C.change(first, { kind: 'run-shoot' })]; H.begin({ now: () => first, change: C.change });
  wish('make it night', first);
  for (const line of JSON.parse(fs.readFileSync(0, 'utf8'))) {
    fs.writeSync(1, JSON.stringify(line) + '\\n'); const t = Date.now();
    named.clear(line); named.talk(line); named.apart(line); wish(line, games[line.length % 3]); H.sort(line, first, {});
    fs.writeSync(1, (Date.now() - t) + '\\n');
  }`;
const PIECES = ['ha', 'ok', 'k', 'okk', 'hi', 'hey', 'yes', 'no', 'hm', 'you', 'very much ', 'thank you ', 'thanks ', 'ha ', 'hello ', 'please ', 'good morning ', 'so much ', 'lol', '1', '12 ', 'for my ', 'for 1', 'the ', 'all ', 'more ', 'no more ', 'less ', 'too ', 'and ', 'but ', ', ', '. ', '!', ')', '-', '- ', 'foes ', 'coins ', 'foes and ', 'jump 1 ', 'music up ', 'blue ', 'blue frog ', 'red world ', 'call it ', 'call him Tom, ', 'rename, ', 'call it Moss, ', 'name it a and ', 'call it Tom and make it ', 'it is ', 'not ', 'not so ', 'really ', 'my little ', 'big ', 'one ', 'foes 80 ', '80 foes and ', 'foes 80 but less add but ', 'but keep the ', 'keep the foes and ', 'is good but ', 'zu ', 'demasiado ', 'trop ', 'te ', 'danke ', 'merci beaucoup '];
test('nothing that is typed stands the page still', { timeout: 60000 }, () => {
  const lines = []; for (const p of PIECES) for (const head of ['', 'for ', 'call it Tom and ', 'called ']) for (const end of ['', ' funny clown', '#']) lines.push(head + p.repeat(Math.floor(280 / p.length)) + end, head + p.repeat(36).slice(0, 280) + end);
  const r = spawnSync(process.execPath, ['-e', READS, PAGE], { input: JSON.stringify(lines), encoding: 'utf8', timeout: 45000 }), said = r.stdout.trim().split('\n'), slow = [];
  for (let i = 0; i < said.length; i += 2) if (said[i + 1] === undefined || +said[i + 1] > MOST) slow.push(said[i].slice(0, 60) + ' ... ' + said[i].slice(-14) + ': ' + (said[i + 1] === undefined ? 'never came back' : said[i + 1] + ' ms'));
  assert.deepStrictEqual(slow, []); assert.strictEqual(r.status, 0, r.stderr); assert.strictEqual(said.length, lines.length * 2);
});
