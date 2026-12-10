# The log

The live page is at https://claude.ai/artifact/RvhYbZdjwFaeeb5C5Hk6Cr. This file is a copy taken on Dec 9, 2026.

**Status:** prototype built, not yet tried by Crimson. **Written by:** Claude helpers. **Reviewed by:** Crimson, not yet.

## Goal

Crimson can see what their chats and automations are doing and why. "I don't feel confident running that in an automated way until I understand what it's doing."

## Hypothesis

One log that everything writes to, and one window that only reads it. In Crimson's words: "the whole thing that I want out of a visualizer, like a studio visualizer, is that it's just a log viewer."

## Personal hypothesis

Claude's, with a grain of salt. A broken automation writes nothing, so a log that automations write about themselves looks calm when one breaks. The watcher matters as much as the viewer. This came from a panel of four separate helpers.

## How a line reaches Crimson

1. Something happens → 2. It writes one line → 3. The watcher checks the clock → 4. The viewer shows it → 5. Crimson filters and acts

1. **Something happens.** A chat or an automation does a thing.
2. **It writes one line.** The line goes to the one shared log, with a level.
3. **The watcher checks the clock.** Code, not a chat, turns silence into a line.
4. **The viewer shows it.** Each line is red, yellow or grey. The viewer only reads.
5. **Crimson filters and acts.** Crimson picks what to look at and decides what to do.

## Rules we agree on

- **Three levels, like Unreal.** *"Red would be blockers or big issues. Yellow is warnings. Gray is just information."*
- **A blocked chat is red.** *Crimson confirmed this.*
- **Every chat's status uses the same levels.** *"I want to see our chat statuses, not just you, but Fable."*
- **The Unity log stays out.** *"I want you to handle the Unity log."*
- **Watches are run by code, not by a chat.** *"Code should be managing it."*
- **Automations always appear, in a quieter colour.** *"scaffolds always appear."*
- **The first version is text only.** *"It could literally just be a text-based log viewer."*
- **The window only reads from the workings.** *A standing project rule of Crimson's.*
- **An image generation is logged with a link to the picture.** *Crimson asked for the link.*
- **A blocked chat's line links to that chat.** *"I want to be able to click a link and open up that chat."*

## Proposed rules

| Rule | Why | Impact | Scope |
| --- | --- | --- | --- |
| One log format for everything. The "what's running" tool's event log is that format. | *Two formats would mean two windows.* | Medium | High |
| A skipped check shows yellow. | *A skipped check that looks calm is how broken automation hides.* | High | Low |
| A line that cannot be read is shown, never dropped. | *A damaged log should be visible.* | Medium | Low |
| A written level can make a line louder, never quieter. | *Nothing should be able to hush a blocker.* | Medium | Low |
| Actions from the log are added one at a time, each with Crimson's yes. | *It changes the rule that the window only reads.* | High | High |
| Crimson ends up with one window, not the "what's running" page plus this viewer. | *One place to look.* | High | Medium |

## First test

- **The job:** Crimson tries the [prototype](https://claude.ai/artifact/Gmngr6dk6C1kuLdceX4bbB), a text-only viewer running on a made-up evening with hidden faults.
- **It passes if** Crimson spots the faults without being told where they are.

## Stages

| Stage | Feels done when (Claude's draft, for Crimson to replace) | Success criteria |
| --- | --- | --- |
| **Prototype** | A throwaway viewer has taught us what a text log can show. | [x] A text-only viewer runs on a made-up evening with hidden faults.<br>[ ] Crimson spots the faults unprompted. |
| **Minimum testable** | The core works: real lines reach the viewer. | [x] The viewer reads the real log format.<br>[x] A watcher runs on Crimson's PC, with a settings file.<br>[ ] An automation writes real lines.<br>[ ] The viewer follows the real log live. |
| **Minimum usable** | Crimson can understand what every chat and automation is doing. | [ ] Every chat writes its status.<br>[ ] An image line links to the picture.<br>[ ] A blocked chat's line opens that chat. |
| **Minimum lovable** | Crimson uses it day to day and finds it useful, not frustrating. | [ ] The two tools are one window.<br>[ ] Crimson kept it open through a normal week of work. |
| **Polish** | It is lovely to watch. | [ ] Crimson has chosen what would make it lovely. |

## Later

- A "waiting on you" filter that lists every finished page or result with a link.
- Pictures on top of the same log, such as a flow board.
- The viewer and Crimson's draw-on-screen overlay as one thing they launch.
- The bigger framing: "a creative logic engine that can manage all of your agentic workflows".

## Open questions

1. How late does a watch have to be before yellow turns red?
2. Which watches come first after "work reaches GitHub"?
3. What is the first action Crimson would trust the log with?
4. Can cloud chats be listed as well as chats on the PC?
