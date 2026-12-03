# Quests

Answers [Quests: see shared quests, what you could pick up, and plan where to quest together](https://github.com/Shtian/bff-wow/issues/369). Builds on owner-written records (`docs/adr/0001-owner-written-records-gossiped-by-server-time.md`) and Gossip's send timing (`docs/design/code-structure.md`). Domain vocabulary from `CONTEXT.md` (**Quest**, **Shared quest**, **Could pick up**, **Together mark**, **Quests (tab)**). The layout was picked from the prototype on branch `prototype/369-quests-tab` (`prototypes/quests-tab.html`, layout F, "Quest log").

## The idea in one line

Each Member's client shares the quest log of the Character they played last in their own record, and the Quests tab shows your log with the friends who have each quest, the quests you could pick up, and where to meet.

## Reading (own client only)

- `Quests.read(api, last)` in Core reads the log through the functions Snapshot hands it: `C_QuestLog.GetNumQuestLogEntries`, `C_QuestLog.GetInfo`, `C_QuestLog.IsPushableQuest` and `issecretvalue`. Headers are the game's zone headers; each quest keeps its ID, quest level, header and whether it can be shared in a party. Hidden quests and tasks (bonus objectives) are left out, and the log stops at 40, Forever's quest log limit.
- A value that reads secret, or a read that errors, keeps the last good log. Before the first good read of a session nothing is handed in, and the record keeps the log it has.
- Snapshot reads at start and on `QUEST_ACCEPTED`, `QUEST_REMOVED` and `QUEST_LOG_UPDATE`, and hands the log to `core:questLog(log)`. Reading the same log again isn't a change.
- Two optional deps work only for the viewer, like `itemLink`: `questTitle(id)` (the name in your client's language, nil until the game has loaded it, which asking starts, or false once the game says it has no such quest or 10 s pass without a name; Core then shows "Quest 155") and `questDone(id)` (`C_QuestLog.IsQuestFlaggedCompleted`). App redraws the panel on `QUEST_DATA_LOAD_RESULT`.

## Sharing

- A Member-level field `quests` in the own record, one log only, for the Character played last: `{ c = <GUID>, h = { "Westfall", "The Deadmines" }, q = { { id, level, header, shareable, together }, … } }`. Each header name is sent once and quests point at it (0 for a quest outside any header). Logging into another Character replaces the log.
- **"Later" urgency**, like professions: a change to the log rides the next send, within a minute. Toggling **Do this together** goes out right away.
- **Shape check:** a malformed log (not a table, more than 40 quests or headers, or a quest with a missing or wrong value in its first five places) is ignored for that Member, who then shows as unknown, with a note under the list. The record isn't checked for it, so the rest is kept and the field is relayed unchanged. Values after the fifth in a quest are ignored, so a later version can add a progress step without a protocol bump.
- **Together marks** are kept per Character in the Crew's slot (`questMarks`), so they survive a reload and a switch to an alt and back, and go into the stored log as its fifth value. A mark ends when its quest leaves the log. `setQuestTogether(id, on)` refuses a quest that isn't in your current log (`notInLog`).
- Not shared: quest names (each viewer's game names them), objective progress, finished quests, and marks for particular friends.
- **Cost:** a full 40-quest log adds about 240 bytes, one chunk, to a DATA, and no new kind of message (`quests_spec`).

## Rules

- **Who counts:** the Members the Roster shows, each once, with the Character their log belongs to ("Brannoc (alt)" when it isn't their Main).
- **Shared quest:** in your log and a friend's.
- **Could pick up:** in a friend's log, not in yours, not finished by your Character (`questDone`), and with a quest level from 6 below yours to 4 above (`Quests.PICK_BELOW`, `Quests.PICK_ABOVE`). The fixed band stands in for the game's grey and red quest ranges, which aren't checked on Forever for quests outside your log. A quest whose level reads 0 (unknown) is never offered.
- **A friend's side:** a quest of yours a friend doesn't have says "not in Bob's log", never that Bob needs it.

## Reads

- `quests(tab?)`: one tab of the view, ready to render. `tab` is `"flagged"`, `"yours"` or a Member's ID; anything else (or nothing) opens **Flagged** while any quest is flagged, else **Yours**.
  - `tabs`: the strip of tabs, **Flagged** and **Yours** (each with a `count`), then a tab per Member the Roster shows, in its order, with `online`, `unknown` (no log or an unreadable one) and tooltip lines. The open one has `on`.
  - `tab`: the tab shown.
  - `zones`: the quests by zone, each zone with `name`, `count`, `open` and `summary` segments for when it's closed. Zones go Together marks first, then shared quests (or, on a friend's tab, quests in your log, then quests you could pick up), then log order. A zone is `open` when the tab has 12 quests or fewer, when it holds a Together mark, when it's the zone you're in, or when the plan names it; the UI remembers a click until a reload. Each quest has its `who` segments (names in class colour, gold for a Together mark, dim for "only you" or "done"), `tip` lines, `inLog` when it's in your log, `faded` when you've done it, and "Loading…" until the name arrives.
    - **Flagged:** every quest a Member (you too) has marked, once, with who wants company and where you stand ("You and Bob want to do it together · in your log", "· you could pick it up · Bob can share it"). Zones are always open.
    - **Yours:** your log, with the friends who have each quest, and on each quest the `together` flag and its `flagTip`.
    - **A friend's tab:** their log, with where you stand on each quest ("in your log", "you could pick it up · Bob can share it", "done", or nothing when it doesn't suit your level), and who else has it in the tooltip. Closed zones sum up as "2 in your log · 3 to pick up".
  - `header` (a friend's tab): "Brannoc (alt) · level 23 · in Westfall", with "seen 2d ago" while offline.
  - `plan` (a friend's tab with a log): one short line, "Meet in Duskwood: 2 quests to do together, 1 wants company.", and `tip` lines: when you usually both play ("You both usually play Thu, 20–23"), when the zone will fit you or them ("Duskwood's quests fit Cat in 4 levels", "Bob is past Duskwood's quests"), and that a click goes to the zone. A zone counts their quests that are in your log or that you could pick up, whatever their level: a friend only has a quest that matters to them. Zones rank by quests that want company, then whether they suit you both, then how many. The hours come from `PlayTimes.togetherText`. `zone` is the zone to jump to; `whisper` and `invite` are there while they're online.
  - `note`: a line above the list: "No flagged quests yet…", "Bob hasn't shared a quest log yet.", "Couldn't read Bob's quest log.", or your own log not read yet or empty.
  - `empty`: "No one to quest with yet" alone in the Crew, or "No quests shared yet" while no friend has shared a log, with a count of your own.
- `rows()`: the Character whose log another Member shares carries `sharedQuestsText`, "2 quests in common", for the Character tooltip.

## Showing

**Quests tab:** a sidebar tab after Dungeons, `/bff quests` opens it. The toolbar is the strip of tabs: Flagged and Yours with their counts, then a chip per Member in class colour, with a dot while online, wrapping onto more lines in a big Crew. A friend's tab has a head under it: the header line, the plan line with Whisper and Invite, hovering it shows the details, clicking it opens and scrolls to the zone. The list scrolls: zone headings (click to open or close; a closed one shows its count and summary on the right) and a 22px line per quest with the flag (on Yours only; gold when marked), the level in the game's quest colours for your level (grey, green, yellow, orange, red), the name and the who segments on the right, capped at 58% of the width. Done quests show at 60%. Clicking a quest in your log opens the game's quest log at it (`QuestMapFrame_OpenToQuestDetails`); shift-clicking any quest links it in chat.

## Dev

`/bff sim` gives each simulated Member a log of 20 to 35 quests: some of your own, and the rest from a shared pool around your level, so friends share some with each other, with a Together mark on every other Member's first quest. `/bff sim crowd` adds 8 more simulated Members, for a Crew of 12 with you.

## Not in this

Objective progress (a follow-up), the Dungeons-tab badge, prerequisites and the minimum level to accept (the game doesn't expose them away from the quest giver), logs on every Character, finished quests, marks for particular friends, marking from the game's quest window, a setting to stop sharing, and Feed, While-you-were-away, toast or Pocket Camp entries.

## Still to check in game

Whether any quest-log read returns a secret value in instances or combat, whether `C_QuestLog.GetInfo` lists quests under a collapsed header, and how long names take to load for quests outside your log.
