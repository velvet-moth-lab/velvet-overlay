// Writes lines to the shared event log in the one agreed format (the same fields, in the same order,
// as tools/whats-running/Write-Event.ps1 in the game's repository; its README.md describes them).
// A small tool here uses it so that every step leaves a line, whether the step worked or not.
//
//   import { setTool, runStep, catchCrashes } from './log-event.mjs';
//   setTool('script:velvet-overlay/data/make-js.mjs', 'Log viewer data');
//   catchCrashes();
//   runStep({ ruleId: 'make-js.rebuild', rule: 'One plain sentence.', doneState: 'rebuilt', failedState: 'not rebuilt' }, () => { ... });
//
// Where the lines go, first match wins:
//   1. the file named in WHATS_RUNNING_EVENTS_FILE
//   2. tools/whats-running/events.jsonl in a velvet-galaxy or life-sim folder next to this repository
//   3. data/events.local.jsonl here (kept out of git), and the console says so
//
// Promises: it never throws and never stops the tool that uses it, apart from runStep passing on the
// error of the step it ran. Each event is one whole line added in a single write.
//
// For tests: WHATS_RUNNING_FORCE_FAIL (a rule id, or * for the first step: that step fails with
// "Forced failure for testing." instead of running) and WHATS_RUNNING_RUN_ID (the run id to use).
import { appendFileSync, existsSync } from 'node:fs';
import { randomBytes } from 'node:crypto';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const tool = { scaffold: '', scaffoldName: '' };
const openSteps = [];
let forcedOnce = false;
let saidWhere = false;
let cachedRunId = '';

export function setTool(scaffold, scaffoldName) {
  tool.scaffold = String(scaffold || '');
  tool.scaffoldName = String(scaffoldName || '');
}

// One short id for this run; every line carries it.
export function runId() {
  if (!cachedRunId) {
    try { cachedRunId = process.env.WHATS_RUNNING_RUN_ID || randomBytes(4).toString('hex'); }
    catch { cachedRunId = String(Date.now() % 100000000).padStart(8, '0'); }
  }
  return cachedRunId;
}

// The file the lines go to, and whether it is the local stand-in.
export function eventsFile() {
  if (process.env.WHATS_RUNNING_EVENTS_FILE) return { file: process.env.WHATS_RUNNING_EVENTS_FILE, local: false };
  const besideRepo = resolve(here, '..', '..');
  for (const name of ['velvet-galaxy', 'life-sim']) {
    const folder = join(besideRepo, name, 'tools', 'whats-running');
    try { if (existsSync(folder)) return { file: join(folder, 'events.jsonl'), local: false }; } catch { /* keep looking */ }
  }
  return { file: join(here, 'events.local.jsonl'), local: true };
}

// The time with the time zone, like 2026-12-08T14:02:11+01:00.
function timeNow() {
  const now = new Date();
  const two = (n) => String(Math.trunc(Math.abs(n))).padStart(2, '0');
  const offset = -now.getTimezoneOffset();
  const sign = offset < 0 ? '-' : '+';
  return now.getFullYear() + '-' + two(now.getMonth() + 1) + '-' + two(now.getDate()) + 'T' + two(now.getHours()) + ':' + two(now.getMinutes()) + ':' + two(now.getSeconds()) +
    sign + two(offset / 60) + ':' + two(offset % 60);
}

// The plain reason out of an error: its own first line, with no stack.
export function errorText(err) {
  try {
    const text = err instanceof Error ? String(err.message) : String(err);
    const first = text.split(/\r?\n/).map((line) => line.trim()).find((line) => line !== '');
    if (first) return first;
  } catch { /* fall through */ }
  return 'An error with no message.';
}

