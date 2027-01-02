# Changelog




































































































## 3.7.0
<sub>2027-01-02</sub>

- *(minor)*
  Weekly missions now pop up as they happen: a toast and a chat line when you finish one, and a toast when the Crew finishes the whole week. Click it to open Weekly missions.

## 3.6.0
<sub>2027-01-01</sub>

- *(minor)*
  A New Year thank you and a boat trip for your Crew.

  The first time you log in after updating, you'll find a note from me and a link to All of us. Sail past the isles, count hats on the beach or leaf through the almanac.
- *(patch)*
  The popup about Weekly missions looks right.

  Its button is now wide enough for its words, and a small quilt fills the empty space beside the text. The same goes for the top of What's new.

## 3.5.1
<sub>2026-12-31</sub>

- *(patch)* Internal: the changelog on CurseForge is easier to read.

## 3.5.0
<sub>2026-12-31</sub>

- *(minor)*
  Weekly missions: small things for your Crew to do each week.

  Eight missions a week, the same for the whole Crew, on their own tab: wave in 3 zones, clear a dungeon, catch 3 types of fish. Anyone can do any of them, whenever they play. Do all eight and something happens to your Camp, from a feast to fireworks. One week in four there's an epic too, as a bonus. Every week becomes a patch on your Crew's quilt, and finished weeks earn trophies.
- *(minor)*
  BFF sees it when your Crew clears The Barrow Deeps or Hyjal Summit.

  Beat Sonya Darkhallow or The Wild King together, and your Crew gets the raid's trophy. Clearing either raid can be a week's epic too.
- *(patch)* Internal: added a development command that shows which of the game's statistics change.
- *(patch)*
  The BFF window opens bigger, so more fits without scrolling.

  If you've moved or resized it, it stays as you left it.
- *(patch)*
  BFF's icon in the game is now the Camp's fire.

  Point at the minimap button and embers rise from it.
- *(patch)*
  Our story and your backups have your Crew's quilt in them.

  Import a backup sews the weeks you're missing back onto the quilt. It brings the Crew's trophies back to the Feed too, which it left out before.
- *(patch)* Internal: the Weekly missions tab says New in the menu until it's opened, or for 14 days.

## 3.4.0
<sub>2026-12-30</sub>

- *(minor)*
  BFF finds your Crew faster when you log in

  If your Crew ended up in another channel, BFF now looks for your friends after a minute when you're alone, instead of after five. Find them in Settings messages them straight away, so you rarely need to ask a friend to press it for you.
- *(minor)*
  BFF finds friends who are playing an Alt

  When your Crew has ended up in different channels, BFF now tries up to 4 Characters each friend played lately, instead of only the last one. Two friends who are both on Alts can find each other again.
- *(patch)*
  Fixed BFF staying in your Crew's old channel when you play on two computers

  If your Crew changed channel while you played on one computer, BFF on the other could keep listening in the old one until you logged in again, and your friends showed as offline.
- *(patch)*
  Fixed BFF staying offline when the game locks you out of your Crew's channel

  The game sometimes shuts one player out of a channel their friends can still use, and BFF then told you to log out and back in, which didn't help. It now moves to a new channel and brings your Crew along.

## 3.3.0
<sub>2026-12-29</sub>

- *(minor)*
  The moon over the Camp is the real one

  It grows, turns full and thins out on the same nights as the moon outside your window, and matches the one on bffcamp.com.

## 3.2.0
<sub>2026-12-28</sub>

- *(minor)*
  Our story: your Crew's days together, on a map at bffcamp.com

  A new page in the menu gives you a link to copy. Paste it into your browser to watch where your Crew went and what you did, day by day, and to light your Crew's fire on the globe. BFF never contacts the site itself: nothing leaves your computer until you open the link.
- *(minor)*
  Import a backup from bffcamp.com to get your Crews back

  New computer, or lost your BFF data? Save a backup of your Crew's story on bffcamp.com, and bring it back under Settings, or on the first screen after a fresh install. Your Crews, Diary, trophies and settings come back. It only adds: nothing you have now is replaced.
- *(minor)*
  While you were away tells you when Our story has something new

  Your first clear of a dungeon, 100 days together, or a year since it all began: now and then the popup has a line that opens Our story. At most one every two weeks, and only when there is other news.
- *(patch)* Internal: Design prototypes are no longer part of the download.
- *(patch)*
  The counts on Feed and Spares are easier on the eye

  They're a small dark pill with a gold dot now, instead of a gold square.

## 3.1.0
<sub>2026-12-25</sub>

- *(minor)*
  A game crash no longer erases what your friends had already seen.

  A rare kill or a catch from just before a crash comes back from your friends when you log in. The same goes for what you did on another computer.
- *(minor)*
  You're still you when you join again after losing your BFF data.

  On a new computer or after losing your data, join with the Crew code. BFF recognises your Characters and gets back what your friends kept, instead of starting you over as a new Member.
- *(minor)*
  Claims, Spares and Clears stay yours when two Members become one.

  If you were in the Crew twice, for example from two computers, what friends had under either name now follows you. Friends need this version to see it.
- *(minor)*
  BFF now keeps a Diary of where your Crew went and what you did.

  It holds the zones you and your friends visited each day, levels, deaths and professions, and every dungeon clear you were in. It stays on this computer and nothing shows it yet. Turn it off or delete it in Settings, under Sharing.

## 3.0.0
<sub>2026-12-25</sub>

- *(major)*
  Your Crew can update to BFF 3 at its own pace.

  Friends on BFF 2 and 3 still sync with each other. Two friends on BFF 3 send smaller updates during play. Anyone still on BFF 1 needs to update to sync again.
- *(minor)*
  BFF now finds friends who ended up in a different channel than you.

  When the game breaks your Crew's channel, BFF moves to a new one, and a friend who was offline at the time could stay behind for good. BFF now reaches out to missing friends every 10 minutes, so you end up in the same channel again without pressing Find them.
- *(minor)*
  Compare outgoing sync traffic in a live graph.

  Use /bff debug traffic to compare the whispers BFF sends with the estimated size of the same updates in full format. Close the graph to stop measuring.
- *(patch)* Internal: Removed AceComm and separated addon whispers, chunking and compression from Crew logic.
- *(patch)* Internal: Bug reports no longer fill up with "No player named ..." lines caused by other addons.

## 2.40.0
<sub>2026-12-24</sub>

- *(minor)*
  Friends at a vendor or the auction house now move in the Pocket Camp.

  At a vendor they toss junk into a bag that gulps it down and pops out a coin. At the auction house they raise a bidding paddle and win a sword, a gem or a shield.
- *(patch)*
  Find them suggests when a friend could try it instead.

  Your friends may be behind on an earlier channel, where your own search can't reach them. If your Crew has changed channels before and BFF finds no one, it now suggests asking a friend to press Find them while you're both online.

## 2.39.2
<sub>2026-12-21</sub>

- *(patch)*
  Bug reports show who BFF sees in your Crew channel.

  When a friend is online but missing from your Camp, the report shows whether BFF sees them in the channel, when it last heard from them, and how their news is reaching you.

## 2.39.1
<sub>2026-12-21</sub>

- *(patch)*
  Report a bug and Get in touch have clearer icons.

  Look for the beetle to report a bug and the three-dot speech bubble to get in touch. The beetle also marks Bug report in Settings.

## 2.39.0
<sub>2026-12-20</sub>

- *(minor)*
  Try on hats and preview pets in Settings.

  Hover over a choice to see it on your larger Camp figure. Click to keep it, or move away to return to your saved look.
- *(patch)* Internal: Isolated the development simulator from live Crews and rebuilt its console so test Crews restart on UI reload.
- *(patch)* A gold outline marks the main action on BFF buttons.
- *(patch)* Crew, Roster and Spare decisions now open in BFF’s own dialogs.
- *(patch)* Use Reset name when renaming a Crew to restore its automatic name.

