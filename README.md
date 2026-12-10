# Log viewer

## The goal

One always-open window where Crimson can see what has happened to the work their AI chats produce, and what is waiting for them, by recognising it and not by reading it.

## What is tried now, and why

Version 2 showed who did what, in words. After using it, Crimson said "maybe I don't care who did something", and that the viewer is "for all the binary things that have happened: Did something get created or not? Did something get pushed to GitHub or not?" So version 3 was built around pieces of work, not around chats.

After using version 3, Crimson said the log itself "is actually in a spot that I feel decent about", but that the "For you" block at the top was "a little hard for me to read" and might be "a tab or something", shown "as a to-do list" that says "what the action is". So the window now has two tabs, **Log** and **To do**. All of this is a try, not a settled design.

### The Log tab

- **A line is a thing and what happened to it.** Time, a small icon for the kind of thing, its name, and one to three words such as "recorded", "on GitHub" or "rewritten". There is no Who column. Who did it is one click away, in the detail.
- **Six kinds, one icon each:** recording, page, picture, tool, question, and a game controller for something done in Unity. Anything else gets a plain dot. Rest the mouse on an icon and a small label says what it is, straight away.
- **A name opens the thing.** Click a thing's name and its page, save or chat opens in a new browser tab. A name with nothing to open is plain words.
- **A thing's lines are linked.** Open a line and choose "Show its history" to see only that thing's lines, in order. A chip above the log says what is showing and takes you back.
- **Only trouble has colour.** A step that happened carries no mark. A step that failed is yellow with a cross, such as "✗ title failed". A blocker is red with the word BLOCKER.
- **A marker at the left edge of a line that is waiting on you.** A solid square means something is stuck until you look. A hollow circle means whenever you have time.
- **Four filters in one switch:** Everything, Warnings, Blockers, For you. Beside it, a row of the kind icons to show one kind, and a search box.
- **The detail is a small table:** Who, Where, Detail, Link. Empty ones are left out. Above it sit "Open" and "Show its history".
- **The content is out of the system.** The page holds no log. It loads one from the `data` folder.

### The To do tab

A calm list of what is waiting on you, with no icons, no colours, no counts and no dates.

- **Each row says what to do.** One of three words, Decide, Review or Answer, then the thing's name. Click the row to open the thing in a new browser tab. A row with nothing to open says "nothing to open yet".
- **Two groups.** "Holding things up" comes first, and each of its rows says what is waiting, such as "The rules chat is paused until you pick." Then "Whenever".
- **"Put away" tidies a row out of sight.** It moves to a folded "Put away" group at the bottom, and "Bring back" returns it. This is only for you: it does not tell any chat. The browser remembers it.
- **A row leaves by itself** when the log gets a later line for the same thing that closes it.
- **When the list is empty** it says "Nothing needs you."

The window remembers which tab you were on.

Kept from version 2: day headings, the newest line at the bottom with "Jump to newest", repeats folded into one row marked ×2, a line that cannot be read shown as a warning and never dropped, and a layout that works in a narrow window.

## How to open it

Double-click `index.html`. It needs no install and no internet.

To look at another log, choose "Open a log file" from the "⋯" menu, or drop the file onto the window. A file opened this way is read once.

## The folders

- `index.html` is the system: the whole viewer, with no content in it.
- `data/` is the content.
  - `data/real-log.jsonl` is the log itself, and the one to edit. It holds 57 real lines about 29 things, rebuilt from GitHub history, questions asked in chats, and one screen recording.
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

## The line shape

The log is a text file with one line per event. Each line is one JSON object.

| Field | What it holds |
| --- | --- |
| `time` | when it happened, as an ISO timestamp. The viewer shows it in your own time zone |
| `thing` | the thing's name, as a person would say it |
| `thing_kind` | `recording`, `page`, `picture`, `tool`, `question` or `unity` (done in Unity) |
| `thing_id` | a short name that never changes. Lines with the same one are linked |
| `state` | what happened, in one to three words |
| `level` | `info`, `warning` (it failed) or `blocker` |

Optional extras:

| Field | What it holds |
| --- | --- |
| `who` | who did it. Shown only in the detail |
| `where` | where it happened, such as "GitHub: velvet-galaxy" |
| `detail` | the note behind the line |
| `link` | a web address or a full file path. Only those can be clicked, and a file path only when the viewer itself was opened from your disk. Clicking the thing's name opens it |
| `needs_you` | `true` when the line is waiting on you. It stays in the To do tab until it is resolved |
| `stuck` | `true` when something else cannot move until you look. Only used with `needs_you`. It puts the row under "Holding things up" |
| `resolves` | `true` when this line closes the open To do row with the same `thing_id` |
| `action` | the word the To do row starts with: `Decide`, `Review` or `Answer`. Left out, a question gets "Answer" and anything else gets "Review" |
| `todo` | the words to show after the action word in the To do tab, such as "which rule check goes first". Left out, the thing's name is used |
| `waiting` | one short sentence saying what is held up. Shown under the row in "Holding things up" |

A To do row opens the link on its own `needs_you` line. If that line has none, it opens the latest link any line of the same thing carries.

An example:

```json
{"time":"2026-12-09T22:57:33Z","thing":"Oh I am doing my record","thing_kind":"recording","thing_id":"rec-2026-12-09_17-55-54","state":"title failed","level":"warning","detail":"The recorder could not give this recording a title, so it kept your first words."}
```

## Older log files still open

A file in an older shape can still be opened: version 2's (actor and verb), version 1's (the made-up sample), and the what's-running shape from the game's repository. The viewer does its best: the thing is the chat or whatever was acted on, the kind is unknown so it gets the plain dot, and the state comes from the verb or the old status.
