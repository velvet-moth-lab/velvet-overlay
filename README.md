# Log viewer

## The goal

Many AI chats work on the game at once, and automations act on them: backups, the three landing checks (clash check, key check, build), patch notes, and tripwires on a timer. Today there is no single place to see what they are all doing and why. That makes it hard to trust them, and hard to notice when one has quietly broken.

The goal is one always-open window that shows what is happening, which rule caused it, and what needs you.

## What this is

A first version: a plain text log, like a game engine's output window. Nothing else. No diagrams or pictures yet.

- Every line has a level: red **BLOCKER**, yellow **WARNING**, grey **INFO**. The word is always shown, not just the colour.
- A chat saying "I'm blocked" or "I have a question for you" is a line in the same log.
- Click a line to see which rule caused it and what it looked at.
- Filter by level, by chat, by automation, or search for a word.
- A strip at the top lists each chat and its latest status. Click a chat to see only its lines.
- New lines appear at the bottom. If you scroll up, it stops following until you press "Jump to newest".
- Lines that arrived since you last looked sit below a "Since you last looked" divider.
- A stamp in the corner says when the log was last read, so a frozen page is noticeable.

**The data is made up.** The page plays back a pretend evening of work so you can see it move. A few faults are hidden in that evening on purpose, without labels, to see whether the viewer makes them easy to spot. Try to find them before you read the answer key in [`planted-faults.md`](planted-faults.md).

## How to open it

Double-click `index.html`. It opens in your browser and needs nothing else: no install, no internet.

To look at a real log, press "Open a log file" or drop the file onto the window. The real one is `events.jsonl`, in the game's `tools/whats-running` folder. A file opened this way is read once; it does not update by itself yet.

## The files

- `index.html`: the whole viewer, with the sample evening built in.
- `sample-log.jsonl`: the same sample evening as a separate file.
- `planted-faults.md`: the answer key to the hidden faults.

## The log line format

The log is a text file with one line per event. Each line is one JSON object.

The viewer reads two shapes of line, and one file may mix them:

- **The what's-running shape.** This is what the real automation writes to `events.jsonl`. It is described in the section "The event log: `events.jsonl`" of `tools/whats-running/README.md` in the game's repository. **That page is the one true format from now on.** Anything new that writes to the log should follow it, not the table below.
- **The viewer's first shape**, in the table below. The sample evening is written in it, and the viewer keeps reading it.

A real line does not have to carry a level or a message. The viewer works the level out from the result: blocked is a red BLOCKER; slow, skipped, or a finished line that does not say how it went is a yellow WARNING; anything else is grey INFO. A level written on the line can make it louder than that, never quieter. (Lines in the viewer's first shape keep the level they were written with.) The line shows the automation's plain name (`scaffold_name`) when it has one; the fixed name (`scaffold`) shows when you click the line. A watcher line says how long the thing has waited and when that counts as late. Lines from an opened file stay in the order of the file, not sorted by time. When the message is missing, the viewer writes one plain sentence from the rule and what was looked at, such as "Key check finished: ok. Looked at the three pages this chat changed."

Two optional extras work in either shape:

| Field | What it holds |
| --- | --- |
| `link` | a web address or a full file path that goes with the line. The line gets a small "open" link, and the opened-up line shows the whole link. Both open in a new tab. Anything that is not a web address or a full file path is shown as plain text and cannot be clicked. |
| `chat_status` | what the chat says about itself: `"working"`, `"blocked"`, `"question"` or `"finished"`. The strip of chats at the top shows this instead of guessing. If something blocks the chat after it last spoke, the strip shows blocked. Chats that never say are still guessed, as before. |

The viewer's first shape:

| Field | What it holds |
| --- | --- |
| `level` | `"blocker"`, `"warning"` or `"info"` |
| `time` | when it happened, as an ISO timestamp |
| `chat` | `{ "id", "title" }`, with a human title such as "Fix fishing". `null` when the line is not about one chat |
| `source` | the name of the automation or tripwire, or `"chat"` for a chat's own status |
| `kind` | `"started"`, `"finished"`, `"nothing to do"`, `"status"` or `"tripwire"` |
| `stage` | optional: `"working"`, `"backed up"`, `"landing check"` or `"landed"` |
| `outcome` | optional: `"ok"`, `"slow"`, `"blocked"` or `"skipped"` |
| `rule` | optional: `{ "id", "sentence" }`, one plain sentence saying which rule caused this |
| `examined` | optional: plain words on what it looked at, such as "compared 14 files, 0 clashes" |
| `took_seconds`, `usual_seconds` | optional: how long it took and how long it usually takes |
| `message` | one plain-English sentence for the line |

An example:

```json
{"level":"warning","time":"2026-12-08T18:53:14Z","chat":{"id":"c4","title":"Chair model"},"source":"Build","kind":"finished","stage":"landing check","outcome":"slow","rule":{"id":"land-build","sentence":"Work cannot land unless the game still builds."},"examined":"built the game, 0 errors","took_seconds":360,"usual_seconds":40,"message":"The game still builds, but the build was slow."}
```

A line the viewer cannot read does not break the page. It shows as a yellow warning, "Unreadable log line", with the reason and the raw text when you click it. For the what's-running shape that means broken JSON, a time that cannot be read, or a kind other than `started`, `finished` and `checked-nothing-to-do`. For an opened file, the count at the top says how many there are. Blank lines are ignored.