## 2.38.1
<sub>2026-12-20</sub>

- *(patch)* While you were away now shows your Character by the fire when a BFF update is your only news.

## 2.38.0
<sub>2026-12-19</sub>

- *(minor)*
  While you were away now illustrates your Crew’s news and shows the dates it covers.

  Follow your friends from moonlit waterfalls to snowy peaks as they level up. Five landscapes and five smaller illustrations take turns on login. Meet a new Character in the meadow or celebrate a first dungeon clear.

  React with the same icons as in the Feed and toasts, and watch a flower bloom when you pay Respects.

## 2.37.0
<sub>2026-12-19</sub>

- *(minor)*
  Right-click one of your Alts in the Roster and choose Remove Alt to remove it for everyone in this Crew. Playing that Alt again adds it back.
- *(patch)*
  Renamed Remove to Hide and clarified that the player stays in the Crew. Click Hidden Members at the bottom of the Roster to unhide them.

## 2.36.0
<sub>2026-12-18</sub>

- *(minor)*
  Toasts now show at a glance what kind of news they bring.

  Each toast has a coloured square behind its picture, a small label like LEVEL UP or DIED, and a clearer timer bar in the same colour. Hover a toast whose text is cut short to read all of it.
- *(patch)* Fixed “Find them” stopping at an empty channel when your Crew had moved further ahead.
- *(patch)*
  Reactions now come to life when you give them.

  A Cheer's popper fires confetti, a flower for Respects drops its petals, and a Welcome waves.

## 2.35.4
<sub>2026-12-18</sub>

- *(patch)*
  BFF looks for your Crew after joining on a new PC.

  If you joined and never synced, BFF waits 15 seconds, then checks up to five more channels for someone online. This also works for joins saved before this update. If combat or an instance interrupts the search, BFF tries again once the connection has been back for 15 seconds.

## 2.35.3
<sub>2026-12-17</sub>

- *(patch)* Made catch groups easier to scan with more space between groups and icons.
- *(patch)* Internal: Write message fields in a fixed order, so the same data always makes the same message.

## 2.35.2
<sub>2026-12-17</sub>

- *(patch)*
  Moved Play Times next to Roster and Feed and made section headings easier to read. Roster XP bars line up beside zones in wide windows and below them in narrow ones.
- *(patch)*
  Catches shows each count beside its level range and fishing locations below the fish. Hover a recent catch to see its full details in a narrow window.
- *(patch)*
  Drag the new level ruler in Dungeons to see where your Crew can play. The chart shows your can-play range and keeps names and levels readable as you scroll. The Show menu now fits smaller windows.
- *(patch)*
  Aligned Feed times beside the reaction buttons and let long entries and reaction lists wrap so you can read them in a narrow window.
- *(patch)* Made Play Times easier to scan with six-hour blocks, a gap before the weekend and a scale showing Members or weeks.
- *(patch)*
  Profession ranks now run from dark brown to copper, with amber at 300. The grid shows a rank key, the number of professions in your Crew and which column you’re sorting by.
- *(patch)*
  Long quest titles now wrap, and Crew details move below them in narrow windows. Four ticks show how far friends have progressed on each quest.
- *(patch)*
  Settings highlights your selected headwear and pet, labels the None options and groups related controls under their switches. Your display name now appears when you first open Settings.
- *(patch)*
  Made Spares easier to scan with item quality colours, a clearer drop area and room for long claim details in narrow windows.
- *(patch)*
  Kept the Trophy shelf to one row so more goals stay visible. See all now sits in the heading, and longer medal names can wrap. Medal borders are even on all sides, and goal icons match the height of the title and progress text together.
- *(patch)*
  What's new marks each unread release with one gold dot.

  Dates line up on the right. Click a change marked "+" to read the full note. Hovering shows the kind of change beside the icon, clear of the text.
- *(patch)*
  The BFF window's title has the Forever mark beside it, and shortens to "BFF" when the window is narrow so the Crew picker and online count stay clear.
- *(patch)* Icon borders on Trophies, Spares, Catches and the Feed are the same width on every side, whatever your UI scale.
- *(patch)*
  Dungeon names stay inside their level bars. Short bars use names like Scholo and UBRS when space is tight. Hover for the full name.

## 2.35.1
<sub>2026-12-16</sub>

- *(patch)*
  Dungeon and raid entrances have deeper shadows, livelier torches and more detailed treasures. Friends on the Dungeons tab now wear little class-coloured hoods.

## 2.35.0
<sub>2026-12-16</sub>

- *(minor)*
  The Quests tab shows how far your friends have got with a quest, as a small bar at the end of the row. Hover the quest for their step in words and your own objective counts. You see a friend's bar once they've updated BFF too.
- *(patch)* Refined the Camp’s fire, glowing logs and drifting embers, and added detail to outfits and sleeping quilts.
- *(patch)*
  Refined Camp pets, shapeshifts, flying mounts, fishing, profession scenes and class effects. Ghost Wolf and travel form now trot through four poses.
- *(patch)* Refined the illustrations on empty tabs and made the purple Crew goal flare easier to see behind the trophy cup.
- *(patch)* Added distant mountains to the Camp and Pocket Camp, opened a clearing around the fire and softened the winter snowline.

## 2.34.2
<sub>2026-12-14</sub>

- *(patch)*
  The spinning wheel, the skinned boar, the Warlock's shadow bolt and the Shaman's lightning are lighter, so they stand out from the ground by night and by day.
- *(patch)*
  The Feed's pictures and the empty-view scenes are easier to see on the dark panel: the profession books, the leaving figure, Cheer's popper and Ding's arrow are bolder, and every empty scene gets a warm glow of firelight.
- *(patch)*
  In the Camp, Orc and Undead heads look more like themselves (a broad, tusked Orc and an Undead with an open jaw), Troll ears are shorter, Gnome hair is a softer pink, and the templar, centurion and dwarven helms show your eyes through a slit.
- *(patch)*
  On the Pocket Camp, fights no longer freeze after the hit: warriors lunge and recover, rogues recover between stabs, a hunter's arrow flies and the bow kicks back, a mage's blast lingers, and a priest's or druid's spell trails off.

## 2.34.1
<sub>2026-12-14</sub>

- *(patch)*
  BFF tells you which channel number to type for the Crew chat.

  When you log in already in the Crew chat, BFF says its number once, and Settings shows it next to the Crew chat's name. If you type in BFF's hidden channel by mistake, BFF tells you nobody sees it and gives you the Crew chat's number. If you're not in the Crew chat, it tells you its name and points you to Settings for the password, and if there's no Crew chat yet, it asks you to set one up there.

## 2.34.0
<sub>2026-12-14</sub>

- *(minor)*
  Settings can find Crew members who are online but don't show up.

  A new Troubleshooting section in Settings has "Find them", which checks BFF's next channels and moves you to your Crew. Its (?) explains when to use it. A Bug report button there opens /bff report.

## 2.33.1
<sub>2026-12-13</sub>

- *(patch)*
  Pocket Camp friends hold their weapon or tool in their hand.

  Someone fighting, mining, crafting or gathering on the right of the fire now turns to face it as a whole, so a raised sword, hammer or pick no longer floats beside an empty hand. Someone who hops for a ding in the middle of a fight on the left of the fire faces it too.

## 2.33.0
<sub>2026-12-12</sub>

- *(minor)*
  Hear when a friend earns a Legacy Point.

  When a friend's Legacy Points go up, the Feed says so, for example "Kari reached 3 Legacy Points". It shows as a chat line and a toast, and in While you were away beside their name. A friend's first total after they update BFF makes no entry.

## 2.32.0
<sub>2026-12-12</sub>

