# Log viewer

## The goal

One always-open window where Crimson can see what has happened to the work their AI chats produce, and what is waiting for them, by recognising it and not by reading it.

## What is tried in version 3, and why

Version 2 showed who did what, in words. After using it, Crimson said "maybe I don't care who did something", and that the viewer is "for all the binary things that have happened: Did something get created or not? Did something get pushed to GitHub or not?" So version 3 is built around pieces of work, not around chats. All of this is a try, not a settled design.

- **A line is a thing and what happened to it.** Time, a small icon for the kind of thing, its name, and one to three words such as "recorded", "on GitHub" or "rewritten". There is no Who column. Who did it is one click away, in the detail.
- **Five kinds, one icon each:** recording, page, picture, tool, question. Anything else gets a plain dot.
- **A thing's lines are linked.** Click a name to see only that thing's lines, in order. A chip above the log says what is showing and takes you back.
- **Only trouble has colour.** A step that happened carries no mark. A step that failed is yellow with a cross, such as "✗ title failed". A blocker is red with the word BLOCKER.
- **"For you" at the top.** A short list of what is waiting for review: a marker, an icon and a name, with no count, no clock and no colour. A solid square means something is stuck until you look. A hollow circle means whenever you have time. The same marker sits at the left edge of that line in the log.
- **Four filters in one switch:** Everything, Warnings, Blockers, For you. Beside it, a row of the kind icons to show one kind, and a search box.
- **The detail is a small table:** Who, Where, Detail, Link. Empty ones are left out.
- **The content is out of the system.** The page holds no log. It loads one from the `data` folder.

Kept from version 2: day headings, the newest line at the bottom with "Jump to newest", repeats folded into one row marked ×2, a line that cannot be read shown as a warning and never dropped, and a layout that works in a narrow window.

## How to open it

Double-click `index.html`. It needs no install and no internet.

To look at another log, choose "Open a log file" from the "⋯" menu, or drop the file onto the window. A file opened this way is read once.

## The folders

- `index.html` is the system: the whole viewer, with no content in it.
- `data/` is the content.
  - `data/real-log.jsonl` is the log itself, and the one to edit. It holds 56 real lines about 28 things, rebuilt from GitHub history, questions asked in chats, and one screen recording.
  - `data/real-log.js` is a copy of it that the page can load straight from disk. It is made by a script; do not edit it by hand.
  - `data/make-js.mjs` is that script.
- `samples/version-1/` is the old made-up test: a made-up evening and its answer key. The answer key describes version 1's screen.
- `docs/the-log.md` is a copy of the design page.

## After changing the log

Run this from the project folder (it needs Node, nothing else):

```
node data/make-js.mjs
```

It rewrites `data/real-log.js` from `data/real-log.jsonl`. Then reload the page.

Each run also leaves a line in the shared event log when it starts and when it finishes, or a failed line with the reason; `data/log-event.mjs` writes them. They go to the game's repository if it sits next to this folder, and otherwise to `data/events.local.jsonl`, which is kept out of git.

## The line shape

The log is a text file with one line per event. Each line is one JSON object.

| Field | What it holds |
| --- | --- |
| `time` | when it happened, as an ISO timestamp. The viewer shows it in your own time zone |
| `thing` | the thing's name, as a person would say it |
| `thing_kind` | `recording`, `page`, `picture`, `tool` or `question` |
| `thing_id` | a short name that never changes. Lines with the same one are linked |
| `state` | what happened, in one to three words |
| `level` | `info`, `warning` (it failed) or `blocker` |

Optional extras:

| Field | What it holds |
| --- | --- |
| `who` | who did it. Shown only in the detail |
| `where` | where it happened, such as "GitHub: velvet-galaxy" |
| `detail` | the note behind the line |
| `link` | a web address or a full file path. Only those can be clicked |
| `needs_you` | `true` when the line is waiting on you. It stays under "For you" until it is resolved |
| `stuck` | `true` when something else cannot move until you look. Only used with `needs_you` |
| `resolves` | `true` when this line closes the open "For you" item with the same `thing_id` |

An example:

```json
{"time":"2026-12-09T22:57:33Z","thing":"Oh I am doing my record","thing_kind":"recording","thing_id":"rec-2026-12-09_17-55-54","state":"title failed","level":"warning","detail":"The recorder could not give this recording a title, so it kept your first words."}
```

## Older log files still open

A file in an older shape can still be opened: version 2's (actor and verb), version 1's (the made-up sample), and the what's-running shape from the game's repository. The viewer does its best: the thing is the chat or whatever was acted on, the kind is unknown so it gets the plain dot, and the state comes from the verb or the old status.
