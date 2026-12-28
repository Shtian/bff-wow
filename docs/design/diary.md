# The Diary

**Status:** built (#497). **Diary** in `CONTEXT.md`: what a client keeps for good about the Crew's time together, on that computer only.

## The idea in one line

BFF writes down, day by day, where the Crew's Characters went, what they reached and which dungeons they cleared together, and never throws it away.

## Why now

BFF is built to show what's going on, so most of it is replaced or deleted. What is gone can't be worked out later. It was collected first, since every day without it is lost. [Our story](our-story.md) is what shows it.

| What | Kept for good today? | Diary |
|---|---|---|
| First clear of each dungeon and raid, with everyone credited | Yes, in the record and as a Trophy | |
| **Every later clear:** when, and who was there | **No.** Later clears only add names to the first | Yes |
| **Zones visited** | **No.** Only the latest spot | Yes |
| **Levels, max level, deaths, new Characters** | **No.** In the Feed for 30 days or 200 entries | Yes |
| **Professions learned, milestones and maxed** | **No.** Same | Yes |
| **A Member who left** | **No.** Their record becomes an empty tombstone | Yes, their last record |
| First kill of each Rare, first catch of each fish | Yes, in the record | |
| Crew goals and when they were reached | Yes, in `goals` | |
| When someone joined | Yes, `joinedAt` | |

Not in the Diary: Spares given, Reactions, Legacy Points over time, quests, gold, and dungeon runs that didn't end in a clear.

## What is kept

```lua
diary = {
  zones = { ["Player-1-0A2B3C"] = { [20812] = "1411:5,1412:6" } },
  milestones = { ["Player-1-0A2B3C"] = { [20812] = "level:6,death:1,rank:171:75" } },
  clears = { { d = 20812, n = "The Deadmines", p = { "Player-1-0A2B3C", "Player-1-0D4E5F" } } },
  left = { k3x9a2bq = { d = 20890, record = { ... } } },
  former = { ["Player-1-0F1E2D"] = "k3x9a2bq" },
}
```

- **Days, never times of day:** server time divided by 86,400, rounded down. When someone plays is what Play times shares, on their terms.
- **Keyed by Character GUID**, so nothing changes when two Member ids become one (`several-installs.md`).
- **`zones`:** `zone map ID:level on arrival`, in the order first seen that day, once a day each. Zones, never coordinates. Caves, buildings and micro maps count as the zone they are in. IDs rather than names, since names follow the game's language.
- **`milestones`:** `level:<new level>`, `death:<how many>`, `new:<level>` (a new Character), `learned:<skill line>`, `rank:<skill line>:<milestone>`, `maxed:<skill line>`. Deaths on one day are added up, the rest is once a day each.
- **`clears`:** one per clear, repeats too: the instance's stable name (ADR 0005) and the Crew's Characters who were there. Strangers aren't recorded, as today.
- **`left`:** a Member's last record when they leave, without what is private or short-lived: gold, location, Play times, quests, Spares, Claims, Reactions and the Crew chat. Only named fields are copied, so a field added later isn't kept by accident, and when a Character was last played is left out, since `d` says the day. The first catches, Rares and Clears and when they joined keep their day (`d`, `joined`), not the time or the place. If they join again, also under a new Member id with a Character of theirs, their live record takes over and this copy is dropped.
- **`former`:** a Character that is in the Diary but no longer in its Member's record (a removed Alt), and whose it was. The first run takes it from the Feed. Without it, Removing that Member would leave the Alt's part behind.
- **`diaryFilled`**, beside `diary` in the slot, says the first run is done. It stays when the Diary is deleted, and `diaryDeletedAt` says when that was.

## Where it comes from

**Zones, your own Characters:** the location Core already reads every 2 seconds (`Where:read`). Not while flying (`doing` says so) or inside an instance. Riding through a zone counts.

**Zones, friends' Characters:** the spot in each record as it is merged, under the day of the Character's `lastPlayed`, also when someone else passed the record on. Only a spot that differs from the last record held is written, and never one from before Delete Diary, so old spots don't undo it. A Character inside an instance is skipped, and so is the one played last while that friend's DOING says they are flying. WHERE is not used: it would add every zone flown over.

**Milestones:** the Feed already works these out for you and your friends. Whatever it makes an entry of goes into the Diary at the same moment, so the two always agree. What the Feed leaves out as old news, the Diary leaves out too. The day is the entry's own time.

**Clears:** `encounterEnded`, so only clears **you** were in. A Character counts as there by GUID, or by name when the game hides the GUID and only one in the Crew has that name. A repeat clear by friends without you never reaches your client, and sending it would be new traffic. Their Diaries have it.

**A copy of your own record** from another computer adds its Characters' spots. It makes no Feed entries, so its milestones stay in that computer's Diary.

**The first run** adds the latest spot of every Character held, the milestones still in the Feed, and the first clears you are credited in, so the Diary never starts empty. The first clears come from your own record and get the Mains of the Members credited, since a record doesn't say which Character was there. That can include someone from a later clear, as a Trophy does. A Crew first opened with the setting off isn't filled in later.

A friend's part has gaps from when you weren't online. Several Members' Diaries together fill most of them.

## No new traffic

Nothing is sent, no record field is added, and there is no protocol bump. Friends on any BFF version are in it, since everything comes from records they already share.

## Where it is saved

In the Crew's slot, as `diary`. Each Crew's data stays apart, and deleting a left Crew deletes its Diary. Your own Characters are written into the Crew you are playing with, and into the blank slot before you join one. When BFF drops a slot (the blank one as you join a left Crew again, or a Crew you joined twice), its Diary is merged into the one that stays.

**Size:** a day with 5 zones is about 53 bytes in the saved file, so a Character played every day is about 19 KB a year, plus a few KB for milestones and clears. Ten such Characters make about 200 KB a year. Nothing expires. No more than 20 zones a day are written per Character.

## Privacy and control

- It holds only what friends already share with you, but it keeps it, so BFF says so: a **Keep a Diary** setting under Sharing, on by default, with the label "Keep a Diary: where you and your Crew went and what you did, day by day. It stays on this computer until you open Our story"
- **Delete Diary** beside it asks to confirm, and says how to keep a copy first, then deletes the Diary of every Crew.
- Turning it off stops collecting and keeps what is there.
- **Removing a Member** deletes their zones and milestones and takes them out of the clears, and notes their Characters' GUIDs in `removed[id].guids` so that [a backup](our-story.md#import-a-backup) doesn't bring them back, except a Character someone else still in the Crew also has (you, if you Removed your own duplicate). Re-adding them starts anew, from the spots in the record they share then.
- **A Member who leaves** stays in the Diary, with their last record. The Roster, Camp and goals still stop showing them, as today.
- **Appear offline** sends nothing, so friends write nothing until you resume. Then they get your latest spot, and what the Feed makes of the change.

## Code

- **`Core/Diary.lua`:** built from a slot like the Feed, it owns the layout: `begin(entries)` (the first run), `zone(guid, time, mapId, level)`, `entries(list)`, `clear(name, time, guids)`, `recordChanged(before, record, flying)` (a friend's spots, a leave and a return), `memberRemoved(id, record)`, `saved()`, `Diary.counts(saved)` and `Diary.erase(slot, now)`. Items of the wrong shape are skipped, never an error.
- **`Diary.merge(a, b)`**, pure: joins two Diaries of one Crew, for a slot that is dropped (`Core/Slots.lua`), and later an export or a second computer. All days, zones, milestones and clears from both, each once, with the lowest level per zone. When both counted deaths of one Character on a day, the higher. The 20 zones a day limit what is written, not a merge.
- **Core's interface:** `diary()` (a copy, and its counts) and `deleteDiary()`.
- **CrewSession** calls it after `Ledger:merge` and `takeIn`, with the Feed's new entries, and in `removeMember`. **Core** calls it for the Character being played and from `encounterEnded`.
- **New Core dep `zoneOf(mapId)`**, optional: the zone map a map belongs to. The Game side walks `C_Map.GetMapInfo` up `parentMapID` to a map of type Zone. A continent or an unknown map gives nil and writes nothing.
- **`/bff report`** gains one line with `counts()`. It is the only way to see the Diary in version 1.

## Tests

Through Core on FakeNet, reading `counts()` and the saved Diary through one read (`core:diary()`), except the pure merge:

1. Crossing three zones in a day gives three in order. Going back adds none. The next day adds again.
2. Nothing is written while flying or in an instance. Landing writes the zone.
3. A friend's zone and level come from their record, also when a third Member passes it on, under the day they played.
4. A milestone is still there after the Feed has dropped it.
5. The same dungeon cleared twice gives two clears, each with its own party. A wipe gives none.
6. A Member who leaves keeps their name, look and Characters, without gold or Play times. Joining again drops the copy.
7. Removing a Member deletes theirs. Deleting a left Crew deletes its Diary.
8. With the setting off nothing is added. Delete empties every Crew's Diary.
9. A cave map writes its zone. A continent writes nothing.
10. The messages sent are the same with the setting on and off.
11. It survives two Member ids becoming one, and merging twice changes nothing.

## To check in game

- What `GetBestMapForUnit` and `GetMapInfo` give in cities, caves, on boats and in Forever's new zones.
- That a dungeon's last boss is recognised. The encounter IDs are datamined, and a wrong one records no clear, for the Diary as for Trophies.
- The saved size after a week of normal play.

## Building it

One change, `minor`: everything above. What shows it came later: [Our story](our-story.md).

## Decided

- Friends' Characters are in it, not only your own (2026-12-25).
- Repeat clears and the major milestones are in it (2026-12-25).
- A Member who leaves stays in your Diary; Removing them deletes them from it (2026-12-25).