- *(minor)*
  See each friend's Legacy Points when you hover them.

  Hover a friend on the Roster, or an awake friend in the Pocket Camp, to see their account's Legacy Points total, for example "Kari's Legacy Points: 23". Friends show a total once they run this version of BFF.

## 2.31.0
<sub>2026-12-12</sub>

- *(minor)*
  Friends by the fire turn to face it, blink, and nod.

  Someone seated on the left of the fire turns so the lit side of their clothes faces the flames. Everyone seated or hopping by the fire gets a thin orange rim on the edge facing it, lighter by day. Now and then they blink, and their head and hat dip for a moment while their name stays put. A gnome's goggles don't blink, and a helm that covers the eyes hides the blink.

## 2.30.2
<sub>2026-12-11</sub>

- *(patch)*
  The Feed has pixel pictures in the Camp's style.

  Feed entries and toasts show small pixel pictures drawn like the Camp instead of spell icons: a cup for Crew goals, a skull for deaths, an arrow for dings, a star for max level, a book for profession news and more. Cheer, Respects and Welcome have their own pictures too. Rare finds still show the item.

## 2.30.1
<sub>2026-12-08</sub>

- *(patch)*
  Fixed BFF staying out of a Crew channel the game broke.

  When the game breaks the Crew's channel, BFF now moves to the Crew's next one as it was meant to. Before, it could miss the game's message, so friends stopped showing online and leaving a Crew could hang on "Can't switch Crew until your leave finishes". A Crew chat the game won't let you into now says so, too.

## 2.30.0
<sub>2026-12-06</sub>

- *(minor)*
  Friends in a dungeon now gather in a cave mouth, torches lit. Each dungeon has its own pair of props at the cave's foot, from a skull with candles to a treasure chest that is sometimes a mimic, and raids get horns, a skull and a red glow.
- *(patch)*
  The Pocket Camp makes more room around a cave, so it widens sooner for friends in a dungeon, and fits up to five to a cave.
- *(patch)*
  Internal: a dev-only `/bffdev mem` profiler that reports which functions allocate the most memory, in a window you can copy from. It starts each sample with a full collection, notices when the GC runs anyway, and leaves out calls a GC step landed in. The bug report window is now built by a shared `Skin.copyWindow`, which the profiler uses too. Nothing players see changes.
- *(patch)* BFF now creates about 80% less temporary data while you play.

## 2.29.0
<sub>2026-12-06</sub>

- *(minor)*
  The Dungeons tab now shows how many quests in the Crew's quest logs are for each dungeon, such as "2 quests" on The Deadmines. Hover the dungeon to see which quests they are and who has each one. Scarlet Monastery quests show on all four wings, Blackrock Spire quests on Lower and Upper, and raid quests on the Raids bar. For now only quests from friends playing the game in English are counted.
- *(minor)*
  Dungeon and raid quests are labelled on the Quests tab.

  The Quests tab puts a dim "(Dungeon)" or "(Raid)" after the title of a dungeon or raid quest, the way the game's quest log does, so you can see at a glance which quests need a group.
- *(patch)* Internal: the Dungeons tab's helpers take one context table instead of separate arguments.

## 2.28.2
<sub>2026-12-05</sub>

- *(patch)*
  Internal: the panel's Camp, the While you were away Camp and the Pocket Camp are now dressed from one read of the scene facts in Core: the season, day or night, the lantern seats, mourning, the stray and the walk-in.
- *(patch)*
  The Crew chat's "The game won't let you into …" warning no longer stays after you switch to another Crew and back. It shows again only if the game refuses the name again.
- *(patch)*
  Internal: the Crew bound to your Character is now one Crew session in Core. It holds that Crew's Ledger, Feed, Spares, Goals, Pocket, Stray, Gossip and Play times and its flags, and switching, starting, joining, rejoining or leaving a Crew builds a new one.
- *(patch)* Your group stays seated next to you in the Pocket Camp after you switch Crew. Before, it waited for the group to change.
- *(patch)*
  Internal: Core opens Slots once for the current Ruleset and faction and works on that entry, and every read of a Crew's records, including other Crews', goes through Ledger.
- *(patch)*
  Your Main no longer follows the Character you play last.

  Your first Character is now your Main until you choose another with Set as Main, and a friend whose BFF hasn't set one yet gets their highest-level Character. Before, a friend on an Alt made their Main's dings show as "Alt" in While you were away and the Feed. "Main: most recently played" is gone from the menu.

## 2.28.1
<sub>2026-12-04</sub>

- *(patch)*
  Roster XP bars are purple now, like the game's own.

  Each bar shows its percent beside it, and it no longer looks like a line between rows.

## 2.28.0
<sub>2026-12-04</sub>

- *(minor)*
  Camp figures now look like their race.

  Each race has its own head, with male and female heads for Humans, Dwarves and Gnomes. It follows the Character you're playing, like the class colour, and shows on map pins too. Prefer the old look? Turn off Race-specific heads in Settings.
- *(patch)*
  Internal: every change to your own record now goes through one path in Core: Feed entries, the Camp's cues, Gossip's urgency, Crew goals, then the update.
- *(patch)*
  Catches lists Small Chest, Old Skull and Rusted Engineering Parts.

  They're fished on Forever, so they're Extras now instead of "Not on the list yet".
- *(patch)*
  Catches skips potions and greens that aren't on its list.

  They're random loot from wreckage and schools, not catches. Bloated fish and other listed greens still count.

## 2.27.0
<sub>2026-12-03</sub>

- *(minor)*
  A Quests tab: see which quests you share with friends, and find quests to do together

  The new Quests tab (`/bff quests`) has a tab for each friend's quest log, showing which of their quests are in yours and which they can share with you in a party, with Whisper and Invite. Yours shows your own log with the friends who have each quest, and Flagged lists the quests someone would like company on: flag one of yours to tell the Crew. Levels show as "[38]" in the game's difficulty colours, zones open and close like the quest log, clicking one of your quests opens it in the quest log, and shift-click links a quest in chat. Each friend shares the quest log of the Character they played last; friends on an older BFF show up once they update.
- *(patch)*
  Internal: the Quests tab's empty Flagged tab shows the empty state, a notice board with a bird hopping along its roof, in place of a lone line. The Quests tab is new in this release, so players never saw the line.

## 2.26.4
<sub>2026-12-03</sub>

- *(patch)*
  Friends see your zone once you land, not each zone you fly over

  While you're flying, a zone change no longer sends your whole record. It goes out about 10 seconds after you land, so a flight path costs one update instead of one per zone. Friends still see you flying and your map pin still moves during the flight.

## 2.26.3
<sub>2026-12-02</sub>

- *(patch)*
  Internal: friends no longer send a Member their own record back

  A reply to a friend's DIGEST that would carry your own record while an own change waits to go out now sends own DATA to everyone instead. Before, the reply gave that friend a version your DIGEST didn't list yet, and friends holding it sent your whole record back to you on every DIGEST until your own send went.
- *(patch)*
  Internal: the channel link decides what goes out next

  The link keeps everything it hasn't sent in one outbox and hands ChatThrottleLib one chunk at a time: short messages first, long messages one friend at a time, and a newer own record, DOING, WHERE or DIGEST replacing a waiting one to the same friend. It moves on if ChatThrottleLib hasn't called back for 30 s. The trace says when a waiting message was replaced. See ADR 0012.
- *(patch)*
  Friends see what you're doing sooner while you're in a dungeon

  Inside a dungeon or raid, what you're doing and the check BFF sends to stay in sync no longer wait behind your whole record. Before, they could take 10 seconds or more to reach friends after a fight or a level up.
- *(patch)*
  Internal: the addon loads on retail 12.1.7 without the out-of-date warning

  The TOC listed retail interface 120105 (12.1.5). It now lists 120107.

## 2.26.2
<sub>2026-12-01</sub>

