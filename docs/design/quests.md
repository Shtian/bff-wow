# Quests

Answers [Quests: see shared quests, what you could pick up, and plan where to quest together](https://github.com/Shtian/bff-wow/issues/369). Builds on owner-written records (`docs/adr/0001-owner-written-records-gossiped-by-server-time.md`) and Gossip's send timing (`docs/design/code-structure.md`). Domain vocabulary from `CONTEXT.md` (**Quest**, **Shared quest**, **Doable together**, **Could pick up**, **Together mark**, **Quests (tab)**). The layout was picked from the prototype on branch `prototype/369-quests-tab` (`prototypes/quests-tab.html`, layout F, "Quest log").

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
- **Doable together:** a shared quest whose two Characters meet the Can play rule (within 3 levels).
- **Could pick up:** in a friend's log, not in yours, not finished by your Character (`questDone`), and with a quest level from 6 below yours to 4 above (`Quests.PICK_BELOW`, `Quests.PICK_ABOVE`). The fixed band stands in for the game's grey and red quest ranges, which aren't checked on Forever for quests outside your log. A quest whose level reads 0 (unknown) is never offered.
- **A friend's side:** a quest of yours a friend doesn't have says "not in Bob's log", never that Bob needs it.

## Reads

- `quests(selected?)`: the whole tab, ready to render:
  - `with`: the "With" picker, `everyone` and a chip per Member with `on`, `online`, `unknown` (no log or an unreadable one) and tooltip lines.
  - `selected`: the pick after dropping Members who aren't shown. `Core.selectQuests(selected, memberIds, add)` gives the pick after a click, as on the Dungeons tab.
  - `plan` (only with a pick): one short line, "Meet in Duskwood: 2 quests to do together, 1 wants company. Bob is in Westfall.", and `tip` lines for its tooltip: when you usually play together ("You both usually play Thu, 20–23"), when the zone will fit you or a picked Member ("Duskwood's quests fit Cat in 4 levels", "Bob is past Duskwood's quests"), why a picked Member's quests are greyed, and that a click goes to the zone. A zone counts the quests a picked Member has that are yours or that you could pick up; it says "quests to do together" for those whose holder meets Can play, else "shared quests". Zones rank by quests that want company, then whether they suit you and everyone picked, then quests doable together, then shared quests. The hours come from `PlayTimes.togetherText`. `zone` is the zone to jump to; `whisper` and `invite` are there while exactly one picked Member is online.
  - `sections`: **YOUR QUESTS** and **CREW'S QUESTS** (the quests you could pick up), each with its zones in one shared order (Together marks first, then quests doable together, then the order of your log) and each quest with its finished `who` segments (names in class colour, gold for a Together mark, dim for "only you" or "not in Bob's log", `far` past Can play), `tip` lines, `far` and `faded` flags, "Loading…" until the name arrives, and on your own quests the `together` flag and its `flagTip`. Your quests no friend in view has (none of the Members picked, or no one), and that you haven't marked, are kept apart in `rest`: its own zones and a `text`, "12 only in your log" or "3 not in Bob's log". Within a zone: Together marks, then doable together, then shared but too far, then only yours; then by level.
  - `notes`: a line per Member whose log couldn't be read.
  - `empty`: "No one to quest with yet" alone in the Crew, or "No quests shared yet" while no friend has shared a log, with a count of your own.
- `rows()`: the Character whose log another Member shares carries `sharedQuestsText`, "2 quests in common", for the Character tooltip.

## Showing

**Quests tab:** a sidebar tab after Dungeons, `/bff quests` opens it. The toolbar is the "With" picker: Everyone, or a chip per Member in class colour (click picks one, shift-click adds, Everyone drops the pick). With a pick, the plan line sits under it with Whisper and Invite; hovering it shows the details, clicking it scrolls to the zone. The list scrolls: section labels (click one to hide or show the section; remembered until a reload), zone headings, and a 22px line per quest with the flag (your quests only; gold when marked), the level, the name and the names on the right, capped at 58% of the width. Under your quests, a "+ 12 only in your log" line folds away the quests no one else has, closed until clicked. A friend too far is shown at 75%, quests no picked Member has at 60%, and gold is only for Together marks.

## Dev

`/bff sim` gives each simulated Member a log: some of your own quests and a few around your level, with a Together mark on every other Member's first quest.

## Not in this

Objective progress (a follow-up), the Dungeons-tab badge, prerequisites and the minimum level to accept (the game doesn't expose them away from the quest giver), logs on every Character, finished quests, marks for particular friends, marking from the game's quest window, a setting to stop sharing, and Feed, While-you-were-away, toast or Pocket Camp entries.

## Still to check in game

Whether any quest-log read returns a secret value in instances or combat, whether `C_QuestLog.GetInfo` lists quests under a collapsed header, and how long names take to load for quests outside your log.
