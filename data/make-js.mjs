// Rebuilds real-log.js from real-log.jsonl, so the viewer can load the log without a server.
// Run it from anywhere:  node data/make-js.mjs
// The rebuild leaves a started line and a finished line in the shared event log, or a failed line
// with the reason (see log-event.mjs, next to this file, for where that log is).
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { setTool, runStep, catchCrashes } from './log-event.mjs';

const here = dirname(fileURLToPath(import.meta.url));
setTool('script:velvet-overlay/data/make-js.mjs', 'Log viewer data');
catchCrashes();

const lines = runStep({
  ruleId: 'make-js.rebuild',
  rule: 'The copy of the log that the viewer loads is rebuilt from the log itself.',
  examined: 'data/real-log.jsonl',
  thing: 'real-log.js',
  thingKind: 'tool',
  link: join(here, 'real-log.js'),
  doneState: 'rebuilt',
  failedState: 'not rebuilt',
}, () => {
  const read = readFileSync(join(here, 'real-log.jsonl'), 'utf8').split(/\r?\n/).filter((line) => line.trim() !== '');
  const body = read.map((line) => '  ' + JSON.stringify(line)).join(',\n');
  writeFileSync(join(here, 'real-log.js'), 'window.LOG_LINES = [\n' + body + '\n];\n');
  return read;
});
console.log('Wrote real-log.js with ' + lines.length + ' lines.');
