#!/usr/bin/env node
// The same tools for an agent that has only a shell:
//   node tools/godot/cli.mjs list                                      every tool and op
//   node tools/godot/cli.mjs help project set                          one op with its keys and an example
//   node tools/godot/cli.mjs handbook read what="36 §2"                <tool> <op> key=value ...
//   node tools/godot/cli.mjs scene edit --json '{"steps": [...]}'      long arguments as JSON; --json @file or --json - (stdin) too
//   --project <folder>                                                 another project than the one of this folder
// A word without = goes to the next key of the op. Exit code: 0 good, 1 the tool says something is red or no, 2 not understood.
// Ops that keep a game alive go through a small background process (keeper.mjs) that ends by itself.
import { resolve } from 'node:path';
import { call } from './lib/call.mjs';
import { ask } from './lib/door.mjs';
import { findProject } from './lib/find.mjs';
import { load, opsOf, signature } from './lib/registry.mjs';
import { killAll } from './lib/run.mjs';
import { parse } from './lib/typed.mjs';
import { Refusal } from './lib/words.mjs';

const HOW = 'node tools/godot/cli.mjs <tool> <op> [key=value ...] [--json \'{...}\'] [--project <folder>]\nnode tools/godot/cli.mjs list     every tool and op\nnode tools/godot/cli.mjs help <tool> <op>     keys and an example';

function list(tools) {
  return [...tools.values()].map((t) => (t.ops ? `${t.name}: ${t.says}\n${opsOf(t).map(([name, op]) => `  ${signature(name, op)}  ${op.says}`).join('\n')}` : `${t.name} ${Object.keys(t.args).map((k) => `<${k}>`).join(' ')}: ${t.says}`)).join('\n');
}

async function main(words) {
  const tools = await load();
  if (!words.length || ['--help', '-h'].includes(words[0])) return { text: HOW, code: words.length ? 0 : 2 };
  if (words[0] === 'list') return { text: list(tools), code: 0 };
  const { toolName, given } = parse(tools, words);
  if (given.project !== undefined) given.project = resolve(String(given.project));
  const stop = new AbortController();
  for (const signal of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.once(signal, () => { stop.abort(new Refusal('Stopped.')); setTimeout(() => process.exit(1), 1000).unref(); });
  const began = Date.now();
  const progress = (text) => { if (Date.now() - began > 2000) console.error(`... ${text}`); };
  const about = tools.get(toolName)?.ops?.[given.op];
  if (about?.keeps) return ask(findProject(given.project), { tool: toolName, given }, { signal: stop.signal, progress });
  return call(tools, toolName, given, { door: 'shell', signal: stop.signal, progress });
}

let answer;
try { answer = await main(process.argv.slice(2)); } catch (error) {
  if (!(error instanceof Refusal)) console.error(error);
  answer = { text: error.message, code: error.code === 2 ? 2 : 1 };
}
killAll();
process.exitCode = answer.code;
process.stdout.write(`${answer.text}\n`, () => process.exit());
process.stdout.on('error', () => process.exit(answer.code));
