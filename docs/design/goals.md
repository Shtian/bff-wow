# Crew goals

Answers [Crew goals: built-in goal tracks, a Goals tab and a Feed entry when reached](https://github.com/Shtian/bff-wow/issues/51), with the profession tracks from [#100](https://github.com/Shtian/bff-wow/issues/100) Types caught from [#139](https://github.com/Shtian/bff-wow/issues/139) and Rares slain from [#190](https://github.com/Shtian/bff-wow/issues/190). Builds on the Feed (`docs/design/feed.md`) and toasts (`docs/design/toasts.md`). Domain vocabulary from `CONTEXT.md` (**Crew goal**, **Crew levels**).

## The idea in one line

Each client works out seven built-in goal tracks from the Member records it already holds, remembers which rungs it has seen reached, and adds one Crew-wide Feed entry when a new rung is reached. Goal tracks add no record fields and no sync change; clears, the other kind of trophy, do (`docs/design/trophies.md`).

## Tracks and rungs

| Track | Progress | Rungs |
|---|---|---|
| **Crew levels** | Each Member's highest Character level, summed. Alts don't add to it. | 50, 100, 150, … for ever |
| **Everyone at level N** | Reached when every Member has a Character at N or above (the lowest of the Members' highest levels). | 10, 20, 30, … then max level itself, and the track is complete |
| **Crew deaths** | Deaths over every Character of every Member, summed. | 25, 50, 100, 250, 500, 1000, 2500, … |
| **Every profession in the Crew** | Which of the twelve professions (the nine main ones, cooking, fishing, first aid) at least one Character has, by skill line. | each profession, complete when all twelve are reached |
| **Crew skill** | Base skill over every profession of every Character, summed. | 500, 1000, 2500, 5000, 10000, … for ever |
| **Everyone a Journeyman** | Like Everyone at level N: the lowest, over Members, of each Member's best base skill in any profession on any Character. | 75 Apprentice, 150 Journeyman, 225 Expert, then 300 Artisan, and the track is complete |
| **Types caught** | The counted types of Catch anyone has caught (`docs/design/catches.md`). Extras and unlisted catches never count. | 10, 20, 30, 40, then every type (46), and the track is complete. The steps are fixed; only the last follows the list |
| **Rares slain** | The listed Rares anyone has slain (`docs/design/rares.md`). Unlisted rares never count. | 5, 10, 20, then every Rare (30), and the track is complete. The steps are fixed; only the last follows the list |

The profession tracks count Alts and every profession. A Character whose professions are unknown (its client never shared them) adds nothing, so a Member none of whose professions are known has a best of 0: Everyone a Journeyman waits for them rather than being reached by whoever shared first.

**Who counts:** every Member your Roster could show: you, and everyone held who hasn't Left. Removed Members aren't held, so they don't count; Remove is local, so progress is per client. A Member with no Characters yet doesn't count. All-time, from the records as they are.

**No ranking.** Nothing names or credits a Member: no per-Member numbers, no top contributor.

## Reaching a rung

- Core checks the tracks whenever a record changes: your own Character, DATA from others, and Remove.
- Reached rungs are kept in `db.goals` (account-wide) with when they were reached. A reached rung **stays reached** even if progress drops (a level-1 Member joins, someone is Removed); the track just moves on to the rung above the highest reached.
- A newly reached rung makes **one Crew-wide Feed entry**, kind `goal`, with no Member: "The Crew reached 300 Crew levels!", "Everyone in the Crew has a Character at 20!" ("… at max level!" for the last rung), "The Crew has died 100 times together!", "The Crew has an Engineer now!" ("… has every profession!" for the twelfth), "The Crew has 2,500 profession skill together!", "Everyone in the Crew is a Journeyman at something!", "The Crew has caught 30 types of fish" ("… every type of fish" for the last step). It's highlighted in gold like max level and joined, has no Reaction, and goes the usual ways: chat line, toast (same sound and settings), or While you were away when it arrives while settling or with both off.
- Several rungs crossed at once (after being away) are each recorded, but make **one entry per track**, for the highest. For Every profession, the entry names each profession newly had: "The Crew has an Engineer, a Cook and a First Aider now!".
- **Only progress is news.** A rung reached because *who counts* changed (a Member first seen after the baseline, one Leaving or coming back, one you Remove, or a Character's professions first known: a first share or a new Character) is recorded quietly, with no entry. Like the Feed's first sight of a Member, a new Member's levels aren't something the Crew did together, and a toast celebrating someone leaving would read wrong.

### Silent baseline

The first time a client has goals in a Crew (this feature's first run, or after joining a Crew), the rungs already passed are recorded as reached, with no Feed entry or toast. Like the first sight of a Member in the Feed.

The baseline is taken once, **when the first sync has settled** (the Feed's rule: 10 s with no new DATA, or 30 s after the link came up; `Core/Settle.lua`). Until then nothing is recorded: right after joining, only part of the Crew's records may have arrived, and Everyone at level N would look reached when it isn't. The Trophies tab shows nothing reached until then.

**A track added later** takes its own baseline. A client whose baseline was taken before the track shipped has no saved rungs for it, so `Goals:load` marks it in `db.goals.late`. The track records nothing until sync next settles, then its rungs already passed are recorded quietly. The mark is saved, so a reload before that doesn't lose it. The other tracks go on as usual meanwhile. This keeps a Crew that already has catches from getting news when Types caught ships.

**Leaving the Crew**, or starting or joining one, clears `db.goals`, so a new Crew gets its own baseline.

## Trophies tab

The first tab below the Play Times divider, drawn by `UI/TrophiesTab.lua`. It scrolls within the panel's fixed height. `/bff trophies` opens it (`/bff goals` too, as a hidden alias). A **trophy cabinet** ([#119](https://github.com/Shtian/bff-wow/issues/119)): every rung reached stays visible, as a medal. Top to bottom:

- **Latest win:** the newest trophy in an Ember Gold framed plate, worded like its Feed entry ("The Crew reached 150 Crew levels!"), its date, and how many other trophies are **unseen** (below): "Latest win · 3 Nov · 2 more since you last looked". Nothing is counted the first time.
- **Trophy shelf:** every reached rung as a medal, newest first: the track's icon (the profession's own for Every profession in the Crew), its value ("150", "Journeyman", "Engineering") and date. One row shows up to seven of the newest medals, as many as fit. The **See all** button in the heading shows the total. Names wrap to two lines. Hover shows the track, the value and the date.
- **Working on:** a tile per track, in the order below: its icon, name, big progress numbers ("212 / 250", "3 / 5 Members" for the Everyone tracks: a count, so no Member's own level shows), a bar towards the next rung, and "2 reached · last 3 Nov" or "Not reached yet". Two columns, one below 460px of inner width (the panel's minimum, 460×460). Everyone at level N once max level is reached, Everyone a Journeyman at 300 and Every profession with all twelve show "Complete" and a full gold bar. Every profession's tile names the professions nobody has yet on hover.
- **Trophy cabinet**, opened from See all in the same tab, with a Back button: "Goals reached N", then each track that has reached rungs, its medals oldest first, so a track reads as a progression. Leaving the tab closes it.

Track names: "Crew levels", "Everyone at level 30" (the next rung; "Everyone at a level" in the cabinet), "Crew deaths", "Every profession in the Crew", "Crew skill", "Everyone a Journeyman" (the next rank; "Everyone at a rank" in the cabinet), "Types of fish caught" ("Types caught" in the cabinet), "Rares slain". Their medals read "30 types" and "Every type", "5 Rares" and "Every Rare".

**Unveil** ([#237](https://github.com/Shtian/bff-wow/issues/237)). When the tab opens on unseen trophies, they're unveiled once, so a trophy feels like an event rather than another row:

- **Unseen:** a trophy that isn't quiet and reached this client after the tab was last opened (before this visit). It goes by when it arrived, not the trophy's own time, so a clear that syncs days late is still unseen. None is unseen the first time the tab is opened.
- **The latest win's medal stamps in** if it's unseen: from 1.25× and clear to its size, over 0.3 s, easing out. As it lands, a wide soft gold band (110 px, `Skin.sweep`) sweeps the plate left to right over 0.6 s, and one sound plays on the Master channel like toasts: Core's `unveilSound()` (`UI_LEGENDARY_LOOT_TOAST`), none when the toast sound is "None".
- **Every other unseen medal on the shelf shines:** its edge flares gold and fades over 0.45 s (`Skin.shine`), newest first, 0.15 s apart, from when the stamp lands. They start at once when the latest win isn't unseen.
- It plays **once a visit**, on its first draw. Redraws within the visit (a record arriving, a resize) don't replay it, and coming back with nothing new plays nothing. Trophies behind See all and in the cabinet don't animate. Leaving the tab, hiding the panel or opening See all stops it, leaving everything in its final state. A redraw that moves another trophy onto a shining medal ends that shine. A visit that opens on the cabinet (the panel was hidden there) unveils nothing.
- Chosen from prototypes of three stamps (1.15× over 0.25 s, 1.25× over 0.3 s, 1.4× with an overshoot over 0.35 s), three sweeps (narrow and bright, wide and soft, none) and three shines (a glint across the icon, the edge pulse, a brief brighten). The middle stamp and the wide soft sweep mark the win without shouting over the plate's words. The edge pulse stays on the medal's frame, so the icon stays readable, and it reads as gold news on a medal whose edge is otherwise its tier's colour.
- The animations are `Skin.stamp`, `Skin.sweep` and `Skin.shine`, built on `CreateAnimationGroup`. They're generic, so other tabs can reuse them. TrophiesTab plays them and tracks whether this visit has unveiled. `leave(closed)` resets that, on another tab or with the panel hidden (`closed`); only another tab also shuts the cabinet.

**Empty state.** Before the silent baseline has settled, the tab shows "Counting up the Crew" where the latest win and shelf would be; with it settled and nothing reached, "No trophies yet". Working on shows either way.

**Colour** (DESIGN.md, the Trophy Colours Rule): track hues reuse the Feed kinds (green for Crew levels and Everyone at level N, red for Crew deaths, violet for the profession tracks, blue for Types caught, red for Rares slain) on the track icon's edge and the bar. A medal's tier is WoW's item quality by how many rungs its track has reached: 1st–2nd uncommon, 3rd–4th rare, 5th–6th epic, 7th on legendary; Every profession's are all rare. Gold stays news: the latest-win plate, and the value of a rung reached in the last 3 days (**fresh**). A rung recorded quietly (the silent baseline, or who counts changing) is never fresh, and isn't counted in "since you last looked"; which rungs were quiet is kept in `db.goals.quiet`.

## In Core

- **Goals** (`Core/Goals.lua`): the ladders, progress from a list of records, the saved reached rungs, the baseline and the tab's rows. Pure; tested through Core and directly for the ladders.
- **Feed** turns reached rungs into `goal` entries (`Feed:goalsReached`), and While you were away lists them on their own as `summary.goals` (`{ text, time }`, newest first), shown under "Crew goals" in gold.
- **Core:** `goals()` for the Working on tiles: a row per track, with `reached` (how many rungs it has) and `last.date` ("3 Nov"). `trophies()` for the rest: `{ settled, count, goalsReached, shelf (newest first), cabinet ({ track, title, trophies } per track with any, oldest first), dungeons and raids (the clears' grids, `docs/design/trophies.md`), latest, sinceSeen }`, a trophy being `{ track, title, rung, label, text (its Feed entry's), time, date, quality, fresh, arrived, unseen, icon }`. Core decides each trophy's quality, whether it's fresh and whether it's unseen; Skin maps them to colours. `arrived` is when it reached this client: a rung's time, or a clear's or Rare kill's `seen`. `openTrophies()` on every draw of the tab and `leaveTrophies()` when it's left make a **Goals visit**, like the Feed's: `unseen` compares `arrived` with the tab's previous opening, through the visit, and `sinceSeen` counts the unseen trophies besides the latest. When the tab was last opened is kept in `db.goals.seen`, so a new Crew starts again. `feedEntry` and `awaySummary` carry goal entries as they do others.

Clears are trophies too: see `docs/design/trophies.md`.

## Dev

The `/bffdev` console's **Goal** button makes the first simulated Member online die as often as the Crew needs to reach the next Crew deaths rung. `/bffdev toast` includes a sample goal toast. `/bffdev unveil [days]` opens the Trophies tab as if it was last opened that many days ago (7 by default), so the Trophies that reached you since unveil again: run it again to replay.

## Not in this

Custom or Member-proposed goals, deadlines, Competitions or any ranking, a goal strip on the Roster, and tracks needing data not in records (gold, zones, play time).
