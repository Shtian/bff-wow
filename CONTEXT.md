# BFF – Best Friends in Forever

A WoW: Forever addon that keeps a small circle of real-life friends aware of each other's progress, even when they don't play at the same time.

## Language

### People and characters

**Member**:
A real person taking part in a Crew, identified the same way across all their Characters in it. A person in two Crews is a different Member in each.
_Avoid_: Friend, player, user

**Crew**:
The set of Members who share BFF data with each other.
_Avoid_: Group, guild, party, friends

**Crew code**:
The generated code that names a Crew and is the only key to it. Whoever has it can join. A person can be in several Crews on one Ruleset and faction, but plays with one at a time: each Character picks its Crew, and only that Crew's channel is joined.
_Avoid_: Invite code, password, Crew name

**Crew label**:
The name a person gives one of their Crews, to tell them apart in the Crew menu. It is local: it is never sent, so each person may call the same Crew something else. Until it's renamed, it is the other Members' display names ("Anna, Bjørn +3").
_Avoid_: Crew name (a shared name doesn't exist)

**Ruleset**:
Which of WoW: Forever's worlds a Character plays on: Normal, PvP, Roleplay or Roleplay PvP, and later Hardcore. Forever has rulesets instead of realms. A Crew lives on one Ruleset and one faction, since the game's chat reaches no further. On retail, a realm plays this part.
_Avoid_: Realm, server, shard

**Crew channel**:
BFF's hidden channel for the Crew, derived from the Crew code, where clients exchange records. Players never type in it.
_Avoid_: Crew chat, comms channel

**Crew chat**:
A chat channel the Crew picks to talk in, with a name and password any Member may set, rename or clear for the whole Crew (ADR 0011). BFF joins the active Crew's Crew chat for each Member who hasn't turned that off, and never leaves it except when it's renamed or cleared.
_Avoid_: Crew channel, private channel, Crew name

**Channel generation**:
Which of the Crew channel's names it is using. Each generation is derived from the Crew code, and generation 0 is the first. When the game breaks the current channel, the Crew moves up one. A Member can also search ahead from Settings and move to a later generation where another Member is. When Members end up on different generations (a split Crew), BFF whispers those missing from the channel, and everyone moves to the highest one. A generation is never left for a lower one.
_Avoid_: Channel version, channel index

**Leave (the Crew)**:
What a Member does to themselves: their record is marked as left, so every other Member stops showing them. Unlike Remove, everyone sees it. The Crew's data is set aside as a left Crew, not forgotten, until the person deletes it. Rejoining a left Crew brings back its data and Member id.
_Avoid_: Quit, unsubscribe

**Display name**:
The name a Member chooses to be shown as, independent of their Characters' names.
_Avoid_: Nickname, username

**Look**:
What a Member chooses for their Camp figure: a **head piece** (a hat or helmet, or none) and a **pet** (a small animal that sits beside the figure, or none). Part of their record, so the whole Crew sees it. In code a head piece is a `hat`, helmets too.
_Avoid_: Skin, cosmetic, outfit, avatar

**Race head**:
The head a Camp figure shows for the race of the Character its row shows: the hood down, with that race's hair, skin and features. Read from the Character, not chosen; Settings can only turn race heads off, back to the hood for everyone. A head piece sits over it.
_Avoid_: Avatar, portrait

**Character**:
One in-game character owned by a Member.
_Avoid_: Toon, player, alt (when meaning any character)

**Main**:
The Character that represents a Member. Until they choose one, it's their highest-level Character (ties go to the most recently played), so a new Member's first Character is their Main.
_Avoid_: Primary

**Alt**:
Any of a Member's Characters other than their Main.

**Profession**:
A trade skill a Character has learned, with its skill and max skill, as that Character's own client reports it: a main profession (two at most, such as Alchemy) or a secondary one (cooking, fishing, first aid). Its rank (Apprentice, Journeyman, Expert, Artisan) comes from the max skill. A profession **milestone** is a base skill of 75, 150, 225 or 300 (maxed), each Feed news; it has nothing to do with Crew goals.
_Avoid_: Trade, skill (when meaning the profession), craft

**Remove (a Member)**:
To hide a Member from your own view of the Crew. It never affects what other Members see; nobody removes a Member for the whole Crew.
_Avoid_: Kick, ban

### What the Crew sees

**Feed**:
The log of noteworthy things that happened to the Crew's Characters, such as dings, deaths and new Characters.
_Avoid_: News, timeline, activity log

**Diary**:
What a client keeps for good about the Crew's time together, on that computer only: the zones each Character was in, day by day, their milestones (levels, deaths, professions), every Clear you were in, and the last record of a Member who left. **Our story** shows it. Each Member's own client writes its own, so two Diaries of one Crew differ.
_Avoid_: History, log, travel log, journal, Feed (which forgets after 30 days)

**Our story**:
A Crew's Diary, Trophies and Members as a story on bffcamp.com, day by day on a map. BFF gives a link with all of it in, for every Crew you have on that computer. BFF itself never contacts the site.
_Avoid_: Export, share link, upload

**Backup**:
A copy of what BFF has saved, kept on bffcamp.com by someone who saved Our story there. **Import a backup** adds it to what BFF has.
_Avoid_: Restore, export, save file

**New (Feed entry)**:
A Feed entry, or a Reaction to your own, that was unseen when you opened the Feed, or that arrived while it was open and was still unseen when it redrew. It stays New until you leave the Feed (the end of that **Feed visit**), though opening the Feed is what makes it seen. One a Live event already showed is never New.
_Avoid_: Fresh, unread

**While you were away**:
The summary of Feed entries, and Reactions to their own entries, that a Member missed since their last logout, shown on login.
_Avoid_: Digest, recap

**Reaction**:
A Member's one-click acknowledgement of another Member's Feed entry. Each kind of entry has exactly one: a **Cheer** for dings, max level, new Characters and profession news, **Respects** for deaths, and a **Welcome** for joining the Crew. A Reaction is permanent, and it is news to the entry's owner.
_Avoid_: Like, emote, kudos

**Live event**:
A new Feed entry from another Member, a Reaction to one of your entries, a Spare notice, or a weekly mission you just finished, announced as it happens by a chat line, a Toast or both.
_Avoid_: Notification, alert, live news

**Camp**:
The scene of the Crew shown at the top of the panel and in While you were away: every Member the Roster shows around a campfire, seated by it while online and asleep in a bedroll while not, with a Grave for each recent death and a spark over a fresh max level. Another way of showing what the Roster and the Feed already say; it has no data of its own. Respects show in it as a flower on the Grave. It follows the game's day and night: a day sky and the sun by day, a moon and stars by night. While you're alone in your Crew it saves **lantern seats** for your friends, and the first friend you hear from walks in to one. Until then, with no pet, a **stray** may visit and nap on a seat, and a click keeps it as your pet.
_Avoid_: Scene (when meaning the Camp), campsite, diorama

**Pocket Camp**:
A small, movable on-screen Camp you can keep up while playing: the fire and the Members by it (online), and for 10 minutes those who just went offline, asleep in a bedroll; with what they are doing: what the Roster and Feed know (in an instance, fishing, at a profession), and what each Member's game says they're doing right now (fighting, at a vendor or the auction house, away, resting, flying) and the shapeshift form they're in, drawn as the animal in their place; and from a minute on, how long they've been at it as this client saw it ("fighting · 3m"). Members in your party or raid sit next to you, and Members in the same instance stand together in one doorway, a cave mouth with a torch each and a prop either side. While Spare notices wait unseen, a crate stands by the fire, and a click on it opens the Spares tab. For an hour after a Trophy is reached during this session, a gold cup floats over the fire, and a click on it opens the Trophies tab. Elsewhere a click opens the panel, and a right-click on another Member's figure opens a menu to whisper, invite, find them on the world map or open the panel. By day its ground is the Camp's day ground.
_Avoid_: mini Camp, overlay, widget, transparent fire

**Grave**:
The mark a death in the last 24 hours leaves in the Camp, beside its Member: one per death, at most 2 per Member and 4 in the Camp. It gets a flower once any Member has paid Respects to that death.
_Avoid_: Tombstone, death marker

**Toast**:
A small on-screen notice for a Live event, with an optional sound. Shows the same things as the chat line.
_Avoid_: Popup, alert, notification (when meaning a toast)

**Map pin**:
A Member's mark on the world map where their shown Character was last seen: their Camp figure (or class icon with the Camp off), with a small green dot while online. While a Member moves in the open world, their client sends a small **WHERE** so the pin follows them between their record's updates; the record still carries the last spot for anyone who missed it.
_Avoid_: Dot, blip, marker

**What's new**:
The panel's view of what changed in BFF itself, release by release, opened from the version under the sidebar. Changes since the Member last looked are marked with the Unread dot, and While you were away says once that BFF updated.
_Avoid_: Changelog (in the UI), release notes, patch notes

**Legacy Points**:
A Member's total of completed Legacy Challenges, one point each, as the game's Legacy window shows it. Account-wide, so it belongs to the Member, not a Character, and it only goes up.
_Avoid_: Legacy alone (it also means old saved-data layouts), renown

**Play times**:
The hours of the week a Member usually plays, from the last 4 weeks of their own client's counting, across all their Characters. A Member **usually plays** an hour they played at least 10 minutes in, in at least 2 of those weeks.
_Avoid_: Schedule, availability, activity

**Dungeons (tab)**:
The panel's view of who a Member can play with, and where: the Crew's Characters and the game's dungeons on one level line.
_Avoid_: Overlap finder (the feature's working name), level line (when meaning the tab), Together (the tab's old name)

**Can play**:
A Character is within 3 levels of the Character you play, so you can play together. The Roster and the Dungeons tab share the rule.
_Avoid_: In range, near, fits

**Fits (a dungeon)**:
A Character fits a dungeon when its level is inside the dungeon's recommended range. Separate from Can play: a Member's Character can fit a dungeon you fit and still be too far from you to play together.
_Avoid_: Can do, eligible

**Quests (tab)**:
The panel's view of quests in relation to the Crew, one tab at a time: **Flagged** (every quest someone has a Together mark on), **Yours** (your quest log by the game's zone headers, with the friends who have each quest), and a tab per Member (their log, with where you stand on each quest).
_Avoid_: Shared quests tab, quest planner