- *(patch)*
  Internal: the sync trace times whole messages to each peer on a real clock

  When a message of several chunks has all gone to a peer and that took 1 s or more, the trace says how long, counted from its first chunk. Chunk waits now use `GetTimePreciseSec()`, since `GetTime()` jumps after a hitch. `/bff report` shows the slowest message this session in place of the longest chunk wait.
- *(patch)*
  Internal: a DIGEST that crosses a long DATA no longer makes friends send the record again

  A record in a DATA counts as on its way to a friend until its last chunk to them has gone out, plus 2 s, instead of for 2 s after hand-over. The link tells Core through a `progress` callback on `send`. If the link never says it went, the window ends 30 s after hand-over, and a failed send ends it at once.

## 2.26.1
<sub>2026-12-01</sub>

- *(patch)*
  Internal: the sync trace shows how long chunks wait in ChatThrottleLib

  A whisper chunk's trace line now ends with how long it waited in ChatThrottleLib when that was 1 s or more, and `/bff report` shows the longest wait this session next to the link state.

## 2.26.0
<sub>2026-11-30</sub>

- *(minor)*
  Added the Crew chat: any Member can pick a chat channel for the whole Crew in Settings, and BFF joins everyone to it. Turn off "Join the Crew chat" in Settings to stay out.

## 2.25.2
<sub>2026-11-29</sub>

- *(patch)*
  Someone who plays BFF from two computers now shows once in the Crew

  When a friend plays from a second computer, BFF used to show them twice, once per computer, with the same Characters. The Roster, Camp, Pocket Camp, Dungeons, Professions and map pins now show them once, with each Character's latest level and spot from whichever computer played it last.

## 2.25.1
<sub>2026-11-29</sub>

- *(patch)*
  A new Character that takes a deleted Character's name starts fresh

  When you delete a Character and give its name to a new one, BFF drops the old Character instead of keeping it as an Alt with the same name, so its professions and other stats no longer show up mixed in with the new Character's. The new Character's deaths also start at 0 instead of carrying over the old Character's count.
- *(patch)*
  Your Crew from before Rulesets is found again on any server of its Ruleset

  A Ruleset can run on more than one server, so a friend on another server than the rest of the Crew could lose their Crew after the Rulesets update. Now the no-Crew card asks "Is this where your Crew is?" instead of sending you to another Character, and placing it keeps your Characters on the Ruleset's other servers. Joining your old Crew's code also brings it back as you, instead of as a new Member, even if you already joined it as a new Member.
- *(patch)*
  Internal: /bff report shows a waiting Crew and the no-Crew card

  Without a Crew, the report says whether a Crew from before Rulesets waits to be placed, and what the no-Crew card says.

## 2.25.0
<sub>2026-11-29</sub>

- *(minor)*
  Flying friends' mounts beat their wings in the Camp

  A friend on a flight path rides a griffin, or a wind rider if you're Horde, that now beats its wing all the way up behind them and down under its belly, rising a little on each down-stroke, instead of just twitching the wingtip.

## 2.24.0
<sub>2026-11-29</sub>

- *(minor)*
  Each class fights its own way in the Pocket Camp

  A friend in a fight no longer just holds a blade. Warriors leap and slam with sword and shield, rogues stab, vanish and ambush, paladins swing a hammer in consecration under a crown, hunters shoot, mages throw fireballs and ice block, warlocks cast shadow bolts, priests smite and shield, shamans call lightning by their totem, and druids cast wrath and moonfire. A druid or shaman in a form still shows the form.

## 2.23.0
<sub>2026-11-28</sub>

- *(minor)*
  Horde flyers ride a wind rider

  On a Horde character, friends on a flight path in the Camp now ride a wind rider instead of a griffin, scorpion tail and all.
- *(minor)*
  Camp figures are more detailed, and sleepers now breathe

  Every figure has a shaded hood and tunic, hair under the hood, a gold clasp, a belt and boots, still in their class colour. An offline friend lies on their back under a quilt, seen from the side, and breathes, with the z's rising from their head.

## 2.22.0
<sub>2026-11-28</sub>

- *(minor)*
  Several Crews on one ruleset and faction

  You can now be in more than one Crew on the same ruleset and faction, and play with one at a time. Each Character remembers its Crew, and a new Character asks who it's playing with. Switch from the Crew menu at the top of the panel, or from Settings → Your Crews. `/bff start` and `/bff join <code>` work inside a Crew too: they start or join another and keep the one you were in. Leaving now names the Crew you leave. The other Crews see you as offline, not as having left. You can give each Crew your own name, and every Crew you leave is kept until you delete it, so you can rejoin it later.
- *(patch)*
  Internal: saved Crews per ruleset are now lists

  Each ruleset and faction now saves a list of Crews, a list of left Crews and each Character's last used Crew. Saved data from the one-Crew layout moves over at login.

## 2.21.0
<sub>2026-11-28</sub>

- *(minor)*
  The Pocket Camp shows a profession while you craft

  While your profession window is open, your figure shows that profession's animation, and your friends see it too, even at max skill. Before, it only showed for a minute after a skill point.
- *(minor)*
  The Pocket Camp shows you gathering

  Mining a node, picking an herb or skinning a corpse shows that profession on your figure for a minute, and your friends see it too, even at max skill. Before, it only showed on a skill point.
- *(patch)*
  BFF no longer calls a half-joined channel "too many channels"

  Sometimes the game holds on to BFF's channel without really letting it in (an empty row in your Channels settings), and joining again only makes it worse until you log out. BFF used to call this "too many channels" and tell you to /reload, which didn't help. It now leaves the channel and tries again, and if that doesn't work, it tells you to log out and back in.

## 2.20.0
<sub>2026-11-28</sub>

- *(minor)*
  Gathering in the Pocket Camp is animated

  A friend whose mining, herbalism or skinning goes up now shows which one: a miner swings a pick at a rock, chips flying and now and then a piece of ore; a herbalist kneels and picks flowers into a basket until the patch grows back; a skinner kneels over a boar with a knife. The status says "mining", "picking herbs" or "skinning" instead of "gathering".
- *(minor)*
  Crafting in the Pocket Camp is animated

  A friend whose alchemy, blacksmithing, enchanting, engineering, leatherworking, tailoring, cooking or first aid goes up now shows which one: an alchemist kneels at a bubbling flask that puffs and changes colour, a smith swings a hammer at a hot bar on an anvil, an enchanter points a rod at a glowing gem over a rune, an engineer works a gadget with a wrench until it bangs, a leatherworker scrapes a hide on a frame, a tailor sits at a spinning wheel, a cook stirs a pot over a little fire, and a first aider winds up a bandage. The status names it ("brewing potions", "smithing", "tinkering" and so on) instead of "crafting". Crafters take a little more room by the fire, so with several at once one friend may wait in "+1" until they're done.

## 2.19.2
<sub>2026-11-27</sub>

- *(patch)*
  Fishing in the Pocket Camp is easier to see

  A friend who's fishing now sits by a little pond: their rod arcs out over the water, the line hangs down to a bobber with ripples round it, and now and then a fish leaps. The old dark rod was hard to spot, and its line landed on the fire.

## 2.19.1
<sub>2026-11-27</sub>

- *(patch)*
  Internal: the link now goes down once chat messaging lockdown is in effect, even when the game turns it on after the restriction event, and sends nothing until it ends.
- *(patch)*
  Appear offline now shows you offline at once

  Turning on Appear offline used to leave you showing online to your friends for up to 12 minutes. Now BFF steps out of the Crew's channel, so they see you offline straight away. While it's on you don't get their updates either; you catch up as soon as you turn it off.
