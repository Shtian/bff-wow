# Several installs

Design for [One Member across several installs (computers)](https://github.com/Shtian/bff-wow/issues/362). Builds on `docs/adr/0001-owner-written-records-gossiped-by-server-time.md`; the decision is in `docs/adr/0014-one-member-across-installs.md`. All built (see Building it).

An **install** is one set of BFF's saved data: one WoW account on one computer.

## The idea in one line

BFF recognises you by your Characters, listens to your friends before it writes, and merges what your other computer did into your record.

## What happens today

Measured against the real Core on `Dev/FakeNet.lua`, at 3647624:

| Situation | Today |
| --- | --- |
| Wiped computer, joins again with the code | A new Member id. Friends send the old record back after 3 s (9 friends) to 6 s (1 friend), and it sits there unused. Friends got the new id after 1 s, with "Ann joined the Crew". |
| Two installs with the same id, a friend online throughout | The one that logs in overwrites the other. Rare 111 from computer 1 is lost at friends when computer 2 logs in, and rare 222 from computer 2 when computer 1 does. |
| Client crash after a friend received a change | The change is erased at the friend at the next login. |
| The second case, but listing the version loaded from disk and holding the own record back | The friend sends the newer copy, with rare 111, after 3 to 6 s. |

So the way back exists already. BFF has to wait for it and use it.

## Why there is only ever one writer

A Character GUID belongs to one WoW account, and the game allows one login per account. Two installs that share a Character can't be online at the same time, which removes the race the issue asks about. It also means `Core:received` can keep dropping messages sent under your own Member id.

Someone with two WoW accounts has two sets of Characters and stays two Members. The website must not restore one backup onto two accounts.

## 1. Listen before you write

From login, or a switch to the Crew, until **caught up**, the client:

- lists its own record in every DIGEST at the version it **loaded from disk**, not the one it stamped at login.
- doesn't send its own record. DOING and WHERE go out as usual.

Presence is unaffected, since any message counts as being heard. The compact DIGEST and the introduction (ADR 0013) must use the same version.

It is caught up once **no data has arrived for 10 seconds, or after 30 seconds**, counted from when the link came up (`Core/Settle.lua`). A friend who logs in later and lists a copy another install wrote makes it listen again, for the same time. A tombstone from leaving the Crew never waits, and neither does a `/reload` once caught up, since nothing else can have written in between. A `/reload` or logout before that (a lockdown can last a whole dungeon) goes on listening from the same version afterwards: the slot keeps it as `catchingUp` until caught up.

**A join under a new Member id waits too** (`slot.unsent`, kept until the id is first sent). The new id is left out of the DIGEST, and the wait is counted from the first message heard from a friend, since with nobody online the first friend to log in may be the one holding your record. So friends see "joined the Crew" some 10 seconds after someone new joins, 30 at most. Starting a Crew never waits.

## 2. Spot a copy another install wrote

`Ledger:merge` drops any copy of the own record. Instead, the client works out who wrote it. The slot keeps **gaps**: for each login, the time between the version loaded from disk and the login itself. This install wrote nothing in a gap, so a version inside one came from another install, or from a session this one lost in a crash.

- A DIGEST listing your id at a version inside a gap: ask that friend, by sending them a DIGEST with your record at the start of the gap. Clients in use today answer that. It asks twice per version, then sends its own record anyway: a friend who Removed you lists your version but has no copy to send.
- A copy with a version inside a gap: take it in, and move the start of the gap up to that version. Another friend may hold a later one.
- A copy marked left, without `now`: follow it only once caught up, and only if it is the newest thing known about whether you are in the Crew. You may have joined again, here or on another computer, and another friend may hold that newer copy. The slot keeps the version of the newest leave (`leftElsewhereAt`) and of the newest live copy or join (`inCrewAt`), so the order they arrive in doesn't matter.
- Any other version is your own, or already taken in: ignore it.

Gaps older than 30 days are dropped, and at most 30 are kept. With one computer and no crashes, nothing ever falls inside one.

## 3. Recognise yourself

When caught up, and whenever a record arrives after that, look for a live record that isn't yours but holds one of your Character GUIDs. `CrewSession:recogniseYou` does it, with `OwnCopies.fold` for the records. A Character's GUID belongs to the Character, not the computer: it lasts until a transfer or a faction change (warcraft.wiki.gg, "GUID"). Forever's obfuscation covers creatures, vehicles, pets and game objects only. Someone who changes GUID that way and loses their data before logging in again is a new Member.

- **Which id stays:** the lowest `joinedAt` (a missing one counts as the oldest), then the lowest id. Each install reaches the same answer on its own.
- **Yours is the newer one** (the usual case): take over the older id, take the record in, and write a tombstone for the id you had, `{ id, version, displayName, left = true, now = <the id that stays> }`. If that id was never sent, just forget it.
- **Yours is the older one:** take the other record in and write its tombstone. The other install finds it at its next login and follows `now`.

Since a new id isn't sent before the client is caught up, a wiped player normally comes back with **no "joined" or "left" line at all**.

The record that results keeps the older id's `joinedAt` and Main, and this install's display name. Look and quests are this install's if it has any. `after` is set only when this install takes over the id. If both ids used the same Spare number, the one under the id that goes away is renumbered. Your own Claims on either id's Spares are dropped, and your Clears name one id.

Special cases:

- **Tombstones hold no Characters,** so someone who left the Crew and joins again after a wipe is a new Member.
- **You Removed your own duplicate** to hide it: this check runs before the Removed check, so it is still found. The Remove list holds no Characters, so while catching up the DIGEST lists Removed Members not yet known to be someone else (`someoneElse`) at version 0, all at once and on top of its usual 10, and friends send their records once more.
- **A friend Removed you:** you stay Removed for them, now under the id they Removed.
- **The older id left the Crew:** an install still holding the id that went away follows `now`, finds the plain tombstone, and moves the Crew to Left Crews too. Joining again from there counts as newer than that tombstone.
- **Someone who only plays different Characters on each computer** stays two Members until one Character has been played on both.
- **Several Crews:** each Crew has its own ledger, so you are recognised in each on its own.

Taking over an id also moves it in this install's Feed entries, clears the compact state, and tells the Goals to recheck quietly.

## 4. Merge two copies

`after` in a record is the version of the last copy taken in from another install. If a copy's `after` is at least the last version this install **sent** before the gap, that copy **continues** yours. Otherwise the two **drifted apart**: both were played without meeting the same friends.

| Field | Rule |
| --- | --- |
| `catches` | Per fish: the earliest first catch. A copy that continues yours: its count, plus what was caught here this session. Drifted apart: the highest count |
| `rares` | The earliest per entry |
| `clears` | The earliest per entry, crediting everyone in either (ADR 0005) |
| `reactions` | All of them, once each |
| `legacyPoints`, `generation` | The highest. A higher `generation` fires `crewChanged`, so the channel link moves too |
| `joinedAt` | The earliest |
| `playTimes` | An hour counts if either install played it, week by week |
| `card` | Every square either copy has, week by week, at the earliest time |
| `crewChat` | The newest `setAt` |
| `bff` | This install's |
| `characters`, each one | The one played last. `deaths` as for fish counts |
| `characters`, `spares`, `claims`, as lists | A copy that continues yours: its list, plus anything added or changed this session, even if the other install deleted it. Drifted apart: everything from both |
| `displayName`, `main`, `look`, `quests` | The copy's, unless changed here this session |

"Changed this session" compares with the record as it was loaded, with every copy taken in since merged into it by the same rules, so a second friend's later copy doesn't count the same things again. After a `/reload` that is no longer known, so everything from both is kept and this install's choices stay.

The merged record gets a version above both and goes out once.

More than the record has to follow:

- **Deaths** are counted per Character in `BFF_CharacterDB`. It is raised to the record's count at login and after a merge, or the next death would send a lower number.
- **Play times** are saved as seconds per hour, and the shared summary only says which hours count. The other install's summary is kept beside them and combined when the summary is made. It ages out after 4 weeks.
- **Spares:** Given beats open. If both installs used the same number for different items, this install's is renumbered, along with its entry in `spareItems`. `nextSpare` goes above every number in use. Only the computer that listed a Spare knows which bag item it is, so only that one notices the item is gone (ADR 0004).
- **Claims** you had on your own other id's Spares are dropped. A Claim that comes back before its Spare is kept: it is only pruned when the owner's record is newer than the Claim, or you Removed the owner.
- **Goals** leave out a record that is yours under another id until the two are one, so you are never counted twice.
- **No Feed entries, Toasts or goal announcements** for what is taken in.

## 5. Old ids in friends' records

Friends' Clears, given Spares, Claims and Reactions may name the id that went away, and only they can write those. `now` in the tombstone tells every client where it went, so `ledger:resolve(id, spareId)` follows it when reading Clears, Spares and Claims. Nobody's record is rewritten. Reactions to the old id's Feed entries are left behind.

- **Spare numbers:** when the merge renumbered a Spare, the tombstone also carries `moved = { [old number] = new number }`, so a Claim stays on the right item. A Spare the other install already renumbered is found by its item and time, so it isn't listed twice.
- **A tombstone can arrive before the merged record.** Until a record at least as new as the tombstone is held, Claims on the old id aren't pruned (`ledger:awaitsMerged`).
- **No repeated news:** a Spare Given under the old id brings no second Feed line or notice, and a claimer whose id changed isn't a new Claim.

A client that sees a tombstone with `now` doesn't add "left the Crew" (built with part 3), and a Character already known under another id isn't announced as new.

## What this can't bring back

- Anything that never reached a friend, on a computer that is gone. The website backup is for that, and for a Crew where nobody has the data.
- The Feed, what you have seen, your settings, Crew labels, Removed Members and the left Crews. They stay per computer.
- **Fish counts and deaths, when the installs drifted apart:** the highest is kept, so what one of them added is missed.
- **Something deleted, when the installs drifted apart:** a removed Alt or a withdrawn Spare or Claim can come back once.
- **With three installs,** a copy can look like it continues yours without including it. Only the three lists are affected: a missing Alt returns when it is next played, a missing Spare or Claim has to be listed or claimed again.
- **A friend who logs in while you are caught up** can have your old copy overwritten in the seconds before their DIGEST is read. The other computer still has the data and merges it at its next login.

## Older BFF versions

Friends on an older BFF see one "left the Crew" line when two ids already in use become one. A wiped computer causes none. If your other computer runs an older BFF, it doesn't follow `now` and brings the old id back each time it is used, until it is updated.

Friends need no update to give your data back. They do for Claims, Given Spares and Clears that name the id that went away (part 5). If the other computer runs an older BFF, it still overwrites friends' copies at login; the updated one takes that copy in and restores what was lost at its next login.

## Decided

1. **Leaving on one computer counts on the other.** Leave is something the Member does. A copy of your own record marked left, without `now`, moves the Crew to Left Crews on this install too, where Rejoin is one click.
2. **After a wipe, the display name just typed when joining wins** over the one friends kept.
3. **BFF says so once,** the first time an install takes over an id: "Welcome back, Ann. Your friends kept your BFF data safe."
4. **Two WoW accounts stay two Members.** Supporting that needs a different design.

## Building it

Three changes, each useful alone, all `minor`:

1. **Listen, spot and merge** (parts 1, 2 and 4, and following a leave). Built. Fixes what a crash loses and two installs with the same id.
2. **Recognise yourself** (part 3). Built. Fixes the wipe and the second computer.
3. **Old ids in friends' records** (part 5). Built. Friends need this version for it: an older BFF drops a Claim on the id that went away.

The merge is a pure module, `Core/OwnCopies.lua`, taking two records and returning one, so its rules are tested without the network. The website's restore can use it too. The scenarios are in `tests/several_installs_spec.lua`.

That a second login on the same WoW account ends the first, on another computer or the same one, was confirmed in game on 2026-12-25.
