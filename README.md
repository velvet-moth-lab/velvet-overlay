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

To look at a real log, press "Open a log file" or drop the file onto the window. A file opened this way is read once; it does not update by itself yet.

## The files

- `index.html`: the whole viewer, with the sample evening built in.
- `sample-log.jsonl`: the same sample evening as a separate file.
- `planted-faults.md`: the answer key to the hidden faults.

## The log line format

The log is a text file with one line per event. Each line is one JSON object:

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

A line the viewer cannot read does not break the page. It shows as a yellow warning, "Unreadable log line", with the raw text when you click it.
