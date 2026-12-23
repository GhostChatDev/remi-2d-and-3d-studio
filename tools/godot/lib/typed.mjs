// The words of a command line, `game until 'hero.hp < 3' n=60 --json '{...}'`, as the name of the tool and what it is given:
//   parse(tools, words)      { toolName, given }; a word without = goes to the next key of the op
import { readFileSync } from 'node:fs';
import { fromWord } from './args.mjs';
import { Misread } from './words.mjs';

function readJson(word) {
  if (word === undefined) throw new Misread('--json needs \'{...}\', @file or - for stdin.');
  const text = word === '-' ? readFileSync(0, 'utf8') : word.startsWith('@') ? readFileSync(word.slice(1), 'utf8') : word;
  let data;
  try { data = JSON.parse(text); } catch (error) { throw new Misread(`--json is not right JSON: ${error.message}. On Windows put it in a file and write --json @file.`); }
  if (typeof data !== 'object' || data === null || Array.isArray(data)) throw new Misread('--json must be an object, {"key": value}.');
  return data;
}

export function parse(tools, words) {
  const plain = [], given = {};
  let toolName = '';
  for (let i = 0; i < words.length; i++) {
    const word = words[i];
    if (word === '--json') Object.assign(given, readJson(words[++i]));
    else if (word === '--project') { if (!words[i + 1]) throw new Misread('--project needs a folder.'); given.project = words[++i]; }
    else if (!toolName) toolName = word;
    else plain.push(word);
  }
  const tool = tools.get(toolName);
  if (!tool) return { toolName, given };
  if (tool.ops && plain.length && !/^[a-z_]+=/.test(plain[0])) given.op = plain.shift();
  const rules = (tool.ops ? tool.ops[given.op]?.args : tool.args) ?? {};
  const left = Object.keys(rules);
  for (const word of plain) {
    const pair = /^([a-z][a-z0-9_]*)=([\s\S]*)$/.exec(word);
    const key = pair ? pair[1] : left.find((k) => given[k] === undefined && !plain.some((p) => p.startsWith(`${k}=`)));
    if (!key) throw new Misread(`"${word}" is one word too many. Write key=value; words with spaces need quotes.`);
    const value = pair ? pair[2] : word;
    const rule = rules[key];
    given[key] = rule ? fromWord(rule, value) ?? value : value;             // what does not fit is said by the check of the arguments
  }
  return { toolName, given };
}