- *(patch)*
  Friends in a battleground no longer show as offline

  A friend in a battleground or other PvP match used to drop to offline after 12 minutes, because the game keeps BFF from sending anything there. Now they stay online for as long as they're in the Crew's channel, shown as "online · quiet" (or "by the fire · quiet" in the Camp) until you hear from them again. They still go offline when they log out.

## 2.19.0
<sub>2026-11-27</sub>

- *(minor)*
  Each Ruleset and faction now has its own Crew

  Play a Character on another Ruleset or faction and BFF shows the Crew you have there, or lets you start or join one. Your Crew stays on the Ruleset where your friends are, and on the others BFF tells you where it is. If BFF can't tell where your Crew belongs, it asks you once. If it lands on the wrong faction, you can bring it over from the other one until a friend is heard. Settings are shared by all your Crews, apart from Appear offline, which each Crew keeps. /bff report now shows which Ruleset you're on.
- *(patch)*
  Internal: Saved data now keeps each Crew in its own slot, with a Ruleset entry per Ruleset and faction that points at its active and left slot, and a changed Ruleset key is repaired by server ID or name. The first login after updating moves the existing Crew into a slot once and leaves the old saved keys in place.

## 2.18.0
<sub>2026-11-25</sub>

- *(minor)*
  Camp names now sit on pixel name tags you can read by day

  Each name in the Camp sits on a small dark tag with a pointer down to its figure, in the Tiny5 pixel font, class-coloured as before. Names used to be hard to read against the day sky; now they read the same by day, at night and in winter. The lunar lanterns step aside only when a tall hat or a flying friend lifts a name into them.

## 2.17.0
<sub>2026-11-24</sub>

- *(minor)*
  When the game breaks your Crew's hidden chat channel, BFF now moves the whole Crew to a new one by itself: no new code, nothing lost. If the game keeps refusing, the Roster says so and offers Report a bug.
- *(minor)*
  Leaving a Crew no longer forgets it: join again with the same code and your Crew, Feed, While you were away, reactions, goals and Removed list are all back. Starting or joining a different Crew still starts fresh.

## 2.16.7
<sub>2026-11-24</sub>

- *(patch)* Dying with a pet out no longer counts as two deaths.

## 2.16.6
<sub>2026-11-24</sub>

- *(patch)*
  Internal: Log each Crew channel join attempt and its outcome, and every Crew channel notice, in the sync log, and show the last join failure in /bff report
- *(patch)*
  Fixed being stuck on "Leaving the Crew" when BFF can't join its channel (wrong password or too many channels): leaving now finishes straight away, so you can start or join another Crew. The wrong-password message now says to leave the Crew and start a new one

## 2.16.5
<sub>2026-11-23</sub>

- *(patch)* Internal: Read shapeshift forms on the DOING tick again instead of after form events

## 2.16.4
<sub>2026-11-23</sub>

- *(patch)* Internal: Gate form and Ghost Wolf aura reads by class, events, and combat

## 2.16.3
<sub>2026-11-22</sub>

- *(patch)*
  Map pins no longer get stuck in the middle of the screen.

  With OpenMap installed, a Member's map pin could stay on screen after a fight with the map open, until the map was opened again.

## 2.16.2
<sub>2026-11-22</sub>

- *(patch)*
  While you were away is tidier after an update. When the update is all there is to show, its gold button opens What's new. With Crew news too, the update sits on its own band under the Camp, its What's new button at the band's foot. The change wraps instead of being cut off, the line above the scoreboard reads as a heading, and the buttons have more room.

## 2.16.1
<sub>2026-11-21</sub>

- *(patch)*
  More of Forever's new dungeons now count as Clears.

  Clearing Excavation Site, City of Dalaran, The Drowned City, Krol'dok Stronghold, Alcaz Prison, Blackmaw Hold or Shaper's Terrace now adds a trophy to your Crew's cabinet.

## 2.16.0
<sub>2026-11-21</sub>

- *(minor)*
  While you're alone in your Crew, the Camp saves lantern seats for your friends. Hover one for your Crew code, click it to put an invite in chat, or right-click it for the code box. Your pet naps on a seat, and the first friend you hear from walks in to take one.
- *(minor)*
  While you're alone in your Crew, your pet reacts to your news: it hops at a ding, holds up a fish or a star for a rare find or kill, and curls up by your grave after a death. In the Pocket Camp it watches the trophy cup and your fishing.
- *(minor)*
  While you're alone in your Crew with no pet, a stray may wander into the Camp and nap on a lantern seat. Click it to keep it as your pet, or right-click for "not now".

## 2.15.2
<sub>2026-11-21</sub>

- *(patch)* Fixed an error on an empty Trophies or Play times tab.

## 2.15.1
<sub>2026-11-21</sub>

- *(patch)*
  Deaths in battlegrounds and arenas no longer count.

  They no longer show up in the Feed, the Camp or the Crew deaths goal.

## 2.15.0
<sub>2026-11-20</sub>

- *(minor)*
  The Pocket Camp is now on by default.

  Your Crew's campfire shows on screen while you play. If you'd rather not have it, turn it off with Settings › Show the Pocket Camp. The one-time "New: the Pocket Camp" offer is gone.

## 2.14.0
<sub>2026-11-20</sub>

- *(minor)*
  The Camp now follows the game's day and night. By day the panel's Camp and While you were away show a blue sky, a sunny backdrop and the sun, and the Pocket Camp shows a daylit backdrop. By night you get the familiar night scene, now with a moon and a few twinkling stars. Fireflies, the firework and bats come out only at night. Turn it off with "Day and night" in Settings.
- *(minor)*
  When someone in your Crew runs a newer BFF, a chat line names the version and who has it, once per release, so you know to update on CurseForge.
- *(patch)*
  Internal: the Pocket Camp's live state (fishing and working, bedrolls, how long a pose is held, the trophy cup, the Spares crate and the figure menus) moved out of Core into its own module. Nothing you see changes.
