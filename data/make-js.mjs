// Rebuilds real-log.js from real-log.jsonl, so the viewer can load the log without a server.
// Run it from anywhere:  node data/make-js.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const lines = readFileSync(join(here, 'real-log.jsonl'), 'utf8').split(/\r?\n/).filter((line) => line.trim() !== '');
const body = lines.map((line) => '  ' + JSON.stringify(line)).join(',\n');
writeFileSync(join(here, 'real-log.js'), 'window.LOG_LINES = [\n' + body + '\n];\n');
console.log('Wrote real-log.js with ' + lines.length + ' lines.');
