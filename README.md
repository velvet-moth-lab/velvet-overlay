# Log viewer

## The goal

Many AI chats work on the game at once, and automations act on them. The goal is one always-open window that shows what they are all doing and what needs you, without being a lot to look at.

## What changed in version 2, and why

Crimson tried version 1 and said it was "a lot to look at", and that "the busier it is, the harder it is for me to read". Version 2 is the calmer one.

- **Three columns with headers: Time, Who, What happened.** Version 1 had no headers, so each column had to be guessed.
- **The line is built by code, not written as a sentence.** Who is a name. What happened is a verb and a target, such as "asked Save setup". This is so it reads like a log, not like an agent describing a log. The list of verbs is one table near the top of the script in `index.html`.
- **The message is one click away.** Click a line (or press Enter on it) to see the detail, where it happened, and the link.
- **Ordinary lines carry no label.** Only trouble is labelled: WARNING in yellow, BLOCKER in red. A line that says something failed or was held is never shown as ordinary.
- **"Waiting on you" sits at the top.** One sentence, then a short list of what is still open. Click an item to go to its line. This replaces the strip of chat chips, which was hard to take in.
- **Lines that repeat are folded into one**, marked ×2, ×3 and so on. Open it to see each one.
- **Three filters only:** Everything, Warnings or Blockers; a Who list; and a search box.
- **Your own messages are left out.** Lines whose Who is Crimson are not shown as rows, but an answer from you still clears its item from "Waiting on you". The name is one setting, `OWNER`, near the top of the script in `index.html`.
- **It shows real events, not made-up ones.** The page opens on two real days, rebuilt from GitHub and from chat messages. Nothing is replayed.
- **The test controls are out of the way.** The "⋯" in the corner holds "Open a log file", "Show the made-up sample (version 1 test)" and "Show the real two days".

Kept from version 1: the newest line is at the bottom and the view follows it until you scroll up, then "Jump to newest" appears. A line that cannot be read is shown as a WARNING, never dropped. It still works in a narrow window.

## How to open it

Double-click `index.html`. It needs nothing else: no install, no internet.

To look at another log, choose "Open a log file" from the "⋯" menu, or drop the file onto the window. A file opened this way is read once; it does not update by itself yet.

## The files

- `index.html`: the whole viewer, with the real two days and the old made-up sample built in.
- `real-log.jsonl`: the real two days as a separate file. 36 lines come from GitHub history and 36 from chat messages.
- `sample-log.jsonl` and `planted-faults.md`: the made-up evening and its answer key. **These belong to the version 1 test.** The answer key describes version 1's screen, so parts of it no longer match.
- `docs/the-log.md`: a copy of the design page.

## The line shape

The log is a text file with one line per event. Each line is one JSON object.

| Field | What it holds |
| --- | --- |
| `time` | when it happened, as an ISO timestamp. The viewer shows it in your own time zone |
| `actor` | who did it. Shown under Who |
| `verb` | what they did, from the list below |
| `target` | what or whom they did it to. Shown after the verb |
| `where` | where it happened, such as "GitHub: velvet-galaxy". Shown when you click |
| `level` | `"info"`, `"warning"` or `"blocker"` |
| `detail` | the message or note behind the line. Shown when you click. May be empty |
| `link` | a web address or a full file path. Only those can be clicked; anything else is shown as plain text |
| `kind` | what sort of event it is, such as `"chat"` or `"save"`. Not shown yet |

Optional extras:

| Field | What it holds |
| --- | --- |
| `reason` | a few words on why something failed or was held. Shown on the line after a colon |
| `needs_you` | `true` when the line is waiting on you. It stays under "Waiting on you" until it is resolved |
| `thread` | a short name that ties a question to its answer |
| `resolves` | `true` when this line closes the open item with the same `thread` |
| `resolves_thread` | the name of a *different* thread this line closes. Used when a new question replaces an old one |

The verbs: asked, answered, messaged, started, handed back, saved, landed, merged, fixed, recorded, allowed, failed, held, released. Any other verb is shown as written.

A blocker stays under "Waiting on you" until a later line says `released` for the same thread or the same target.

An example:

```json
{"time":"2026-12-09T23:20:00Z","actor":"Live view","verb":"asked","target":"Crimson","where":"Claude project","level":"info","detail":"Review the page called The log.","link":"","kind":"chat","needs_you":true,"thread":"q5"}
```

## Older log files still open

The viewer still reads the two shapes version 1 read: its own first shape (the made-up sample is written in it), and the what's-running shape described in `tools/whats-running/README.md` in the game's repository. For those, the viewer works out Who and What from the fields, and the old sentence moves into the detail.
