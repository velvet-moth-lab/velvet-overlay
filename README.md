# Log viewer

## Run it on your laptop

1. Get this folder onto your laptop by cloning it with git into `C:\Projects\velvet-overlay`; a zip download can make Windows warn about the `.cmd` file.
2. Double-click `start-log-viewer.cmd`. Nothing needs installing.
3. A black window opens and your browser opens the viewer. It normally uses port 47801 but moves up to 47806 if that is taken. The window says where the viewer is, which log file it follows, and "Close this window to stop the log viewer."
4. The viewer follows your real log as it grows. It looks again every 3 seconds, and the line at the top says when it last read the log. New lines appear by themselves, and the place you were reading stays put.
5. To stop it, close the black window. (Ctrl+C in it works too.)
6. Optional: run `make-shortcut.ps1` (right-click, Run with PowerShell) once to put a "Velvet Log" shortcut with the lavender sparkle icon on your Desktop and in the Start menu. Run it again any time to refresh them; it never makes a second copy. The same sparkle is the browser tab icon.

The viewer opens in its own window with no tabs or address bar, using Microsoft Edge, or Chrome if there is no Edge; if neither is installed it opens in your normal browser.

While it follows your real log, it can send a desktop pop-up for a new line that is a blocker, is waiting on you, or is a finished picture (with its thumbnail); click "Turn on pop-ups" beside the note at the top to allow it once, and click a pop-up to open that row. At most 5 pop-ups come in any minute; the rest wait and arrive as one "N more things happened"; lines already in the log never pop up. Which moments pop up was Claude's choice and is open to your review.

Which file it follows: `C:\Projects\VelvetGalaxy\log\events.jsonl`. If that is not there, it tries `C:\Projects\life-sim-log\events.jsonl`, then the oldest home, `C:\Projects\life-sim\tools\whats-running\events.jsonl`. If you set `WHATS_RUNNING_EVENTS_FILE` to a file, it follows that one instead. If it cannot find a log yet, the viewer says "Can't find your log yet" and keeps looking. It only reads the log; it never changes it, and it writes nothing anywhere.

The viewer is only reachable from your own laptop, not from the network. When an update arrives with `git pull`, the viewer restarts itself in its own window and the open page reloads by itself; only if `start-log-viewer.cmd` itself changes (rare) the page asks you to close the black window and double-click it once.

