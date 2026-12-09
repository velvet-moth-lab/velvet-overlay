# Planted faults: the answer key

Spoilers. The sample evening in the log viewer has five faults hidden in it on purpose. None of them is labelled in the log. The test is whether the viewer makes them easy to spot without being told.

Line numbers are lines of `sample-log.jsonl`. The times below are the times written in that file; the viewer moves the whole evening so that it ends about now, so the clock times on screen will differ. The first 56 lines are on screen when the page opens and the rest arrive one at a time, so faults 1, 3 and the tripwire in fault 4 only show up after the replay has run for a while.

## 1. A check that got stuck

**What:** The build for "Fix fishing" starts and never finishes.

**Where:** Line 64 (19:20:16): "Build started." for Fix fishing. There is no "finished" line for it anywhere after.

**How the viewer can reveal it:** Click "Fix fishing" in the strip at the top. Its last line is "Build started." and nothing follows. The strip itself also gives it away: the chat stays on "landing check" and the minutes beside it keep growing. Or pick "Build" in the automation list: every other build has a started line and a finished line.

## 2. A check that was skipped

**What:** "Wiki tidy-up" lands without ever having a key check.

**Where:** Lines 45 to 50 (18:56). The clash check and the build run, then the chat lands. There is no "Key check" line for this chat at all.

**How the viewer can reveal it:** Click "Wiki tidy-up" in the strip and read its landing: two checks, not three. Or pick "Key check" in the automation list: it has lines for four of the five chats that asked to land, and none for Wiki tidy-up.

## 3. A pass that checked nothing

**What:** A clash check passes after looking at no files.

**Where:** Line 71 (19:50:06): the clash check for "Research: drama" finishes fine, but what it examined is "compared 0 files, 0 clashes". The key check right after it scanned 6 files for the same work.

**How the viewer can reveal it:** The line looks normal until you click it and read "What it looked at". Searching for "0 files" finds it straight away. Picking "Clash check" in the automation list and opening each finished line shows the odd one out. This fault is the hardest to see, because what a check looked at is only shown after a click.

## 4. An automation that went silent

**What:** Backups run every 10 minutes at first, then stop for the rest of the evening while chats keep working.

**Where:** Backups run at lines 6-7 (18:05), 18-19 (18:15) and 22-23 (18:25). There are none after that. A tripwire catches it: line 57 (19:05), "3 chats working, no backup for 40 minutes", and again at line 68 (19:35), "no backup for 70 minutes".

**How the viewer can reveal it:** This one is meant to be caught, to show a tripwire working: the yellow "Tripwire: backups" warnings stand out by themselves. Searching for "backup", or picking "Backup" in the automation list, shows the last backup and the long gap after it.

## 5. A garbled line

**What:** One line of the file is cut off halfway through, as if it was only half written.

**Where:** Line 56 (19:03:10). It breaks off in the middle of the word "message".

**How the viewer can reveal it:** It shows as a yellow warning from "Log viewer" reading "Unreadable log line". Click it to see the raw text. Turning off INFO, or searching for "unreadable", finds it.

## Things in the sample that are not faults

These are ordinary events, there so the evening feels real:

- The key check holds "Chair model" because of a secret key, the chat says it is blocked, fixes it and lands on the second try.
- The build for "Chair model" is slow (6 minutes instead of 40 seconds) but passes.
- "Rooms mock-up" asks a question early on and gets an answer.
- A tripwire notices "Research: drama" has gone quiet; the chat answers a minute later.
- The clash check holds "Rooms mock-up" because it and "Wiki tidy-up" changed the same page, and the chat says it is blocked. The evening ends with that still unresolved.
- "Overview wording" ends the evening with a question for you.
