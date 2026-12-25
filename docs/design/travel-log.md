# Travel log

**Status:** proposed, not built. Domain vocabulary from `CONTEXT.md`; adds **Travel log** to it.

## The idea in one line

Each client keeps a small diary, on that computer only, of which zones the Crew's Characters were in on which day.

## Why now

A record holds only each Character's latest spot, and each new one replaces the last. Where someone has been is lost every day and can't be worked out later. A Crew's story over time needs it: a map that fills in, a recap of the year, the evening you all ended up in Stranglethorn. Nothing in the addon shows it yet. It is collected first, since every day without it is gone.

## What is kept

One entry per Character, day and zone, with the Character's level on arrival:

```lua
travels = {
  ["Player-1-0A2B3C"] = { [20812] = "1411:5,1412:6", [20813] = "1413:6" },
}
```

- The key is the Character's GUID, so nothing changes when two Member ids become one (`several-installs.md`).
- `20812` is the day: server time divided by 86,400, rounded down.
- Each item is `zone map ID:level`, in the order the zones were first seen that day. A zone is listed once a day.
- **Days, never times of day.** When someone plays is what Play times shares, on their terms.
- **Zones, never coordinates.** Cave, building and micro maps count as the zone they are in.
- Map IDs, not names, since names follow the game's language.

**Not kept:** dungeons and raids (Clears cover those), flights, gold, or anything typed by a player.

## Where it comes from

**Your own Characters:** the location Core already reads every 2 seconds (`Where:read`). Not while flying (`doing` says so) or inside an instance. Riding through a zone counts.

**Friends' Characters:** the spot in each record as it is merged, including records passed on by someone else. The day comes from the Character's `lastPlayed`. Skipped while that friend's DOING says they are flying. WHERE is not used: it would add every zone flown over.

**A copy of your own record** from another computer (`takeIn`) counts the same way for your own Characters.

**The first run** adds the latest spot of every Character held, so the log never starts empty.

A friend's log has gaps: you get the spots you were online for, and the last one from each time you weren't. Several Members' logs together fill most of them.

## No new traffic

Nothing is sent, no record field is added, and there is no protocol bump. Friends on any BFF version are logged, since the spot is already in their records.

## Where it is saved

| Whose | Where | Why |
|---|---|---|
| Your Characters | `BFF_DB.travels` | They are yours in every Crew, and before you join one |
| Friends' | `travels` in the Crew's slot | Each Crew's data stays apart, and deleting a left Crew deletes it |

**Size:** a day with 5 zones is about 50 bytes in the saved file, so a Character played every day is about 18 KB a year. Ten such Characters make 180 KB. That is an estimate, to be measured once built. Entries don't expire. At most 20 zones a day are kept per Character.

## Privacy and control

- It holds only what friends already share with you, but keeps it, so it says so: a **Keep a travel log** setting under Sharing, on by default, with the line "Which zones you and your Crew visit, day by day. Stays on this computer."
- **Delete travel log** beside it asks to confirm, then deletes yours and your friends' in every Crew.
- Turning it off stops collecting and keeps what is there.
- **Removing a Member** deletes their Characters' log. Re-adding them starts a new one.
- A Member who **leaves** the Crew stays in it: they were there.
- **Appear offline** sends nothing, so friends log nothing until you resume. Then they get your latest spot.

## Code

- **`Core/Travels.lua`**, pure and tested on its own: `note(log, guid, day, zone, level)` returns whether it added something, `merge(a, b)` joins two logs (all days and zones, the lowest level for each), and `forget(log, guids)`. Items of the wrong shape are skipped, never an error.
- **CrewSession** calls it after `Ledger:merge` and `takeIn`, and in `removeMember`. **Core** calls it for the Character being played.
- **New Core dep `zoneOf(mapId)`**, optional: the zone map a map belongs to. The Game side walks `C_Map.GetMapInfo` up `parentMapID` to a map of type Zone, and gives nil for a continent or an unknown map, which logs nothing.
- **`/bff report`** gains one line: Characters, days and entries held. It is the only way to see the log in version 1.

## Tests

Through Core on FakeNet, except the pure rules:

1. Crossing three zones in a day gives three entries in order. Going back adds none. The next day adds again.
2. Nothing is logged while flying or in an instance. Landing logs the zone.
3. A friend's zone is logged from their record, also when a third Member passes it on, under the day they played.
4. Removing a Member deletes theirs. A Member who leaves stays. Deleting a left Crew deletes its log.
5. With the setting off nothing is added. Delete empties every Crew's log.
6. A cave map logs its zone. A continent logs nothing.
7. The messages sent are the same with the setting on and off.
8. A log survives two Member ids becoming one.

## To check in game

- What `GetBestMapForUnit` and `GetMapInfo` give in cities, caves, on boats and in Forever's new zones.
- The saved size after a week of normal play.

## Later, not in this change

- An export that includes it, and anything that shows it.
- **The Feed has the same problem:** dings, deaths and profession news go after 30 days or 200 entries. Keeping a small permanent list of those deserves its own spec.

## Open question

**Should friends' Characters be logged, or only your own?** Proposed: friends too, by day and zone as above. Without them, a friend who stops playing without saving their own log is missing from the Crew's story. The cost is that your computer keeps a history your friends share only a moment at a time today.