Two quiet helpers. When a log has lines marked `"headline": true` (the finishing line of a real outcome such as a picture painted), the Log tab shows only those, plus warnings, blockers, lines waiting on you and stuck steps; "Show steps" beside the filters brings every line back and is remembered, with a count of how many steps are hidden. A log with no `headline` anywhere shows everything as before. A line about a picture (`thing_kind` `picture`, link ending in .png, .jpg, .jpeg, .webp or .gif) gets a small thumbnail at the end of its row and a larger one in its detail; click either to open it. Thumbnails need a web address, or a Windows path while the viewer runs from `start-log-viewer.cmd`, which serves pictures under `C:\Projects\` only; otherwise none is shown.

## The goal

One always-open window where Crimson can see what has happened to the work their AI chats produce, and what is waiting for them, by recognising it and not by reading it.

## What is tried now, and why

Version 2 showed who did what, in words. After using it, Crimson said "maybe I don't care who did something", and that the viewer is "for all the binary things that have happened: Did something get created or not? Did something get pushed to GitHub or not?" So version 3 was built around pieces of work, not around chats.

After using version 3, Crimson said the log itself "is actually in a spot that I feel decent about", but that the "For you" block at the top was "a little hard for me to read" and might be "a tab or something", shown "as a to-do list" that says "what the action is". So the window now has two tabs, **Log** and **To do**. All of this is a try, not a settled design.

### The Log tab

- **A line is a thing and what happened to it.** Time, a small icon for the kind of thing, its name, and one to three words such as "recorded", "on GitHub" or "rewritten". There is no Who column. Who did it is one click away, in the detail.
- **Seven kinds, one icon each:** recording, page, picture, tool, question, a game controller for something done in Unity, and an open book for research. Six more come from the game's event log: sound (a speaker), piece of the game (a puzzle piece), scenario (a flag), watch (an eye), browser (a globe) and job (two arrows swapping places, a hand-off between Claude and ChatGPT). A research line means a chat opened a research page: the thing is the page's name and the state is just the chat's title. Anything else gets a plain dot. Rest the mouse on an icon and a small label says what it is, straight away.
- **A name opens the thing.** Click a thing's name and its page, save or chat opens in a new browser tab. A name with nothing to open is plain words.
- **A thing's lines are linked.** Open a line and choose "Show its history" to see only that thing's lines, in order. A chip above the log says what is showing and takes you back.
- **Only trouble has colour.** A step that happened carries no mark. A step that failed is yellow with a cross, such as "✗ title failed". A blocker is red with the word BLOCKER.
- **A marker at the left edge of a line that is waiting on you.** A solid square means something is stuck until you look. A hollow circle means whenever you have time.
- **Four filters in one switch:** Everything, Warnings, Blockers, For you. Beside it, a row of the kind icons to show one kind, and a search box.
- **The detail is a small table:** Who, Where, Why or Detail, Rule, when it started, how long it took, Link. Empty ones are left out. Above it sit "Open" and "Show its history".
- **One row per step.** A step that wrote a line when it started and another when it finished shows as one row: how it ended, with "Started 09:14" in the detail. A step that started and never finished turns yellow and reads "stuck: " and its state.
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

## How to open it without following the real log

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
| `thing_kind` | `recording`, `page`, `picture`, `tool`, `question`, `unity` (done in Unity) or `research` (a chat read a research page; `thing` is the page's name, `state` is the chat's title) |
| `thing_id` | a short name that never changes. Lines with the same one are linked |
| `state` | what happened, in one to three words |
| `level` | `info`, `warning` (it failed) or `blocker` |

Optional extras:

| Field | What it holds |
| --- | --- |
| `who` | who did it. Shown only in the detail. Left out, `scaffold_name` is used, and failing that `scaffold` |
| `where` | where it happened, such as "GitHub: velvet-galaxy" |
| `message` | the reason behind the line, as one plain sentence. The detail shows it as "Why" on a warning or a blocker, and as "Detail" on a line that went fine |
| `detail` | the older name for the note behind the line. Still read. If a line has both, both show, `message` first |
| `rule` | the rule the step follows, as one plain sentence. Shown as "Rule" |
| `duration_ms` | how long a finished step took, in thousandths of a second. Shown in words, such as "took 40 seconds" |
| `link` | a web address or a full file path. Only those can be clicked, and a file path only when the viewer itself was opened from your disk. Clicking the thing's name opens it |
| `needs_you` | `true` when the line is waiting on you. It stays in the To do tab until it is resolved |
| `stuck` | `true` when something else cannot move until you look. Only used with `needs_you`. It puts the row under "Holding things up" |
| `resolves` | `true` when this line closes the open To do row with the same `thing_id` |
| `action` | the word the To do row starts with: `Decide`, `Review` or `Answer`. Left out, a question gets "Answer" and anything else gets "Review" |
| `todo` | the words to show after the action word in the To do tab, such as "which rule check goes first". Left out, the thing's name is used |
| `waiting` | one short sentence saying what is held up. Shown under the row in "Holding things up" |

Lines written by the game's event log (`tools/whats-running/Write-Event.ps1` in the game's repository) carry a few more fields, and the viewer reads them too:

| Field | What it holds |
| --- | --- |
| `kind` | `started`, `finished` or `checked-nothing-to-do` |
| `outcome` | on a finishing line: `ok`, `slow`, `blocked` or `skipped` |
| `run_id` | the same on a step's `started` line and its finishing line |
| `rule_id` | a short fixed id for the rule. Never shown |

- **How loud a line is.** `blocked` is a blocker. `slow` and `skipped` are warnings. A finishing line that does not say how it went is a warning. A written `level` can make a line louder than that, never quieter.
- **Which two lines are one step.** A `started` line and a finishing line with the same `run_id`. When they carry no `run_id`: the same `thing_id` and `rule_id`, where the finishing line is the very next line about that thing and that rule. The row shows the finishing line's state, time and level.
- **Stuck.** A `started` line with no finishing line stays a row of its own. For 10 minutes it reads as written. After that it is a yellow warning that reads "stuck: " and its state, and its detail says why: it started and never finished. The 10 minutes are counted up to the newest line in the log, not to the clock on the wall, so an old log looks the same whenever you open it.
- **Lost lines.** A line whose `rule_id` is `log.lines-lost` is about the log itself. It shows as a warning on a thing called "The log", with the plain dot.

A To do row opens the link on its own `needs_you` line. If that line has none, it opens the latest link any line of the same thing carries.

An example:

```json
{"time":"2026-12-09T22:57:33Z","thing":"Oh I am doing my record","thing_kind":"recording","thing_id":"rec-2026-12-09_17-55-54","state":"title failed","level":"warning","detail":"The recorder could not give this recording a title, so it kept your first words."}
```

## Older log files still open

A file in an older shape can still be opened: version 2's (actor and verb), version 1's (the made-up sample), and the what's-running shape from the game's repository. The viewer does its best: the thing is the chat or whatever was acted on, the kind is unknown so it gets the plain dot, and the state comes from the verb or the old status.