// Writes one line. The fields are in the agreed order; an empty optional field is left out.
export function writeEvent(e = {}) {
  try {
    const started = e.kind === 'started';
    const outcome = started ? '' : (e.outcome || 'ok');
    const level = e.level || (['slow', 'skipped', 'blocked'].includes(outcome) ? 'warning' : 'info');
    const line = {};
    line.time = timeNow();
    line.run_id = runId();
    line.chat_id = e.chatId || '';
    line.chat_title = e.chatTitle || '';
    line.scaffold = e.scaffold || tool.scaffold;
    line.scaffold_name = e.scaffoldName || tool.scaffoldName;
    line.kind = e.kind || 'finished';
    line.stage = e.stage || 'working';
    if (!started) line.outcome = outcome;
    line.level = level;
    line.rule_id = e.ruleId || '';
    line.rule = e.rule || '';
    if (e.message) line.message = String(e.message);
    line.examined = e.examined || '';
    if (e.thing) line.thing = String(e.thing);
    if (e.thing) line.thing_kind = e.thingKind || 'tool';
    if (e.thingId) line.thing_id = String(e.thingId);
    if (e.state) line.state = String(e.state);
    if (e.link) line.link = String(e.link);
    if (!started && Number.isFinite(e.durationMs)) line.duration_ms = Math.round(e.durationMs);
    const where = eventsFile();
    appendFileSync(where.file, JSON.stringify(line) + '\n', 'utf8');
    if (where.local && !saidWhere) {
      saidWhere = true;
      console.log('The shared event log was not found next to this folder, so the lines about this run went to ' + where.file);
    }
  } catch (err) {
    try { console.error('The event log could not be written: ' + errorText(err)); } catch { /* nothing more to try */ }
  }
}

// Writes the "started" line and hands back the step, to give to completeStep when it ends.
export function startStep(e = {}) {
  const step = { done: false, at: Date.now(), same: { ...e } };
  try {
    if (!step.same.thing) { step.same.thing = tool.scaffoldName; step.same.thingKind = 'tool'; }
    writeEvent({ ...step.same, kind: 'started', state: 'started' });
    openSteps.push(step);
  } catch { /* the tool carries on */ }
  return step;
}

// Writes the "finished" line for that step. Closing the same step twice writes one line.
export function completeStep(step, { outcome = 'ok', state = '', message = '', level = '', link = '' } = {}) {
  try {
    if (!step || step.done) return;
    step.done = true;
    const at = openSteps.indexOf(step);
    if (at >= 0) openSteps.splice(at, 1);
    writeEvent({ ...step.same, kind: 'finished', outcome, state, message, level, link: link || step.same.link, durationMs: Date.now() - step.at });
  } catch { /* the tool carries on */ }
}

// Runs one step and leaves a line either way: ok with doneState, or blocked, a warning, with failedState
// and the error's own first line as the reason. The error is then thrown again, so the tool stops as it
// would have without the log. Whatever the action gives back, this gives back.
export function runStep(e, action) {
  const { doneState = 'done', failedState = 'failed', ...same } = e || {};
  const step = startStep(same);
  try {
    const forced = process.env.WHATS_RUNNING_FORCE_FAIL || '';
    if (forced && (forced === same.ruleId || (forced === '*' && !forcedOnce))) {
      forcedOnce = true;
      throw new Error('Forced failure for testing.');
    }
    const result = action();
    completeStep(step, { outcome: 'ok', state: doneState });
    return result;
  } catch (err) {
    completeStep(step, { outcome: 'blocked', level: 'warning', state: failedState, message: errorText(err) });
    throw err;
  }
}

// The crash net: when an error nobody caught stops the tool, every step still open is closed as blocked,
// one more line says the tool itself was stopped, and the tool ends with the error shown, as before.
export function catchCrashes() {
  try {
    process.on('uncaughtException', (err) => {
      try {
        const why = errorText(err);
        for (const step of [...openSteps].reverse()) completeStep(step, { outcome: 'blocked', level: 'warning', state: 'stopped by an error', message: why });
        writeEvent({ kind: 'finished', outcome: 'blocked', level: 'warning', ruleId: 'tool.crashed', rule: 'A tool that is stopped by an error says so in the log.',
          examined: 'the error that stopped it', thing: tool.scaffoldName || 'A tool', thingKind: 'tool', state: 'stopped by an error', message: why });
      } catch { /* the error is still shown below */ }
      console.error(err);
      process.exit(1);
    });
  } catch { /* the tool carries on without the net */ }
}
