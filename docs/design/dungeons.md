# Dungeons

Answers [Together tab: friends and dungeons on a level line](https://github.com/Shtian/bff-wow/issues/111) and [click a friend for shared dungeons, and a Show menu](https://github.com/Shtian/bff-wow/issues/112), part of [Overlap finder](https://github.com/Shtian/bff-wow/issues/110), the level-overlap finder #1 left for v2. Domain vocabulary from `CONTEXT.md` (**Dungeons**, **Can play**, **Fits**). The look was picked from the prototype on branch `prototype/overlap-finder` (`prototypes/overlap-finder.html`, variant A, round 2).

## The idea in one line

A **Dungeons** tab answers "who can I play with, and where?": the Crew's Characters and the game's dungeons sit on one 1–60 level line. The line itself is the answer: friends above the axis, every dungeon below it, and the level ruler for the whole span. An answer line in words was tried and dropped (#109 playtest): it repeated what the line and level ruler show.

## Rules

- **Can play** stays the Roster's rule: within 3 levels (`Core.CAN_PLAY_LEVELS`) of the Character you play.
- **Fits** is separate: a Character fits a dungeon when its level is inside the dungeon's range. A friend can fit a dungeon you fit and still be too far from you to play together, and tooltips say so ("fits, but 5 levels from you").
- **People, not Characters.** Counts and names are per Member; Alts belong to their person. A Member counts once, through their Character closest to your level, so two Characters of one Member within 3 levels count once, and an Alt is named "Simbad (alt)".
- **Who shows on the line:** every other Member's Main and the Character they're playing; your own Character being played. Offline Members show unless the Show menu's Offline Members is off. Alts show only with its Alts on (yours too). The toolbar says what's hidden ("3 alts, 2 offline hidden"): an offline Member hidden by the filter counts once, as offline, and Alts count among the Members still shown. Characters the Roster hides (Left, Removed, unseen for 30 days) never show.
- **Which Characters count:** every Character the Roster shows, Alts included, so a hidden Alt still makes its Member fit a dungeon. The friends filters only change what's on the line: the dots on dungeons still count offline Members.
- **Dungeons shown:** every dungeon; the Onyxia attunement while Attunements is on; one "Raids 5" entry at 60 while Raids is on; with Only near your level on, just those whose range comes within 10 levels of you.

## Dungeon table

`Core.DUNGEONS`, in `Core/Dungeons.lua`: a name, `from` and `to` levels, `kind` (`dungeon`, `attunement` or `raid`), `forever` (new in WoW: Forever; not the Feed's **New**), `where`, a raid's `size`, and `questHeader` when its quests sit under another quest-log header than its name (the four Scarlet Monastery wings under "Scarlet Monastery", Lower and Upper Blackrock Spire under "Blackrock Spire").

- The classic dungeons with their usual recommended ranges. These are rough and should be checked against Forever's own dungeon finder once it's live.
- The nine new Forever dungeons, from Blizzard's [Explore the New Dungeons of World of Warcraft: Forever](http://worldofwarcraft.blizzard.com/en-us/news/24301455) (Oct 20 2026): Hall of Thanes 13–18, Ruins of Lordaeron 15–20, Excavation Site 24–29, City of Dalaran 28–33 (needs an attunement), The Drowned City 35–40, Krol'dok Stronghold 40–45, Alcaz Prison 48–53, Blackmaw Hold 55–60, Shaper's Terrace 58–60.
- The Onyxia attunement, 55–60.
- Raids at 60: Molten Core, Onyxia's Lair, Zul'Gurub, and the two new Forever raids The Barrow Deeps (10-player) and Hyjal Summit (20-player). Their levels aren't published; 60 is assumed.

## Core's read

`dungeons(measure)` returns the whole tab ready to lay out, or nil before you play a Character (see `Core:dungeons` for every field). Core places everything, so the UI shows no state it worked out itself:

- **Geometry** is `Core.DUNGEONS_LAYOUT`: 24px per level, 16px before level 1 and 90px after 60, up to 4 label rows (`rows` says how many are used, so the rest goes to the lanes), and as many dungeon lanes as the bars need (`lanes`). `decades` are every other ten levels, from the 10 tick to the 20 tick, 30 to 40 and 50 to 60, shaded on the line, and every tenth level's tick is marked `decade` for the overview. Positions are pixels from the track's left edge. `measure(text, font)` is the UI's text width in Skin's `small` or `tiny` font; offline tests leave it out and widths are estimated from the length.
- **Groups:** the Characters shown, one group per level. Its Characters are ordered you first, then whoever is online, then Mains, and the first leads the label ("You", or the Member's name, with `alt` when it isn't their Main) with "+N" for the rest.
- **Label rows:** labels are placed you first, then groups with someone online, then nearest your level, each in the first of the 4 rows (row 1 nearest the axis) where it keeps 6px from its neighbours. A label that finds no room has `row` nil: only its dot shows, with a count when merged.
- **Bars:** one per dungeon shown, from its first level, as wide as its range or its content (name, Forever mark, up to 4 Member dots and "+N"), whichever is wider. Bars start at their first level's left edge, as the can-play band does, and `range` is the plate: the whole cells of its level range (the whole entry for the raids, whose one level is narrower than it). `past` is set on dungeons you've outlevelled. Each other Member who fits it is listed once, through their Character closest to your level, online first. They're placed most relevant first (ones you fit, then by how many Members fit, then by level) in the first lane with room, 3px apart; a bar with no room opens a new lane, so every dungeon shown is on the line. With Attunements and Raids on that's 11 lanes.
- **Quests for it:** every quest in a Crew Member's shared log (yours too) whose quest-log header is the dungeon's `questHeader` or name, counted once however many have it. The game files a dungeon's quests under the dungeon, not where they're picked up (checked on Forever, #372). The Raids entry collects its raids' quests. A bar with any has `questsText` ("2 quests"), drawn after its dots in Smoke Muted and counted in its width. The offline and alts filters don't change it: it's about the Crew's logs, and each Member shares one log. Headers come in the holder's client language and the table is English, so other clients' quests just don't count yet.
- **Hovering a level:** `levels[n]` is what the line says at level n, "28 · 6 dungeons" (or "no dungeons"), counting the dungeons shown that fit it.
- **Hover links:** each bar's `groups` are the indexes of the groups on the line whose level it fits, and each group's `bars` the bars it fits.
- **Tooltips:** a group lists each Character: Member, Character, level, alt, online, and "can play" or "N ahead" / "N behind". A bar gives its name, kind, range and where it is, "New in WoW: Forever", "You fit", "You need N more levels" or "You've outlevelled it", each Member who fits (with online and "fits, but N levels from you" over 3 levels apart), or "No friend fits it yet", "Almost: Simone (2 short)" for Members up to 3 levels short of it, and, when it has quests, "2 quests for it in the Crew" over each quest (title, level) with who has it ("You" first, then friends in class colour), lowest level first.

## Picking friends

`dungeons(measure, selected)` takes the memberIds picked on the line. Unknown ids are dropped; `selected` in the result is what's left, and `clear` ("Clear") is set while any are.

- **Clicking:** each group has `memberIds`, the other Members in it (never you). `Core.selectDungeons(selected, memberIds, add)` gives the new pick: a click picks that group's Members, shift-click (`add`) adds them, and clicking exactly what's picked clears it. Your own dot (no memberIds) changes nothing.
- **Shared:** a dungeon shown is `shared` when you and every picked Member fit it, through any of their Characters. Everything else is `faded`, and so is a group with no picked Member (yours never fades).

## Show menu

`dungeons().show`: the menu ready to draw, its choices saved as settings with no section, so they're account-wide, survive a reload and stay off the Settings page (`docs/design/settings-and-release.md`).

| Section | Option | Setting | Default |
|---|---|---|---|
| CREW | Offline Members | `dungeonsOffline` | on |
| CREW | Alts | `dungeonsAlts` | off |
| DUNGEONS | Only near your level (±10) | `dungeonsNear` | off |
| DUNGEONS | Attunements | `dungeonsAttunements` | on |
| DUNGEONS | Raids | `dungeonsRaids` | off |

Then a two-column key (Fits your level, Attunement, New in WoW: Forever, Members who fit it) and the help line "Drag or scroll to move along the levels. Click a Member to see where you fit together."

- **Raids:** one entry, `kind` `raids`, named "Raids 5", starting 6px left of 60 for its diamond. Its tooltip is "Raids at 60" with `raids`: each raid's name, `detail` ("40-player · Blackrock Mountain") and `forever`.
- **Empty stretches:** with Only near your level on, `empty` has the text "No dungeons shown at these levels", the action "Show all levels", the `setting` it turns off and `spans`, the stretches of the line (`left`, `right`) with nothing in a lane. Nil otherwise.

## Showing

`UI/DungeonsTab.lua`, a sidebar tab after Professions; `/bff dungeons` opens it (`/bff together` too, as a hidden alias). It keeps to the panel's size, redrawn while the panel is resized:

- **Type:** a step larger than the rest of the panel, since the line is read at a glance: Skin's Text (14) where Core measures `small`, and Small (12) where it measures `tiny`.
- **Toolbar** (36px): the Character name in class colour followed by a level badge, an "alt" tag when you're on an Alt, and at the right the hidden note, Clear while friends are picked, and a "Show" button with a filter icon before it (Skin's drawn icons: Arial Narrow has no such glyphs, nor ▾). The Play Times tab's "Show:" picker has the same icon, and the Roster's sort button an up and down arrow. The button opens the Show menu under it: 300px, its key in two columns, Skin's checkboxes, each change redrawing the line straight away. Escape or a click outside closes it.
- **Picking:** a click (a press that moves under 4px) on a friend's dot or label picks them; shift adds. Clear, Escape, or a click on the line's empty space clears it. Picked-out friends and dungeons fade to 30%; shared dungeons get a 1px light outline. Hovering a friend lights up the other labels of the Members in it. The tab takes the keyboard only while the menu is open or friends are picked, and never in combat, so Escape otherwise closes the panel as before.
- **Empty stretch:** while the whole visible window is in one of `empty.spans`, "No dungeons shown at these levels · Show all levels" sits over the lanes; Show all levels turns the filter off and centres the line on you again.
- **The line** scrolls sideways (drag or mouse wheel). Opening the tab glides it 260px to the Character you play over 0.7s, easing out; a drag, the wheel or the level ruler takes over at once. When the lanes are taller than the window, dragging pans up and down too. Only the label rows in use take room above the axis. Every other ten levels has a 2% cream wash, edge to edge on the tenth levels' ticks (10 to 20, 30 to 40, 50 to 60). Ticks every level, numbers every 5 and at 1; your level is a light flag on the axis (Ash plate, Night Window number), with a 1px line (28% cream) down from it through the lanes, so a bar it crosses is one you fit. The can-play band has 1px gold edges, a 4% gold fill and a "Can play · 39–45" label giving the range.
- **Reading the line:** the toolbar pairs the Character name with a level badge. The can-play band shows the inclusive level range, bounded by levels 1 and 60. Axis numbers only appear when fully visible. Crew labels stay inside the visible area when they fit without overlapping another label in the same row. A dungeon near level 60 whose name and dots are wider than its range, and would run past the line's end, has its label to the left of its bar, ending one inset before the bar starts, so the bar still shows the real range (the Raids marker, a label itself, slides left to end at level 60); a dungeon you can't do still never sits below an overlapping one you can.
- **Hovering the line:** a 1px guide (16% cream) at the level under the cursor, and that level's `levels` text on a Raised Plate tag on the axis (not at your level, which has its flag). Hovering a bar marks its range on the axis: a 10% white wash with 55% edges.
- **Hover links:** hovering a bar keeps the friends who fit it (`bar.groups`) as they are and fades the rest of the friends and bars to 30%; hovering a friend does the same for the bars they fit (`group.bars`). Leaving puts them back.
- **Friends** above the axis. With the Camp on (the Lit Camp Rule), each group is its lead Character's Camp head, a seven-row portrait with a class-coloured hood (`dungeonHeadCloth` under `dungeonHead`) at the rows' 2 units, standing on a 2px ground line: Online Green while someone there is being played, Ash for yours, Offline Grey otherwise. A head where someone's being played, and yours, hops one art pixel for 0.25s every 4.2s, each group on its own beat (from its level), so who's playing moves on the line. With the Camp off, a class-coloured dot per level on a rail, ringed green while someone there is being played and grey otherwise, as the map pins; yours has a light outline. Labels in Ash with the level and "+N", and a stem down to the head or dot; an online friend's label starts with a 6px green dot, as the panel header's.
- **Dungeons** below the axis. A bar's plate covers its levels' whole cells, edge to edge like the can-play band, with 2px end caps; its name and dots run on past the plate, unplated, when they're wider. Plates are in the Camp's dither (the Lit Camp Rule), tiled at the rows' art unit: a solid 20% cream plate with 75% white caps when you fit; a 50% checker (`Media/Dither50.tga`) at 13% cream with 22% cream caps ahead of you; a staggered 25% dither (`Media/Dither25.tga`) at 9% cream with no caps, and the name and dots at 78%, once you've outlevelled it. Caps stop 2px short of the top and bottom, so the corners step. The attunement's plate is the 25% dither at 16%, square, inside its dashed edge. Hover lights the plate. The Forever mark on what's new in Forever, a dashed edge round the attunement's plate, a diamond before "Raids 5", and a 6px class-coloured dot per Member who fits. The name follows the visible part of the bar. At the edges, quest counts and then the other details give way to the name. Slivers too narrow for a readable label retain their tooltip.
- **Level ruler** (38px) shows the whole track with a tick per level, numbers at 1 and every tenth level, class-coloured dots for friends and a gold marker for you. Hover for the level and dungeon count. Drag the outlined window from where you grabbed it or click outside it to jump. Double-click empty space on the chart to return to your level. "‹ You" or "You ›" appears when you scroll yourself out of view.

## Telling people

The README lists the tab ("Dungeons together": "near" would read as the world map pins) with its gallery slide, `08-together` (`docs/gallery/slides.json`, from `shots/together.jpg`), and `/bff together` among the commands (#113).
