# The Crew card

Answers [Crew card: a weekly card of nine squares the whole Crew fills together](https://github.com/Shtian/bff-wow/issues/516).

**Status:** built. The rules, the record field and the watching are in (`Core/Missions.lua`, `Core/CrewCard.lua`, `Core/CardProgress.lua`, `Game/Statistics.lua`), and so are the tab, the quilt, the glyphs, the Feed entry and the Trophies (`Core/Quilt.lua`, `Core/CardView.lua`, `UI/CardTab.lua`) and the prizes (`UI/CampPrizes.lua`, [camp.md](camp.md), Prizes). The rules, the look, the icons and the prizes are chosen. Prototypes: `prototypes/crew-card.html` (the card, with walkthroughs) and `prototypes/crew-card-rewards.html` (the icons and the prizes), both built from `prototypes/crew-card/`. `/bffdev stats` checks what the game counts.

## The idea in one line

Every week the whole Crew gets the same card of nine squares. Anyone can do any square, whenever they play, and each finished card becomes a patch on the Crew's quilt.

## Words

Players see **Weekly missions**, on the tab, the toast and in the Feed, and never "card" or "square". Those stay the words for code and docs. The first beta called it the Crew card; the first test in game asked for something simpler.

In `CONTEXT.md`:

- **Crew card**: the week's nine squares, the same for the whole Crew.
- **Square**: one place on the card, with one **mission** on it. (A quest is never called a mission.)
- **Patch**: a week's card once the week is over, sewn onto the **quilt**.
- **Epic**: the harder goal that takes the middle square about one week in four.

## Rules

- **Same card for everyone.** Each client draws it from the Crew code and the week number. Nothing is sent to agree on it. The week starts when raids reset in your region (`Core/CardWeek.lua`), so a card covers exactly one raid lockout: Tuesday 15:00 UTC in the Americas and Oceania, Wednesday 04:00 in Europe, Wednesday 23:00 in Korea and Taiwan. Anywhere else it's Europe's. A Crew plays in one region, so its Members agree. The times are fixed in the code: the game's own countdown to the reset could be late or missing on one client, which would then draw another card. Play times keeps its Monday week.
- **Anyone can do any square**, and one Member can finish the whole card. No limits per Member, and nothing depends on how many are in the Crew.
- **Doing a square that's done adds your colour** to its cloth: your class colour, lighter for the second Member of a class, darker for the third. The square shows up to eight colours.
- **Eight squares finish the card.** The middle is **the fire**: any square lights it, and it counts who has joined in.
- **An epic** takes the middle in exactly one week of every four, in a week you can't guess. The card finishes without it, so it's only ever a bonus. Done, it leaves a glowing gold middle on the patch for good.
- **Raids are only ever epics.** Once someone in the Crew has a level 60 Character (as of the first time a client draws the week's card, which it then keeps), every other epic is a raid. Two clients can disagree about who was 60, so the middle counts as done if either version of it was.
- **When the week ends** the patch is sewn onto the quilt. Squares nobody did are plain linen. Nothing is lost or punished.
- **No ranking.** Names show who did a square, never how many each Member did.

### Drawing the card

Each group is one shuffled ring per Crew, walked a few squares a week: two each from adventure, danger and craft, one each from camp and silly. Two missions of one kind in a group never meet on a card. (Across groups they can: "Gain a level" and "Gain a level without dying" are in different rings.) A mission is away at least five weeks. The draw must give the same card on every client, so the pool, its order and the shuffle are part of the protocol: changing any of them changes the card for clients on that version. A changed pool therefore starts at a week named in the code, for everyone who has updated.

Every raid here needs its final boss in `Core/Dungeons.lua`, or BFF can't see it cleared. Add a new raid's boss before the raid. Only the middle can differ between versions then, and it's a bonus.

On the Hardcore Ruleset, the missions that need a death are left out of the ring: `die`, `fall`, `drown` and `facepalmDeath`.

## The missions

Every mission can be done alone. Duels and battlegrounds need other players, but not friends. "Statistic" is an ID in the game's own statistics (below).

### Adventure (2 on every card)

| Mission | Key | Glyph | Kind | Seen by |
|---|---|---|---|---|
| Gain a level | `level` | `levelUp` | level | BFF sees it already |
| Gain a level on an Alt | `altLevel` | `levelUp` | level | BFF sees it already |
| Hand in 10 quests | `quests` | `turnIn` | quests | statistic 98 |
| Hand in 20 quests | `quests20` | `turnIn` | quests | statistic 98 |
| Set foot in 3 zones | `zones` | `boot` | travel | new watching |
| Take 5 flights | `flights` | `gryphon` | travel | statistic 349 |
| Hearth home 3 times | `hearth` | `hearth` | travel | statistic 353 |
| Earn a Legacy Point | `legacy` | `legacy` | legacy | BFF sees it already |
| Meet a new faction | `faction` | `banner` | faction | statistic 931 |
| Post 5 auctions | `auctions` | `gavel` | trade | statistic 329 |
| Buy something at auction | `bought` | `gavel` | trade | statistic 330 |

### Danger (2 on every card)

| Mission | Key | Glyph | Kind | Seen by |
|---|---|---|---|---|
| Clear a dungeon | `dungeon` | `door` | dungeon | BFF sees it already |
| Set foot in 2 dungeons | `enter` | `door` | dungeon | statistic 932 |
| Beat a dungeon boss | `boss` | `boss` | dungeon | new watching |
| Slay a rare | `rare` | `wolf` | hunt | new watching |
| Slay an elite | `elite` | `elite` | hunt | new watching |
| Kill 150 creatures | `kills` | `sword` | kills | statistic 107 |
| Gain a level without dying | `deathless` | `shield` | level | new watching |
| Drink 5 health potions | `potions` | `potion` | potions | statistic 345 |
| Play a battleground | `battleground` | `flag` | pvp | statistic 839 |
| Get 5 honorable kills | `honor` | `helmet` | pvp | statistic 588 |
| Win a duel | `duelWon` | `duel` | duel | statistic 319 |
| Win a battleground | `battleWon` | `flag` | pvp | statistic 840 |

### Craft (2 on every card)

| Mission | Key | Glyph | Kind | Seen by |
|---|---|---|---|---|
| Raise a profession by 5 | `skill` | `profession` | skill | BFF sees it already |
| Raise 2 professions | `skillTwo` | `profession` | skill | BFF sees it already |
| Raise cooking or first aid by 3 | `secondary` | `pot` | skill | BFF sees it already |
| Reach a profession milestone | `milestone` | `profession` | skill | BFF sees it already |
| Fish up 20 things | `fish` | `fish` | fish | statistic 1456 |
| Catch 3 types of fish | `fishTypes` | `hook` | fish | new watching |
| Gather 15 herbs, ores or hides | `gather` | `leaf` | gather | new watching |
| Learn a new recipe | `recipe` | `scroll` | recipe | 1729, 1730, 178, 1734, 1735, 1740, 3216, 1741, 1745, 1748 |
| Use 10 bandages | `bandages` | `bandage` | bandages | statistic 344 |
| Drink an elixir | `elixir` | `elixir` | elixir | statistic 923 |
| Fish up 40 things | `fish40` | `fish` | fish | statistic 1456 |

### Camp (1 on every card)

| Mission | Key | Glyph | Kind | Seen by |
|---|---|---|---|---|
| Change your look for the Camp | `look` | `hat` | look | BFF sees it already |
| Offer a Spare | `offer` | `spare` | offer | BFF sees it already |
| Flag a quest to do together | `together` | `quest` | together | BFF sees it already |
| Set up camp | `camped` | `campfire` | camped | statistic 64222 |
| Rest at an inn for 10 minutes | `rest` | `bed` | rest | new watching |
| Send something by mail | `letter` | `given` | letter | statistic 1148 |
| Have 20 drinks | `drinks` | `mug` | drinks | statistic 346 |

### Silly (1 on every card)

| Mission | Key | Glyph | Kind | Seen by |
|---|---|---|---|---|
| Hug an elite, and live | `hugElite` | `heart` | hugs | statistic 1042, at a moment |
| Facepalm after you die | `facepalmDeath` | `sweat` | facepalm | statistic 1047, at a moment |
| Play the violin for a fresh kill | `violinKill` | `notes` | violin | statistic 1067, at a moment |
| LOL inside a dungeon | `lolDungeon` | `laugh` | lol | statistic 1066, at a moment |
| Wave in 3 different zones | `waveZones` | `wave` | waves | statistic 1065, at a moment |
| Kill 25 innocent critters | `critters` | `rabbit` | critters | statistic 108 |
| Eat 30 meals | `meals` | `meal` | meals | statistic 347 |
| Die. It happens | `die` | `death` | die | BFF sees it already |
| Die from falling | `fall` | `fall` | fall | statistic 114 |
| Drown | `drown` | `drown` | drown | statistic 112 |

### Epics

| Goal | Key | Glyph | Seen by |
|---|---|---|---|
| Clear 3 different dungeons | `epicDungeons` | `door` | BFF sees it already |
| Slay 3 rares | `epicRares` | `wolf` | new watching |
| Slay a rare elite | `epicRareElite` | `elite` | new watching |
| Gain 3 levels without dying | `epicDeathless` | `shield` | new watching |
| Hand in 40 quests | `epicQuests` | `turnIn` | statistic 98 |
| Kill 1,000 creatures | `epicKills` | `sword` | statistic 107 |
| Fish up 100 things | `epicFish` | `fish` | statistic 1456 |
| Catch one of Nat Pagle's fish | `epicPagle` | `hook` | new watching |
| Raise professions by 75 | `epicSkill` | `profession` | BFF sees it already |

### Raids, as epics

| Goal | Key | Glyph | Seen by |
|---|---|---|---|
| Clear any raid | `raidAny` | `boss` | BFF sees it already |
| Clear Molten Core | `raidMoltenCore` | `firelord` | BFF sees it already |
| Clear Onyxia's Lair | `raidOnyxia` | `dragon` | BFF sees it already |
| Clear Zul'Gurub | `raidZulGurub` | `tiger` | BFF sees it already |
| Clear The Barrow Deeps | `raidBarrow` | `barrow` | BFF sees it already |
| Clear Hyjal Summit | `raidHyjal` | `tree` | BFF sees it already |

### Parked

Left out until someone has seen the game count them. No Character tried so far has a number for any of these. Their glyphs are drawn and kept in `prototypes/crew-card/glyphs.js`.

| Mission | Glyph | Statistic |
|---|---|---|
| Lose a duel | `duel` | 320 |
| Die in fire or lava | `lava` | 115 |
| Get killed by Hogger | `gnoll` | 594 |
| Swim out too far and die | `billow` | 113 |

`/bffdev stats` still logs them if they change. All but the duel need a death, so they stay out on Hardcore.

## Icons

Every type of mission has its own pixel glyph, in the Feed glyphs' art (DESIGN.md, Feed picture). No game icons on the card: a card mixes nine subjects, and nine spell icons each bring their own palette and bevel. All of them are drawn and can be seen in `prototypes/crew-card-rewards.html`.

- **One per type.** Missions that ask for the same thing share a glyph: both quest missions, both battleground missions, both fishing counts. An epic uses the glyph of its smaller mission. Each raid has its own, except Clear any raid, which shares the boss skull.
- **48 glyphs**, 44 of them new. Four are the Feed's own: `death`, `spare`, `given` and `profession`.
- **The sack is redrawn.** The Feed's `spare` has a purple mark too small to make out. The new one is a plain sack with a red tie. It replaces the Feed's too when this is built, so a Spare looks the same everywhere.
- **Quests** borrow the game's own sign: handing in is the yellow question mark. Flagging a quest to do together is a scroll with an exclamation mark.
- **Size.** The fill is at most 9×9 art pixels, 11×11 with its outline in the art's black.
- **Colours.** Only `GLYPH_PAL` in `scripts/camp-art.mjs`. No new colours, no teal.
- **On the card** a glyph is drawn at 3 UI units per art pixel, rounded to whole screen pixels, with square texels: 33 units, the Camp band's own pixel size. Where the panel is too narrow for that it's 2, with smaller words. On toasts and in the Feed it's 2, as today. No box and no edge.
- **States.** Open is faded: 45% colour, 85% brightness. Done is full colour over the square's cloth. The glyph itself never changes for an epic: the square's gold edge says it, and gold stays news (One Ember Rule).
- **Checked blind.** A reviewer who saw the glyphs shuffled and unnamed at card size read 34 of 47 without doubt. Twelve were redrawn after it, and four more after a look by the person who asked for them. What it taught: at 9×9 one plain thing beats a small scene (an arrow by a cliff, not a falling person), dark browns and greys sink into the back when faded, and some missions need a different subject (a sweating face for a facepalm, notes for a violin). `node blind.mjs <folder>` makes the sheets for another round.
- **Not on the quilt.** A patch is 28 art pixels across, so it shows cloth only. Its tooltip has the words.

To build: move the fills from `prototypes/crew-card/glyphs.js` into `GLYPHS` in `scripts/camp-art.mjs`, which packs them into `Media/FeedGlyphs.tga` and `CampSheet.glyphs`. The mission list names its glyph by key, and a test like `tests/feed_glyphs_spec.lua` checks that every mission's glyph is on the sheet. DESIGN.md's "Feed glyphs for kinds of news" line then covers missions too.

## Where it shows

- **Its own tab**, "Weekly missions", first in the sidebar's Trophies group: the week's prize in a small Camp scene, the missions, and the quilt under them. The name fits the sidebar at every window size (91 of 102px, without a pill). The look and the motion are in DESIGN.md, Weekly missions; the layout was picked from three in `prototypes/crew-card-weekly.html`.
- **A New badge in the menu,** as Our story had: until the tab is opened, or for 14 days, and not on a fresh install or without a Crew. The full name leaves no room for the pill, so the tab is called "Missions" while it has one.
- **What's new is sewn on when you open the tab:** the missions done since you last looked, and the newest patch you haven't seen sewn on, usually last week's, also when a friend's news filled it late. What you last saw stays on this computer (`looked` in the saved quilt).
- **The quilt is a whole blanket from the first week:** calico squares wait where patches will go, so it never looks like an empty bag, which the first two betas did. This week's patch has the needle still in it, and no outline. The look was picked in four rounds in `prototypes/crew-card-quilt.html`.
- **The quilt starts with the first week somebody did something,** so nobody's first patch is a blank one. A quiet week after that is still sewn on, in linen.
- **News.** A finished card and an epic are each one Crew-wide Feed entry, with a chat line and a toast. A mission you finish yourself gets a chat line and a toast too, only for you and only on the computer that saw you do it, also when a friend did it first; it's no Feed entry (Core's `missionDone`). When the same moment finishes the week or does the epic, only that news is told. Before sync settles that news waits for While you were away, so the mission is told. A friend's single square is only a line in While you were away. Clicking any of these toasts opens the tab.
- **Trophies.** At 1, 3, 5, 10, 25 and 50 finished cards, and one for the first of each epic. Trophies stay, prizes don't.

## What a finished card gives

A prize that lasts about a week and then goes. BFF can't give items, gold or anything else in the game, so a prize is something that happens to the Camp, which is on every tab and in While you were away.

| Prize | What the Crew sees |
|---|---|
| **A feast** | Two laid tables, a bonfire, and Members hopping by it |
| **A bard drops by** | A visitor with a lute sits down by the fire, notes drifting up |
| **Northern lights** | Bands of green, purple and blue move across the sky |
| **A whelp moves in** | A small green dragon by the bedrolls |
| **Party hats** | Everyone wears one, asleep too, over the head piece they chose |
| **The fair** | Two striped tents and balloons behind the Members |
| **Green fire** | Fel green flames, all week, with sparks. Not purple, which is the goal flare. The one prize that shows at any width, in the Pocket Camp too |
| **Fireworks** | A rocket now and then, all week |
| **Epic: gold** | A golden whelp and a golden bonfire. Only an epic gives it |

- **Known from the first day.** The tab's prize box shows it in a small Camp scene. Which prize it is follows from the Crew code and the week, like the card, so nothing is sent. The eight are one shuffled ring per Crew, so each comes back after eight weeks.
- **It starts the moment the card is finished**, and lasts to the end of the week after. So a card finished in the last hours before the reset still gives a whole week, and an early one gives more.
- **One at a time.** Finishing the next card replaces the prize that's up. An epic's gold replaces the week's own prize.
- **Then it's gone.** Only the patch on the quilt stays. A week without a finished card is just the usual Camp.
- **For the whole Crew**, whoever did the squares. No ranking.
- **Nobody loses their seat.** Tables and tents stand at the tree line behind the Members. The bard and the whelp sit down only where there's room, after every Member. The sky prizes give way to daylight's look (paler, not gone) and keep clear of the sun and moon.
- **Seasons.** When a seasonal decoration and a prize want the same spot, the prize gets it: it's shorter.
- **The setting** "Show the Camp" covers prizes too. With the Camp off there is no prize to see, only the card and the quilt.

Considered and left out: a Camp that grows for good with each finished card (a prize should be this week's news), swapping next week's squares as a prize (the Crew would have to agree on it), and a prize for who did most (ranking).

## The record

One small owner-written field in the Member's record, and no new message type:

```lua
card = {
  w = 2973,                     -- the week
  d = { fish = 1798644048 },    -- squares done, and when
  last = { w = 2972, d = {} },  -- the week before, for friends who were offline when it ended
}
```

- A square is done by whoever has it in `d`. The cloth, the count and the fire are worked out from the records held.
- The prize needs nothing of its own in the record: this week's and last week's squares say whether each card was finished, and the later one decides. Each computer keeps the prize a card won in its patch (`prize`), so a ninth prize later doesn't change what old weeks won.
- Patches are kept on each computer, like the Diary, so two quilts can differ a little, and a new Member's starts empty. They belong to the Crew's slot and are never dropped. A new Member still sees last week's prize: `earlier` in the saved quilt remembers it once seen, without a patch. The quilt grows downwards, and the tab scrolls.
- **A patch settles late.** It follows incoming records through the week after, while `last` still travels, and is fixed after that.
- **A patch keeps who did each square,** as a Member id on each thread of its cloth: `cloth = { fish = { { class = "MAGE", shade = 1, by = "<Member id>" } } }`, earliest first and everyone, though only eight colours show. After two weeks no record says it any more, so it can't be added later. The middle has everyone who did either version of the epic, or for the fire everyone who joined in. No screen counts or ranks it. In those two weeks the cloth follows the records held: if a Member Leaves or is Removed, a square somebody else did too loses their thread, and one only they did keeps its colour. A patch from a backup keeps all its threads ([our-story.md](our-story.md#what-it-does)). After that the cloth is fixed. Remove takes a Member's id out of every patch, old ones too, and an old patch keeps the colour. When two ids turn out to be one Member, yours are renamed; a friend's old id is found with `Ledger:resolve`.
- **The quilt is in Our story and in backups,** from 3.5.0: every patch, with who did what. **Import a backup** merges it week by week into the quilt here. See [our-story.md](our-story.md#the-quilt). It is still never sent to the Crew.
- **Mission keys are for good.** Patches hold them, so a key is never renamed or used for another mission.
- **Finished stays finished.** Once a client has seen a card or an epic finished, it stays so there, even if a Member leaves or is Removed.
- **No protocol bump.** A client that doesn't know `card` keeps the field and passes it on (`wellFormed` in `Core/Ledger.lua` checks only the fields it knows). Its Member just isn't on the card until they update.
- **Checked like any field:** `card` gets a shape in `RECORD_SHAPE`. Mission keys a client doesn't know are ignored, not refused, so a newer pool doesn't make a record unreadable.
- **Several installs:** `OwnCopies.merge` takes every square either copy has, week by week, at the earliest time. Weekly counts and baselines stay on each computer.
- **Traffic:** a square done is a change with "later" urgency. Progress towards a square is never sent.

## How BFF knows a mission is done

- **BFF sees it already:** levels, professions, clears, deaths, Legacy Points, Spares, Looks and Together marks.
- **Statistics:** the game keeps its own count of things like hugs, flights and drownings. BFF keeps each statistic's value from the week's first login on each Character, and compares. `GetStatistic(id)` gives the value as text, `--` when it never happened. The IDs are from the game's data files for build 1.60.1.71619.
- **New watching:** zones visited, dungeon bosses, rares and elites, levels without dying, types of fish this week, gathering, and resting at an inn.
- What was done before the week's first login with BFF doesn't count. A session that runs past the reset takes a new baseline then, so what comes after belongs to the new week.
- Counted missions add up over a Member's Characters: three quests here and seven there are ten.

How each of the ones that need new watching is decided:

| Mission | Done when |
|---|---|
| `zones` | The Member's Characters have been in 3 different zones this week, as Snapshot reads the zone. Cities count |
| `boss` | `ENCOUNTER_END` with success in a party instance, any boss, not just the final one |
| `rare`, `epicRares`, `epicRareElite` | The Rare watch sees a kill of a rare, on the list or not, killed before or not |
| `elite` | The same watch, for a target the game classifies as elite. A value that reads secret doesn't count |
| `deathless`, `epicDeathless` | A Character gains a level (or 3) with no death since the level before, or since the week's first login if that is later |
| `fishTypes` | 3 different types of Catch this week, first catches or not. Extras count |
| `epicPagle` | Any of Nat Pagle's quest fish, caught before or not |
| `gather` | `core:gathered` 15 times: herbs, ore and skins |
| `waveZones` | The wave count goes up in 3 different zones |
| `hugElite` | The hug count goes up with a living elite you can attack as your target, and you haven't died 30 seconds later |
| `facepalmDeath` | The facepalm count goes up within 5 minutes of a death. Five, so there's time to run back if a ghost can't emote |
| `violinKill` | The violin count goes up with a dead creature as your target that you had the tap on |
| `lolDungeon` | The LOL count goes up in a party instance |
| `rest` | 10 minutes with `IsResting()`, added up over the week while logged in |

**Emotes are tied to a moment.** "Wave 10 times" was only a key to press ten times. Now an emote counts by where you are, what you have targeted or what just happened, so doing it again in the same spot gives nothing. The game's count says that you did it, and Core notes the moment (time, target, place, zone, your last death) at each `CRITERIA_UPDATE`, before the count is read a second later. It keeps the moments until the count can be read, and any of them will do: a second's generosity is better than a hug that didn't count. A hug and a death belong to the Character, and the first hug that lasts 30 seconds counts. Logging out after a hug counts as living. The missions have new keys, since a key is never used for another mission. The first beta's five are kept in `Missions.RETIRED`, so a week done with them still reads right; they're never drawn, and a finished week keeps the missions it was finished with.

Postage (1148) comes as money with coin textures, so it isn't a number. The mission only needs it to change.

## What it says

| When | Words |
|---|---|
| Heading | WEEKLY MISSIONS · 3 days left |
| The prize box | This week's prize / The fair comes to town / 5 of 8 |
| Finished | The Crew did all 8! / The fair comes to town / 8 of 8 |
| An epic, with the eight unfinished | The Crew did the epic! / A golden whelp and a golden fire |
| A square nobody has done | Open |
| Your own count, while it's open | 6 of 10 (only you see it) |
| The fire | Any mission lights it, then "3 by the fire" |
| An epic, open | Epic, a bonus |
| Foot of the card | Do one that's done to add your colour |
| Alone in the Crew | Friends who join your Crew get the same missions |
| Hover a square | The mission, who did it and when |
| Hover a patch | Week of 28 Dec: 7 of 8, and the epic |
| Feed and toast, finished | The Crew did all of this week's missions! The fair comes to town. |
| Chat line and toast, your own mission | Mission done: Take 5 flights |
| Feed and toast, epic | Simba and Simbad cleared Onyxia's Lair. Epic! |
| While you were away | 3 weekly missions done by Simone and Simbad |

Finished cards and epics from before you joined, or before sync first settled, are kept without news, as for Crew goals.

## In Core

Core decides, UI renders (`docs/design/code-structure.md`).

| Module | Does |
|---|---|
| `Core/Missions.lua` | The pool as data: key, words, glyph, kind, group, how it's seen and how many it takes. No logic |
| `Core/CardWeek.lua` | Pure: which week it is on the card, and when a week starts, per region |
| `Core/CrewCard.lua` | Pure: the draw, the epic, the prize, and the card worked out from the records held. A port of `prototypes/crew-card/rules.js` |
| `Core/Quilt.lua` | Each week as this computer has seen it: which squares are done, by whom and in which colours, whether the card and its epic are finished, the prize it won, and what is news. Saved in the slot as `quilt`. Also checked copies of its patches for Our story, and merging a backup's into it |
| `Core/CardView.lua` | The words, names, colours and patches `core:crewCard()` returns |
| `Core/CardProgress.lua` | Your own week: baselines per Character, counts, and which squares are now done. Takes facts, writes `card` |
| `Game/Statistics.lua` | Reads the statistics the week's card needs, on `CRITERIA_UPDATE`, at most once a second. Guards secret values |
| `UI/CardTab.lua` | The tab: prize box, missions and quilt, and when each thing is sewn on |
| `UI/PrizeBox.lua`, `UI/Cloth.lua`, `UI/Sewing.lua` | The prize box; cloth, stitches and patches; the new patch flying to the quilt |
| `UI/CampPrizes.lua`, `UI/CampScene.lua` | Draw `camp().prize` |

- `core:crewCard()` is the ready-to-render read: the squares with their words, glyph, colours, names and your count, the prize with its Camp scene, the quilt, and what's new since you looked. `core:crewCardSeen()` says you've looked.
- `camp()`, `pocketCamp()` and the away summary's `camp` carry `prize`, as they do `season`.
- Weeks are numbered by `CardWeek`. A week has the number the prototype gives the Monday before it starts.
- Only the statistics on this week's card are read, not all of them.

**Tests:** the draw against a fixture made by `rules.js`, for many Crew codes and weeks; no kind twice, none back within five weeks, one epic in four; the card from records in any order; finished stays finished; a week turning while logged in; two installs merged; `--`, money and secret values from the statistics; an unknown mission key; every mission's glyph on the sheet.

## Building it

Each step can be merged on its own. Nothing shows to players until step 4.

1. **Raids first.** The Barrow Deeps ends with Sonya Darkhallow (3490) and Hyjal Summit with The Wild King (3349), so BFF sees both cleared (`docs/research/boss-kills.md`, Forever's two raids).
2. **Rules:** `Missions`, `CrewCard` and the record field, with tests.
3. **Seeing missions done:** statistics and the new watching.
4. **The tab,** the quilt, the glyphs, the Feed entry and the Trophies.
5. **The prizes,** in the Camp, the Pocket Camp and While you were away. The card shows no prize line until then.

A minor release with a headline in What's new. `CONTEXT.md`, `DESIGN.md`, `docs/design/camp.md` and `code-structure.md` change with the step that needs them. The sim gets a way to do a square as any Member, end the week and pick the prize.

## Dev

With the sim running (`/bffdev`):

- `/bffdev card` has a random simulated Member online do an open square, and `/bffdev card epic` the epic. The console's **Card square** button does it for the selected Member.
- `/bffdev card finish` does squares until the card is finished.
- `/bffdev card week` ends the week: everything on the card moves one week back, so the card is sewn onto the quilt and the squares are open again. The clock and the draw stay as they are.
- `/bffdev prize <key|gold|off|auto>` puts up a prize, whatever the card says.

`/bffdev stats` (`Dev/StatsWatch.lua`) starts and stops watching every statistic. Each change is printed with its ID, and saved in `BFF_DB.devStats`. `/bffdev stats show` opens a report to copy: the card's 38 statistics for every Character it was run on, then the changes. `/bffdev stats clear` empties it. Tested in `tests/stats_watch_spec.lua`.

`prototypes/crew-card/stats-test/install.sh "<AddOns folder>"` makes a small addon of its own from the same file, **BFF Stats Test**, for trying it beside a released BFF. It starts by itself, shows a checklist of missions that turns green as they count, and keeps its own saved data (`BFFStatsTest_DB`), with your emotes' text so it's clear which had a target.

## Not in this

Competitions ([#442](https://github.com/Shtian/bff-wow/issues/442)), missions players write themselves, streaks, and a card per Member.

## Checked in game

With **BFF Stats Test** on Forever, on two Characters (2026-12-30):

- **Per Character.** A hug, a facepalm and a drowning on one Character didn't show on the other, so a baseline per Character works.
- **At once.** All 50 changes came with `CRITERIA_UPDATE`. None had to be found by polling.
- **Emotes count without a target.** One of each was enough.
- **In a dungeon too.** In Hall of Thanes, entering, two kills, a meal and a health potion were all readable while inside, and nothing was secret. Raids and battlegrounds are untried.
- **Never done reads `--`**, not `0` or nil, so `tonumber` gives nil and BFF has to read that as 0.
- **Seen counting (18 missions):** dungeons entered, health potions, quests, flights, hearthing, posting and buying auctions, creatures, postage, drinks, food, all five emotes, falling and drowning.
- **Not seen changing, but the older Character has a number (11):** factions, battlegrounds played and won, honorable kills, duels won, fishing, recipes (1734, 3216, 1745 and 1748), bandages, elixirs, setting up camp and critters.
- **Biggest hit (193) is dead:** `--` on a Character with 6,550 kills, so "Beat your biggest hit ever" was taken out.

## To check in game

1. Do emotes with a target count too? `hugElite` and `violinKill` need it. Can a ghost facepalm, and does it count?
2. Does entering the same dungeon twice count twice (932)? If so, "Set foot in 2 dungeons" can be done in one.
3. The recipe statistics for the other professions: 1729, 1730, 178, 1735, 1740 and 1741.