- *(patch)*
  Internal: every panel tab (Roster, Feed, Trophies, Play Times, Spares, Professions, Dungeons, Catches, Settings and What's new) now has its own module behind one shared interface, and the panel only hosts them. Nothing you see changes.
- *(patch)*
  The Dungeons tab glides to your Character the first time you open it.

  Before, it only did so when you came back to the tab.
- *(patch)* What's new leaves out internal changes that don't affect what you see.

## 2.13.0
<sub>2026-11-20</sub>

- *(minor)*
  Choose a pet for your Camp figure in Settings › You › Look: a cat, dog, owl, frog, rabbit or fox. It sits beside you in the Camp, the Pocket Camp and While you were away, idles now and then, curls up asleep beside your bedroll and hops when you're cheered. Your whole Crew sees it. When the band is narrow, pets are left out first, so nobody loses their seat. Members on an older BFF don't see pets yet.
- *(minor)*
  The Camp dresses up for winter from 1 December to 2 January: snow on the ground, the tent and the bedrolls, a few falling flakes, a small decorated pine and twinkling lights on the tent, in the Camp, the Pocket Camp and While you were away. Turn it off with Settings › Seasonal decorations.
- *(minor)*
  The Camp dresses up three more times a year, in the Camp, the Pocket Camp and While you were away. Autumn (18 October to 1 November): a carved pumpkin by the fire, bats crossing the sky now and then, and a more orange fire. The lunar new year (22 January to 12 February): red and gold paper lanterns strung over the panel's Camp, and now and then a firework over the fire. Midsummer (20 June to 5 July): a bonfire, a Midsummer pole and fireflies. Turn them off with Settings › Seasonal decorations.
- *(patch)*
  The sidebar says Spares instead of Spare Items. The Dungeons tab, What's new, Settings and the empty Roster now talk about Members and the Crew instead of friends.
- *(patch)*
  The Camp keeps its full height at every panel size.

  The panel can no longer be made shorter than 460, and a smaller saved panel grows to fit. The Camp is the same height on every screen and UI scale.

## 2.12.0
<sub>2026-11-19</sub>

- *(minor)*
  Every empty tab now shows a small Camp scene with a headline and a line on what will fill it. While you're the only one in your Crew, the Roster shows the Crew code to hand out under your Characters, or, if you joined with someone's code, that you're waiting for the Crew.
- *(minor)*
  `/bff help` is a short grouped list, and `/bff help <command>` says more about one. Every tab has a command named after it: `/bff roster`, `/bff trophies`, `/bff playtimes`, `/bff dungeons` and `/bff whatsnew` are new, and the old `/bff goals`, `/bff when` and `/bff together` still work. A mistyped command suggests the one you probably meant instead of listing them all.
- *(minor)*
  Choose a head piece for your Camp figure in Settings › You › Look: a templar or centurion helmet, a dwarven or wolfskin helm, a cowboy, straw, top or wizard hat, a fez, beret, circlet, bandana, feathered cap, coonskin cap or horned helm. Your whole Crew sees it in the Camp, the Pocket Camp, While you were away, roster rows and toasts. Members on an older BFF don't see head pieces yet.

## 2.11.0
<sub>2026-11-18</sub>

- *(minor)*
  The Camp plays your Crew's Reactions as they arrive.

  A Cheered friend hops with a burst of gold, the first Respects grow a flower on the Grave, and a Welcomed Member stands and waves "hi!".

## 2.10.0
<sub>2026-11-17</sub>

- *(minor)*
  When you open the Trophies tab, it unveils Trophies you haven't seen yet: the latest win's medal stamps in with a gold sweep and a sound, and the other new medals on the shelf shine.

## 2.9.0
<sub>2026-11-16</sub>

- *(minor)* The Pocket Camp's tooltips now say how long a friend has been at it: "fighting · 3m", "in The Deadmines · 25m".
- *(patch)*
  Your Crew's member list no longer shows up in chat after a boss pull.

  BFF asked for it just as the pull locked chat down, and the answer came back unreadable, as a line like "[5. BFF…] *You". It now waits until the lockdown lifts.

## 2.8.1
<sub>2026-11-16</sub>

- *(patch)*
  The sync log in `/bff report` now notes the Crew channel's member list: the first one after joining, and every one BFF ignores and why. This helps track down friends who can't see each other.
- *(patch)*
  A friend in your Crew can reach you even when your game doesn't give BFF the Crew channel's member list. Before, BFF dropped their messages and you couldn't see each other online. Now a message from a Member BFF already knows makes them count as in the channel. It can take up to 5 minutes to see each other again. Messages from Characters BFF doesn't know are still dropped.

## 2.8.0
<sub>2026-11-16</sub>

- *(minor)*
  A crate by the Pocket Camp's fire says Spare notices are waiting.

  While there are Spare notices you haven't seen (new Spares, Claims and Gives, with chat lines and toasts off), a small crate sits by the Pocket Camp's fire. Its tooltip says how many, and a click on it opens the Spares tab, which clears it. Turn it off under Shown in the Pocket Camp in Settings.
- *(minor)*
  A gold cup over the Pocket Camp's fire marks a Trophy reached while you play.

  For an hour after the Crew reaches a Trophy during your session (a Crew goal, a dungeon or raid cleared, or a Rare slain), a small gold cup floats and sparkles over the Pocket Camp's fire. Its tooltip lists each one and how long ago, newest first, and a click on it opens the Trophies tab. Trophies reached while you were away don't raise it.
- *(minor)*
  Right-click a friend in the Pocket Camp to whisper, invite or find them.

  A right-click on another Member's figure opens a menu with their Character's full name: Whisper and Invite (the same as in the Roster), Show on map, which opens the world map where their map pin is (greyed out when BFF doesn't know where they are), and Open in panel. Your own figure, bedrolls and the fire have no menu, and it doesn't open in combat.
- *(minor)*
  The Pocket Camp can now fade in combat instead of hiding. In Settings, "Hide in combat" is now "In combat": Stay, Fade or Hide. With Fade, the whole Pocket Camp drops to the "Fade to" opacity (25% unless you change it) while you fight and comes back when combat ends. If you had Hide in combat on, it's still set to Hide.

## 2.7.0
<sub>2026-11-15</sub>

- *(minor)*
  Settings now open inside the BFF window, with switches.

  Settings is a page in the BFF window now, not in the game's Options, and opens from the sidebar, the minimap button's menu or /bff settings. Every on/off setting is a switch that glows like an ember while on, in the same sections as before.
- *(minor)*
  Shapeshifted friends show as their form in the Pocket Camp.

  A druid in bear, cat, travel, aquatic or moonkin form, or a shaman in Ghost Wolf, is drawn as that animal by the fire: the bear rears up and swipes, the wolf and the cheetah trot, and shifting puffs leaves or spirit wisps. Travel forms are only told to the Crew once held for half a minute.
- *(patch)* The knob of an on switch in Settings is dark and a bit bigger now, so it stands out on the ember.

## 2.6.0
<sub>2026-11-15</sub>

- *(minor)*
  Friends walk into the Pocket Camp and say hi.

  When someone in your Crew comes online, they walk in from the edge and wave. When someone logs off, they sleep in a bedroll by the fire for 10 minutes. Hover over the bedroll to see who it is and how long ago they left.
- *(minor)*
  The Pocket Camp shows who's playing together.

  Friends in your party or raid sit right next to you, and their tooltip says "In your group". Friends in the same dungeon or raid stand side by side in one shared doorway.
- *(minor)*
  The Pocket Camp shows who's playing an alt.

  A friend playing a character other than their main has "ALT" over their head. Hover over the Pocket Camp and their line says "on alt" too. Don't want it? Turn it off under Settings → Shown in the Pocket Camp.

## 2.5.0
<sub>2026-11-14</sub>

- *(minor)*
  The Pocket Camp can grow to fit more of your Crew.

  Drag its corner grip sideways to give it room for up to 18. It widens round the fire as people come online, and up or down still scales it.

## 2.4.0
<sub>2026-11-14</sub>

- *(minor)*
  The Dungeons tab is easier to read at a glance.

  A dungeon's bar now covers exactly its levels, with its name running on past it when it's longer. Bars are drawn in the Camp's pixel dither: solid where you fit, a checker ahead of you, and a faint dither once you've outlevelled them. A line runs down from your level through the dungeons, every other ten levels is shaded, and hovering the line says how many dungeons fit that level. Hovering a dungeon picks out the friends who fit it, and hovering a friend picks out their dungeons. With the Camp on, your friends stand on the line as their Camp heads, and the ones playing hop now and then. Opening the tab glides the line to you, and the overview at the bottom shows where the dungeons are and where your friends stand.
- *(patch)*
  Catches counts Whimsyfin and Raw Plated Armorfish as fish (48 types), and shows 14 chests, crates and trunks fished on Forever as Extras, in the waters where they are fished.

## 2.3.0
<sub>2026-11-14</sub>

- *(minor)*
  The Pocket Camp can be scaled.

  Drag the grip in its bottom right corner to make it bigger or smaller, and double-click the grip to go back to the usual size. "Lock its position" now locks its size too.
- *(minor)*
  The panel is lit by the Camp's fire.

  Its glow spills under the band and flickers with the flames, the night settles at the window's foot, and now and then an ember drifts down from the fire. Hairlines and washes are warmer, section labels open with a small spark, and your own row and the latest win catch the light.
- *(minor)*
  See what's new in BFF from the version under the panel's sidebar.

  A gold dot marks it while there are changes you haven't seen; click it for the newest updates, each change in a line with more under it. While you were away says once that BFF updated, and when an update needs your friends to update too, BFF names who's still on an older version.
- *(patch)*
  The Camp's tent is now a pavilion: a laced cone roof over canvas walls, its flaps tied back round the pole and its canvas lit on the side facing the fire.

## 2.2.0
<sub>2026-11-13</sub>

- *(minor)*
  Friends who are away (AFK) sit by the fire in the Pocket Camp.

  The Pocket Camp now shows when a friend is away: they sit by the fire with AFK over their head.

## 2.1.0
<sub>2026-11-13</sub>

- *(minor)*
  Rares: the Crew earns a Trophy for each of 30 rare mobs.

  The first time anyone in the Crew slays one of 30 noteworthy rare mobs, the Crew earns its Trophy (with a Feed entry, a toast and a While you were away line), shown in a new "Rares slain" grid in the trophy cabinet, plus a "Rares slain" Crew goal track.

## 2.0.0
<sub>2026-11-12</sub>

- *(major)*
  Updates from friends no longer arrive garbled or go missing.

  BFF now splits long messages into chunks itself, so one that arrives out of order or with a piece missing no longer shows up as unreadable, and a friend whose update got lost is asked for it again within about half a minute. Friends on an older BFF are still seen, but they see an "out of date" notice and stop seeing you until they update.
- *(patch)*
  BFF stops whispering friends it can't reach.

  A friend who logged out but still shows in the channel list is no longer whispered again every minute, and a friend who hasn't answered for 3 minutes (in a dungeon, say) is left alone until BFF hears from them again.
- *(patch)*
  Fewer messages: a friend who's behind gets caught up directly.

  A friend who is behind is now sent what they missed directly, instead of everyone in the Crew getting it again.

## 1.6.2
<sub>2026-11-12</sub>

- *(patch)*
  No more "No player named ... is currently playing" in chat when a friend logs out.

  It showed when a friend logged out while BFF still had messages queued for them.
- *(patch)*
  Members you removed stay removed.

  Friends no longer send you a Member you removed again after every sync. You still don't see them, and re-adding them brings them back as before.

## 1.6.1
<sub>2026-11-12</sub>

- *(patch)*
  The bug report records when friends join and leave the channel.

  The sync log (`/bff report`) now records every channel join and leave notice, to find out whether WoW: Forever tells BFF when a friend logs out.

## 1.6.0
<sub>2026-11-12</sub>

- *(minor)*
  Report a bug and Get in touch, from the panel's header.

  The panel's header has a bug button that opens the bug report (`/bff report`) and a message button that opens Get in touch, with links to GitHub issues and CurseForge to copy. The bug report window now says where to paste the report and what to add to it.
- *(minor)*
  The Pocket Camp shows what each friend is doing right now.

  Fighting, at a vendor or the auction house, resting at an inn, flying on a griffin, crafting or gathering, with a gold question mark when they hand in a quest. Dungeons and raids get their own doorway, and the fire flares purple for a Crew goal.
- *(patch)* Clicking a link in Get in touch no longer causes a Lua error.

## 1.5.0
<sub>2026-11-11</sub>

- *(minor)*
  The Pocket Camp: a small Camp to keep on screen while you play.

  An optional small Camp you can move anywhere: who's by the fire, in a dungeon or fishing, with animations for dings, deaths, rare finds and Crew goals. It's off by default, and BFF offers it once with a Tip: a small window the first time you log in, and a card in the panel until you answer.
- *(minor)*
  World map pins show friends' avatars and follow them as they move.

  Pins show each friend's Camp figure (or class icon with the Camp off) instead of a dot. While you travel, BFF shares your spot every 10 seconds or so (less often the more friends are online) instead of every 5 minutes. New settings: "Show your Crew on the world map" turns the pins off, and "Map pin size" (Small, Medium or Large) sets how big they are.

## 1.4.0
<sub>2026-11-11</sub>

- *(minor)*
  Type /bff report when syncing with your Crew goes wrong.

  Copy what it shows into your bug report. It holds your BFF and game versions, the state of BFF's link to your Crew, whether you're in a dungeon, and the recent sync log, which BFF now keeps all the time (and across reloads) instead of only while `/bff debug sync` is on. The report includes your Crew's Character names.

## 1.3.0
<sub>2026-11-10</sub>

- *(minor)*
  Character tooltips (Roster, Professions, Dungeons and the world map) now show the full name ("Moorwyn Stormgaard"), the Dungeons tooltips no longer run a friend's and their Character's names together, and Whisper and Invite now reach the Character on Forever. A friend's last name is known once they run this version.

## 1.2.2
<sub>2026-11-08</sub>

- *(patch)*
  Fixed fished herbs, rum and quest items showing under New on Forever in Catches: Spotted Sunfish, Stranglekelp and Rumsey Rum are now Extras, and items not on the list yet get their own section.

## 1.2.1
<sub>2026-11-08</sub>

- *(patch)*
  Fixed two problems with Forever's first and last names: BFF no longer whispers every message to your own Character (which doubled the Crew traffic), and a friend who logs out shows offline straight away instead of up to 12 minutes later.

## 1.2.0
<sub>2026-11-08</sub>

- *(minor)*
  Added `/bff debug sync`, a sync trace in chat: a timestamped line for each message sent and received (with its size, chunks and how late it arrived), the link going up or down and why, and Characters joining and leaving the Crew channel. Off by default, and off again after a reload. `/bff help` lists the commands.
- *(minor)*
  Fixed Crew updates lost on the way arriving up to 5 minutes late: a lost ding now comes back within about a minute, XP and gold reach friends within a minute, a failed send to one friend no longer stalls sync for everyone, and Crews of more than 10 Members compare every record over time.

## 1.1.0
<sub>2026-11-07</sub>

- *(minor)*
  BFF now records your **fishing catches** and shares them with your Crew: the first time you catch each type of fish or fishing find (when and where), and how many you've caught.
- *(minor)*
  A new **Catches** tab in the panel (or `/bff catches`) shows the Crew's fishing catches as a field guide: every type of fish and fishing find, filled in by whoever caught it first. Group it by where to fish or by type, pick what to show, and hover a fish to see who caught it first, when and where, and how many the Crew has caught. The bar on top counts the types caught towards the next trophy step, and the newest first catches show at the bottom.
- *(minor)*
  Catches are now news. A new **Types caught** track on the Goals tab has steps at 10, 20, 30, 40 and every type, each a trophy, a gold Feed entry and a toast. The Crew's first catch of a Nat Pagle fish or a Sunday contest fish is a Feed entry you can Cheer, named in the item's colour. While you were away gets a Catches section: "4 new types caught (Tor 3, Mira 1)", and a line for any rare find you missed. Everyday first catches stay in the Catches tab.
- *(patch)*
  Renamed four tabs in the panel sidebar: Goals is now **Trophies**, When is now **Play Times**, Spares is now **Spare Items** and Together is now **Dungeons**.
- *(patch)*
  Reworded the popup for a claimed Spare whose item is gone. It used to ask "Did you mail it to …?", which the Give, Not now and Withdraw buttons didn't answer. It now asks what happened to the item, with **Sent it**, **Ask me later** and **Got rid of it**.

## 1.0.1
<sub>2026-11-05</sub>

- *(patch)*
  Fixed Crews not syncing on WoW: Forever, which drops addon messages sent to custom channels: BFF now whispers each message to every other Character online in the Crew.

## 1.0.0
<sub>2026-11-05</sub>

- *(major)*
  BFF 1.0: the Camp joins the Roster, Feed, While you were away, Reactions, Crew goals and trophies, Spares, Play times, Professions and Together. Nothing breaks for an existing Crew; this marks the addon as complete for its first full release.
- *(minor)*
  Added the Camp: a pixel campsite of the Crew at the top of the panel and in While you were away, with graves, flowers and sparks for recent news, and a setting to turn it off.
- *(patch)*
  New Feed entries now show a small gold unread dot instead of a NEW tag on every row, and dungeons and raids new in WoW: Forever show an infinity mark.

## 0.5.0
<sub>2026-11-03</sub>

- *(minor)*
  The Goals tab is now a trophy cabinet: your latest win in gold, every Crew goal reached kept as a coloured medal on a shelf, a progress tile per goal, and See all for the whole cabinet.
- *(minor)*
  Dungeon and raid clears are Crew trophies: when your party kills an instance's final boss, the Crew gets a medal for its first clear, with a Feed entry, a toast and the party's names. The trophy cabinet now has a slot for every dungeon and raid. Only bosses BFF knows yet count: most of the classic dungeons and raids, Ruins of Lordaeron and Hall of Thanes, with the rest to follow.
- *(patch)* The When tab's grid now grows with the panel, filling the larger default size and any size you resize it to.

## 0.4.0
<sub>2026-11-03</sub>

- *(minor)*
  New Together tab (and `/bff together`): your Crew and the game's dungeons on one level line. See who can play with you, which dungeons fit you together, and who's a few levels short, with the nine new Forever dungeons marked NEW.
- *(minor)*
  Together tab: click a friend to see the dungeons you share (shift-click adds more, Escape or Clear to stop), and a Show menu to hide offline friends, show Alts, keep only dungeons near your level, hide attunements or show raids. Your choices are kept across reloads.
- *(minor)*
  The BFF panel opens bigger (640×520) and can be resized: drag the grip in its bottom right corner, down to the old 460×380 or up to 900×800. Every tab uses the extra room, and the panel reopens at the size and place you left it, on every Character. Double-click the grip, or use Reset BFF window in Settings, to put it back.
- *(patch)* Moved the panel's and While you were away's wording into Core, so it's tested offline. Nothing looks different in game.
- *(patch)* Kept a development file (`skills-lock.json`) out of the release zip. Nothing changes in game.
- *(patch)*
  Together tab: larger text, every dungeon on the line (no more "+N here"), a green dot on online friends' names, and Clear moved up next to Show. The answer line above the level line is gone, since the line and overview already show who you can play with and where. The Show buttons on Together and When get a filter icon, and the Roster's sort button an up and down arrow.

## 0.3.0
<sub>2026-11-02</sub>

- *(minor)*
  Each Character's professions and skill are now shared with your Crew. A new Professions tab (`/bff professions`) shows a grid of all twelve professions, a row per Member with their best skill in each, sortable by profession, and the Character tooltip lists each profession with its rank and skill. Characters not played since the Crew upgraded show no professions until they are.
- *(minor)*
  Profession progress is now Feed news with a Cheer: picking up a profession, reaching 75, 150 and 225 skill, and maxing it at 300, shown as a chat line, a toast and in While you were away.
- *(minor)*
  Added three Crew goals for professions on the Goals tab: Every profession in the Crew, Crew skill, and Everyone a Journeyman (each Member has a profession at the next rank). The Goals tab now scrolls.
- *(patch)*
  Refactored the settings into one list in Core, and Core now decides whether each live event becomes a chat line or a toast.
- *(patch)* The version number now shows at the bottom of the panel's sidebar and in the minimap button's tooltip.

## 0.2.1
<sub>2026-11-02</sub>

- *(patch)* Fixed CurseForge failing to process the release file: the zip no longer includes LibDeflate's documentation.

## 0.2.0
<sub>2026-11-01</sub>

- *(minor)*
  Restyled the panel and the While you were away popup with a flatter, modern look: a sidebar for Roster, Feed and Settings, a sort menu, a fixed-height window that scrolls, and the Feed as a timeline with an icon per event. Pause sharing is now called Appear offline and lives in Settings and the minimap menu.
- *(minor)*
  Added toasts for live Feed events, with a sound you pick and a position you drag, set in a new Toasts section in Settings.
- *(minor)*
  While you were away is now a scoreboard: a row per Character with their level, a bar for the levels they gained and their deaths, instead of everything joined onto one line.
- *(minor)*
  Added Reactions: cheer a Crew member's ding, pay respects for a death or welcome a new member with one click from the Feed, While you were away or a toast, and see who reacted to yours.
- *(minor)*
  Added Crew goals: a Goals tab with Crew levels, Everyone at level N and Crew deaths to reach together, and a Feed entry, chat line and toast when the Crew reaches one.
- *(minor)*
  Added a When tab: a heatmap of the hours your Crew usually plays, in your local time, from the last 4 weeks. Pick a Member to see their week, or right-click their row and choose "When does … play?".
- *(minor)*
  Added Crew pins on the world map: a dot where each Member was last seen, in their class colour, faded while they're offline. Hover a pin to see their Character, zone (or the instance they're in) and when they were last seen. Your spot is shared when BFF next sends your record, not on every step.
- *(minor)*
  Each Character's gold is now shared with your Crew and shown, in whole gold, in the panel's Character tooltip. Characters not played since the Crew upgraded show no gold line until they are.
- *(minor)*
  A Spare whose item has left your bags and bank (sold, mailed, traded, destroyed or equipped) is now noted on your Spares tab. If it's still gone at your next login, BFF withdraws it, or, if someone has claimed it, asks whether you mailed it to them so you can Give or withdraw it.
- *(minor)*
  Added Spares: offer items to the Crew with /bff spares add, Claim others' from a new Spares tab, and Give them to the earliest Claim, with notices and a Feed entry for each Give.
- *(minor)*
  Offer a Spare by dropping an item from your bags on the new drop slot in the Spares tab. BFF now refuses bound, quest and account-bound items, and /bff spares add only offers items you're carrying.
- *(patch)* Fixed the level arrow in While you were away showing as a box; it now reads "18 » 24".
- *(patch)* Reworded the Give confirmation and the Spares tab's hint: mail the item first, then Give it.
- *(patch)* BFF has its own icon: two linked rings, on the minimap button and in the AddOns list.
- *(patch)*
  New Reaction icons: fireworks for Cheer and a flower for Pay respects. The Reaction button on Feed entries is always shown, as on toasts, instead of appearing only on hover.
- *(patch)*
  Feed and toast icons are now easier to see: a square, full-colour picture for each kind of entry, with a faded edge in its colour. Dings show a plus.
- *(patch)* Fixed the Roster footer's Hidden and Removed counts sitting higher than the Crew code.
- *(patch)*
  Toasts lose their border and gold side bar: a thin line along the bottom shows the time each has left. The selected panel tab is a light chip instead of a gold bar.
- *(patch)* The toast sound in Settings is now a dropdown showing the chosen sound, like the game's own settings.
- *(patch)* Toasts stay on screen for 10 seconds instead of 6.
- *(patch)*
  Gold is kept for news: progress bars, toast timer lines, "You", given Reactions, "new" and max level in While you were away, and "left" are no longer gold, and a disabled Give is grey instead of faded gold.
- *(patch)* Section, day and column labels and Crew goal names are set in Friz Quadrata, and the smallest text is a size larger.
- *(patch)*
  The empty Feed shows a faint stretch of its timeline with "Nothing yet", and the panel before joining a Crew is centred, with Start and Join side by side.
- *(patch)*
  Tighter spacing at the top of While you were away, roomier Goals rows and Play times cells, and windows a touch more opaque.
- *(patch)*
  The panel's parts match: every bar is a neutral fill on a faint track, small buttons share one height, day labels look like section labels, the sidebar is plain text, and the roster tooltip opens beside its row. Map pins get a dark edge, and the minimap count sits on a small plate.
- *(patch)* A Skin button that becomes clickable again while the mouse is over it shows its hover straight away.

## 0.1.0
<sub>2026-10-31</sub>

- *(minor)*
  First release: the Crew panel with Mains and Alts, online status, sync between Members, the Feed, While you were away and the settings page.
- *(patch)*
  Fixed Trial accounts being invisible to the rest of the Crew: they now send like any other account, and can start a Crew.
