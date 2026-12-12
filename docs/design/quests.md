# Quests

Answers [Quests: see shared quests, what you could pick up, and plan where to quest together](https://github.com/Shtian/bff-wow/issues/369). Builds on owner-written records (`docs/adr/0001-owner-written-records-gossiped-by-server-time.md`) and Gossip's send timing (`docs/design/code-structure.md`). Domain vocabulary from `CONTEXT.md` (**Quest**, **Shared quest**, **Could pick up**, **Together mark**, **Quests (tab)**). The layout was picked from the prototype on branch `prototype/369-quests-tab` (`prototypes/quests-tab.html`, layout F, "Quest log").

## The idea in one line

Each Member's client shares the quest log of the Character they played last in their own record, and the Quests tab shows each friend's log with where you stand on each quest, your own log with the friends who have each quest, and the quests someone has flagged to do together.

## Reading (own client only)

- `Quests.read(api, last)` in Core reads the log through the functions Snapshot hands it: `C_QuestLog.GetNumQuestLogEntries`, `C_QuestLog.GetInfo`, `C_QuestLog.IsPushableQuest` and `issecretvalue`. Headers are the game's zone headers; each quest keeps its ID, quest level, header and whether it can be shared in a party. Hidden quests and tasks (bonus objectives) are left out, and the log stops at 40, Forever's quest log limit.
- **Steps:** each quest also gets a step, 0 to 4 in quarters, from `C_QuestLog.GetQuestObjectives` and `C_QuestLog.IsComplete`: the average of each objective's done / needed, rounded down, and never 4 (ready to turn in) until the game says the quest can be turned in, so a rounding error never shows it early. A quest that needs one item goes from 0 to 4. An objective without a count counts its `finished` flag as 0/1 or 1/1. A quest the game says can be turned in is 4 whatever its objectives read; otherwise a quest with no objectives has no step. Missing or malformed objective data leaves that quest's step unset, and secret objective data keeps the quest's step from the last good read (unset before one), as a secret value in the log keeps the last good log; the quest itself is kept either way. The read keeps each quest's exact counts too, for your own client only.
- A value that reads secret, or a read that errors, keeps the last good log. Before the first good read of a session nothing is handed in, and the record keeps the log it has.
- Snapshot reads at start and half a second after `QUEST_ACCEPTED`, `QUEST_REMOVED` or `QUEST_LOG_UPDATE` (a burst of them makes one read), and hands the log to `core:questLog(log)`. Reading the same log again isn't a change. An empty read at start is skipped, as the log can read empty until the game's first `QUEST_LOG_UPDATE`. `QUEST_REMOVED` also tells `core:questRemoved(id)` that a quest was handed in or abandoned.
- Three optional deps work only for the viewer, like `itemLink`: `questTitle(id)` (the name in your client's language, nil until the game has loaded it, which asking starts, or false once the game says it has no such quest or 10 s pass without a name; Core then shows "Quest 155"), `questTag(id)` (the tag of a dungeon or raid quest in your client's language, from `C_QuestLog.GetQuestTagInfo`, filtered by `Enum.QuestTag`'s Dungeon and Raid; nil for any other quest, and asking starts loading the quest when the game has no tag info yet) and `questDone(id)` (`C_QuestLog.IsQuestFlaggedCompleted`). App redraws the panel on `QUEST_DATA_LOAD_RESULT`.

## Sharing

- A Member-level field `quests` in the own record, one log only, for the Character played last: `{ c = <GUID>, h = { "Westfall", "The Deadmines" }, q = { { id, level, header, shareable, together, step }, … } }`. Each header name is sent once and quests point at it (0 for a quest outside any header). Logging into another Character replaces the log.
- **"Later" urgency**, like professions: a change to the log rides the next send, within a minute. A step change is a change to the log, so it never sends on its own. Toggling **Do this together** goes out right away.
- **Shape check:** a malformed log (not a table, more than 40 quests or headers, or a quest with a missing or wrong value in its first five places) is ignored for that Member, who then shows as unknown, with a note on their tab. The record isn't checked for it, so the rest is kept and the field is relayed unchanged. The sixth value, the step, is optional and must be 0 to 4 when present; clients from before it ignore everything after the fifth, so it needed no protocol bump. A missing step means unknown and shows nothing. Values after the sixth are ignored.
- **Together marks** are kept per Character in the Crew's slot (`questMarks`), so they survive a reload and a switch to an alt and back, and go into the stored log as its fifth value. A mark ends when the quest is handed in or abandoned (`questRemoved`) or reads as done (`questDone`), never because a read missed the quest: a partial read (at login, or with a header collapsed) leaves it out of the shared log until it's back, mark and all. `setQuestTogether(id, on)` refuses a quest that isn't in your current log (`notInLog`).
- Not shared: quest names and tags (each viewer's game names them), exact objective counts (only the step), finished quests, and marks for particular friends.
- **Cost:** a full 40-quest log adds about 280 bytes to a DATA (about 40 of them its steps), one or two chunks depending on where the record already ends, and no new kind of message (`quests_spec`).

## Rules

- **Who counts:** the Members the Roster shows, each once, with the Character their log belongs to ("Brannoc (alt)" when it isn't their Main).
- **Shared quest:** in your log and a friend's.
- **Could pick up:** in a friend's log, not in yours, not finished by your Character (`questDone`), and with a quest level from 6 below yours to 4 above . The fixed band stands in for the game's grey and red quest ranges, which aren't checked on Forever for quests outside your log. A quest whose level reads 0 (unknown) is never offered.
- **A friend's side:** a quest of yours no friend has says "only you" on Yours, never that a friend needs it; their finished quests can't be known.

## Reads

- `quests(tab?)`: one tab of the view, ready to render. `tab` is `"flagged"`, `"yours"` or a Member's ID; anything else (or nothing) opens **Flagged** while any quest is flagged, else **Yours**.
  - `tabs`: the strip of tabs, **Flagged** and **Yours** (each with a `count`), then a tab per Member the Roster shows, in its order, with `online`, `unknown` (no log or an unreadable one) and tooltip lines. The open one has `on`.
  - `tab`: the tab shown.
  - `zones`: the quests by zone, each zone with `name`, `count`, `open` and `summary` segments for when it's closed. Zones go Together marks first, then shared quests (or, on a friend's tab, quests in your log, then quests you could pick up), then log order. A zone is `open` when the tab has 12 quests or fewer, when it holds a Together mark, when it's the zone you're in, or on a friend's tab the zone they're in; the UI remembers a click until a reload. Each quest has its `who` segments (names in class colour, gold for a Together mark, dim for "only you" or "done"), `tip` lines, `inLog` when it's in your log, `progress` (below), `faded` when you've done it, "Loading…" until the name arrives, and `tag` ("Dungeon", "Raid") once it has, which the UI shows dimmed after the title.
    - **Flagged:** every quest a Member (you too) has marked, once, with who wants company and where you stand ("Bob wants to do it together · in your log", "Bob wants to do it together · Bob can share it"; on a quest you flagged too, "You and Bob want to do it together" alone). Zones are always open.
    - **Yours:** your log, with the friends who have each quest, and on each quest the `together` flag and its `flagTip`. The tooltip words each friend's step ("Ann: Ann · level 22 · a quarter done") and adds your exact count, "You: 6/10, 1/4" ("You: ready" once it can be turned in), when some friend has a step.
    - **Steps** stay out of the `who` words, so a row reads as it did before steps ("Ann, Cat", "in your log") and a friend's name isn't repeated on their own tab. A row where a friend holding the quest has a step carries `progress = { step }`, the furthest step among the friends holding it (the friend whose tab it is, on their tab). Your own progress is only in the tooltip, as exact counts. A friend on an older BFF sends no step, so their rows have no `progress`. On a friend's tab the tooltip starts "Ann: halfway" and adds "You: 6/10".
    - **A friend's tab:** their log, with where you stand on each quest ("in your log", "done", "Bob can share it" on a quest you could pick up that they can share in a party, or nothing; most of a friend's log is something you could pick up, so that alone isn't worded on the row, only in the tooltip), and who else has it in the tooltip. Closed zones sum up as "2 in your log · 3 Bob can share".
  - `header` (a friend's tab): "Brannoc (alt) · level 23 · in Westfall", with "seen 2d ago" while offline.
  - `whisper` and `invite` (a friend's tab, while they're online).
  - `empty` (Flagged, while nothing is flagged): the empty state's words, "The board is bare" and "Flag a quest on the Yours tab to tell the Crew you'd like company."
  - `note`: a line above the list: "Bob hasn't shared a quest log yet.", "Couldn't read Bob's quest log.", and on Yours "No one else in the Crew yet…", "No friend has shared a quest log yet…", or your own log not read yet or empty. Yours still lists your log alone in the Crew.
- `rows()`: the Character whose log another Member shares carries `sharedQuestsText`, "2 quests in common", for the Character tooltip.

## Showing

**Quests tab:** a sidebar tab after Dungeons, `/bff quests` opens it. The toolbar is the strip of tabs: Flagged and Yours with their counts, then a thin divider and a chip per Member in class colour, with a dot while online. In a big Crew the friends wrap onto more lines under the first friend, so Flagged and Yours stand apart (back to the left edge only when the panel is too narrow to leave them room). A friend's tab has a head under it: the header line, with Whisper and Invite while they're online. Chips aren't greyed for an offline friend or one without a log: the dot and the tooltip say so. The list scrolls: zone headings styled as section labels, "- THE BARRENS 3" in small capitals with a fading rule, so they stand apart from quest names (click to open or close; a closed one shows its summary on the right) and a 22px line per quest with the flag (on Yours only; gold when marked), the level in brackets at the name's size, "[38]", in the game's quest colours for your level (grey, green, yellow, orange, red), as the quest log shows it, the name and the who segments on the right, capped at 58% of the width. A row's `progress` draws in a fixed slot at the right end, so the bars line up down the list: a 28×4 Bar Track with Bar Fill to the step's quarter (empty at 0, full when ready to turn in, never gold, since a friend's progress isn't news). It shows friends only: a mark for your own step on top was hard to read without explaining. The who segments sit 8px left of the slot, on every row of a list where any row has a bar, so the words line up too. Done quests show at 60%. An empty Flagged tab shows the Empty state (DESIGN.md) with the notice board vignette and Core's `empty`. Clicking a quest in your log opens the game's quest log at it (`QuestMapFrame_OpenToQuestDetails`); shift-clicking any quest links it in chat.

## Dev

`/bff sim` gives each simulated Member a log of 20 to 35 quests, each with a step (on a quest from your log, worked out from your own objective counts, so a quest that needs one item shows 0 or 4), some of your own, and the rest from a shared pool around your level, so friends share some with each other, with a Together mark on every other Member's first quest. `/bff sim crowd` adds 8 more, 12 simulated Members in all.

## On the Dungeons tab

`Quests.byHeader(rows, logs, title)` groups every shared log's quests by their quest-log header, each with its title and who has it, for the Dungeons tab's count of quests per dungeon (`docs/design/dungeons.md`, Quests for it).

## Not in this

The "where to go together" strip ("Bob is almost done in Duskwood"), prerequisites and the minimum level to accept (the game doesn't expose them away from the quest giver), logs on every Character, finished quests, marks for particular friends, marking from the game's quest window, a setting to stop sharing, and Feed, While-you-were-away, toast or Pocket Camp entries.

## Still to check in game

Whether any quest-log read returns a secret value in instances or combat, whether `C_QuestLog.IsComplete` is true exactly when a quest can be turned in on Forever, whether `C_QuestLog.GetInfo` lists quests under a collapsed header, and how long names take to load for quests outside your log.