**Quest**:
A quest in a Character's quest log, matched by its quest ID (names aren't unique). Each Member shares the log of the Character they played last, and only that one.
_Avoid_: Task, mission

**Shared quest**:
A quest that is in your quest log and a friend's.
_Avoid_: Common quest, quest in common (except in the tooltip's count)

**Could pick up**:
A quest in a friend's log that isn't in yours, that your Character hasn't finished, and whose level suits yours. A friend's tab says so only in the tooltip, and "Bob can share it" on the row when they can. A quest of yours a friend doesn't have is never worded as something they need, since their finished quests can't be known.
_Avoid_: Needs, missing, available

**Step**:
How far a Member is with a quest, in quarters from 0 to 4, where 4 means ready to turn in. The Quests tab shows a friend's step as a small bar at the end of the row; your exact counts ("6/10") show only in the tooltip and are never shared.
_Avoid_: Progress percentage

**Together mark**:
A Member's flag on a quest in their own log: they'd like company on it. Friends see "Bob wants to do it together". It ends by itself when the quest is handed in or abandoned. Set with Do this together.
_Avoid_: Saved quest, Save it for us, reservation

**Quiet**:
A Member who is online but hasn't been heard from for 12 minutes, while one of their Characters is still in the Crew's channel: usually in a battleground, where the game keeps BFF from sending. Shown as "online · quiet".
_Avoid_: Busy, away

**Last seen**:
When a Member or Character was last played, as reported by that Member's own client rather than observed by others.
_Avoid_: Last online, last active

### Together and against each other

**Crew goal**:
A target the whole Crew reaches together, where every Member's progress counts and nobody is ranked or credited. Built in, as a ladder of ever-higher targets.
_Avoid_: Challenge, quest, achievement, milestone

**Crew card**:
The week's nine squares, the same for the whole Crew. Each client draws it from the Crew code and the week, so nothing is sent to agree on it. The word for code and docs: players see **Weekly missions**, and never "card" or "square".
_Avoid_: Bingo, board, challenge

**Square**:
One place on the Crew card, with one **mission** on it: a small thing to do that week, such as "Hug an elite, and live". Any Member can do any square.
_Avoid_: Task, quest (a quest is the game's)

**Patch**:
A week's Crew card once the week is over, sewn onto the **quilt**.

**Epic**:
The harder goal that takes the Crew card's middle square one week in four. The card finishes without it.

**Trophy**:
A Crew goal rung the Crew has reached, an instance it has cleared (the Crew's first Clear of it), a Rare it has slain (the Crew's first Rare kill of it), a number of Crew cards it has finished, or the first of each Epic it has done, kept as a medal on the Trophies tab with when. It's **fresh** for 3 days, while it's still news. The **trophy cabinet** is every trophy: the dungeons and raids, cleared or not, the Rares, slain or not, then the goal rungs by track.
_Avoid_: Achievement, badge, award

**Clear**:
A dungeon or raid run to its final boss's death, recorded by each Member in the party, with the Members who were there. Only a final boss counts; strangers in the party aren't named. The Crew's first Clear of an instance is its Trophy, and everyone in any party that cleared it is credited.
_Avoid_: Kill (when meaning the whole run), completion, run

**Rare**:
A named mob on BFF's shipped list of noteworthy rares, each one the game classifies as rare. The list is data, keyed by NPC ID; a mob the game calls rare but that isn't on the list isn't a Rare.
_Avoid_: Bounty, quarry, rare spawn, rare mob (when meaning one on the list)

**Rare kill**:
A Member's first kill of a Rare, kept in their own record: when, where, and on which Character. Only the Member whose client saw the kill is credited, not the rest of the party. The Crew's first Rare kill of each Rare is its Trophy, credited to whoever made it earliest.
_Avoid_: Rare find (a Catch), slay, hunt

**Unlisted rare**:
A mob the game classifies as rare that a Member killed but isn't on BFF's list, kept in the record anyway (up to a cap) so the list can grow. Never counted; adding it to the list later is one row of data.
_Avoid_: Unknown rare

**Crew levels**:
The sum, over the Crew's Members, of each Member's highest Character level. Alts don't add to it.
_Avoid_: Total levels

**Crew skill**:
The base skill of every Profession of every Character in the Crew, Alts included, summed.
_Avoid_: Total skill

**Catch**:
A fishing find a Member has caught, kept in their own record: per type, their first catch (when, where, on which Character) and how many they've caught. **Catches** is the Crew's collection: each type is filled in the first time any Member catches it, credited to whoever caught it earliest. Only what the loot window says came from fishing counts; what's inside a fished chest or clam doesn't.
_Avoid_: Fish (when meaning any find), loot, collection item

**Type (of Catch)**:
One entry in BFF's shipped list of what can be fished: a fish, a Nat Pagle quest fish, a bloated fish, or a family of fish sold by weight, where every weight ("19 Pound Catfish") counts as the one type ("Catfish (by weight)"). The list is data, keyed by item ID. "23 of 48 types caught" counts types, never Extras.
_Avoid_: Kind, species, entry

**Extra (Catch)**:
A type that's shown but never counted towards the types caught, because not everyone can catch it any time: seasonal fish, the Sunday fishing contest's fish, fish that drop only for a quest outside Nat Pagle's (Spotted Sunfish), what's fished but isn't a fish (Stranglekelp, rum, chests, crates, trunks), and anything not yet confirmed on Forever (none right now).
_Avoid_: Bonus, optional, rare

**Unlisted catch**:
A fished item that isn't on BFF's list, kept in the record anyway (up to a cap) so the list can grow. Unlisted potions and unlisted items of uncommon quality or better are random world drops, so they're never kept. Not counted, never an Extra; adding it to the list later is one row of data.
_Avoid_: Unknown catch, other

**Rare find**:
The Crew's first catch of one of Nat Pagle's quest fish or a Sunday fishing contest fish. The one kind of Catch that's a Feed entry, with a Cheer; every other first catch stays in the Catches tab.
_Avoid_: Rare catch (the Catches tab's wider group, which also has bloated fish and families), big catch

**Waters**:
A zone-level band where types are found ("Level 30–45", "New on Forever"), with the zones it covers. Each type lists its waters, lowest first. Kept as data, so a new zone is one row.
_Avoid_: Fishing spot, pool, zone (when meaning the band)

**Competition**:
A contest that ranks Members against each other. Unlike a Crew goal, it names who is ahead.
_Avoid_: Race, leaderboard (when meaning the contest)

### Passing things on

**Spare**:
An item a Member offers free to the Crew, to be sent by in-game mail to whichever Member Claims it. It ends when it is Given, withdrawn by its owner, or after 30 days. If its item has left the owner's bags and bank (sold, mailed, traded, destroyed or equipped) and is still gone at the owner's next login, BFF withdraws it for them. If it has a Claim, BFF asks the owner whether to Give it or withdraw it (ADR 0004).
_Avoid_: Gift, offer, listing, loot

**Claim**:
A Member asking for a Spare, for one of their own Characters to receive it. The earliest Claim gets the Spare; a claimer can withdraw their Claim until it is Given.
_Avoid_: Request, reserve, dibs

**Give**:
What the owner of a Spare does once they have mailed it to the Character named in the winning Claim. It ends the Spare and makes a Feed entry.
_Avoid_: Deliver, trade, send (when meaning the act in BFF)
