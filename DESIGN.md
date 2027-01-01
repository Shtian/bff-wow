---
name: BFF – Best Friends in Forever
description: A warm, quiet record of a friend group's adventures, kept in a dark in-game window.
colors:
  ember-gold: "#ffd14a"
  ember-gold-deep: "#f0a21c"
  brand-teal: "#3fd6e0"
  night-window: "#0e0d14"
  header-plate: "#1a1821"
  raised-plate: "#1b1a23"
  brand-navy: "#0b1a4a"
  ash-text: "#e8e6e3"
  smoke-muted: "#adabb8"
  dusk-dim: "#8c8a99"
  firelight-cream: "#ffecc8"
  hairline: "rgba(255,236,200,0.075)"
  border: "rgba(255,236,200,0.10)"
  hover-wash: "rgba(255,236,200,0.05)"
  bar-fill: "rgba(255,255,255,0.30)"
  bar-track: "rgba(255,236,200,0.08)"
  xp-purple: "#94008c"
  night-settle: "rgba(4,3,8,0.55)"
  online-green: "#70e370"
  offline-grey: "#54525e"
  feed-death: "#f2665c"
  feed-crew: "#66bfff"
  feed-spare: "#c799ff"
  feed-left: "#9999a8"
  on-gold: "#1a1400"
  quality-poor: "#9d9d9d"
  quality-uncommon: "#1eff00"
  quality-rare: "#3a9bff"
  quality-epic: "#b55cf5"
  quality-legendary: "#ff8000"
typography:
  window-title:
    fontFamily: "Friz Quadrata (FRIZQT__.TTF)"
    fontSize: "13px"
  heading:
    fontFamily: "Friz Quadrata (FRIZQT__.TTF)"
    fontSize: "12px"
  section:
    fontFamily: "Friz Quadrata (FRIZQT__.TTF)"
    fontSize: "11px"
  label:
    fontFamily: "Friz Quadrata (FRIZQT__.TTF)"
    fontSize: "10px"
  body:
    fontFamily: "Arial Narrow (ARIALN.TTF)"
    fontSize: "15px"
  text:
    fontFamily: "Arial Narrow (ARIALN.TTF)"
    fontSize: "14px"
  small:
    fontFamily: "Arial Narrow (ARIALN.TTF)"
    fontSize: "12px"
  tiny:
    fontFamily: "Arial Narrow (ARIALN.TTF)"
    fontSize: "11px"
  figure:
    fontFamily: "Arial Narrow (ARIALN.TTF)"
    fontSize: "18px"
  brand-display:
    fontFamily: "Cinzel, serif"
    fontSize: "104px"
    fontWeight: 600
    lineHeight: 1.06
  brand-title:
    fontFamily: "Cinzel, serif"
    fontSize: "96px"
    fontWeight: 600
    lineHeight: 1.06
  brand-banner-title:
    fontFamily: "Cinzel, serif"
    fontSize: "84px"
    fontWeight: 600
    lineHeight: 1.06
  brand-numeral:
    fontFamily: "Cinzel, serif"
    fontSize: "80px"
    fontWeight: 600
    lineHeight: 1
  brand-step:
    fontFamily: "Archivo Narrow, Arial Narrow, sans-serif"
    fontSize: "40px"
    fontWeight: 400
    lineHeight: 1.3
  brand-caption:
    fontFamily: "Archivo Narrow, Arial Narrow, sans-serif"
    fontSize: "34px"
    fontWeight: 400
    lineHeight: 1.38
  brand-banner-caption:
    fontFamily: "Archivo Narrow, Arial Narrow, sans-serif"
    fontSize: "32px"
    fontWeight: 400
    lineHeight: 1.38
  brand-lockup:
    fontFamily: "Cinzel, serif"
    fontSize: "26px"
    fontWeight: 600
    letterSpacing: "0.12em"
rounded:
  none: "0px"
  chip-step: "2px"
  brand-frame: "10px"
  brand-icon: "22%"
spacing:
  gap: "6px"
  inset: "12px"
  inset-popup: "14px"
  header: "30px"
  nav-row: "30px"
  roster-row: "44px"
  roster-row-compact: "52px"
  feed-entry: "38px"
  goal-tile: "78px"
  medal: "40px"
  section-top: "12px"
components:
  button-primary:
    backgroundColor: "#26242d"
    borderColor: "rgba(255,209,74,0.8)"
    textColor: "{colors.firelight-cream}"
    typography: "{typography.text}"
    rounded: "{rounded.none}"
    height: "24px"
    width: "96px"
  button-secondary:
    backgroundColor: "rgba(255,255,255,0.06)"
    textColor: "{colors.ash-text}"
    typography: "{typography.text}"
    rounded: "{rounded.none}"
    height: "24px"
    width: "96px"
  button-small:
    backgroundColor: "rgba(255,255,255,0.06)"
    textColor: "{colors.ash-text}"
    typography: "{typography.small}"
    rounded: "{rounded.none}"
    height: "20px"
  button-disabled:
    backgroundColor: "rgba(255,255,255,0.06)"
    textColor: "{colors.dusk-dim}"
    typography: "{typography.text}"
    rounded: "{rounded.none}"
  progress-bar:
    backgroundColor: "{colors.bar-track}"
    textColor: "{colors.bar-fill}"
    rounded: "{rounded.none}"
    height: "6px"
  section-label:
    textColor: "{colors.dusk-dim}"
    typography: "{typography.label}"
  window:
    backgroundColor: "{colors.night-window}"
    textColor: "{colors.ash-text}"
    rounded: "{rounded.none}"
  window-header:
    backgroundColor: "{colors.header-plate}"
    textColor: "{colors.ember-gold}"
    typography: "{typography.window-title}"
    height: "{spacing.header}"
  nav-item:
    textColor: "{colors.smoke-muted}"
    typography: "{typography.text}"
    height: "{spacing.nav-row}"
  nav-item-selected:
    backgroundColor: "rgba(255,236,200,0.13)"
    textColor: "{colors.firelight-cream}"
    rounded: "{rounded.chip-step}"
  edit-box:
    backgroundColor: "rgba(0,0,0,0.35)"
    textColor: "{colors.ash-text}"
    typography: "{typography.text}"
    padding: "0 8px"
    height: "24px"
  badge:
    backgroundColor: "rgba(255,255,255,0.08)"
    textColor: "{colors.ash-text}"
    typography: "{typography.small}"
    height: "14px"
  news-pill:
    backgroundColor: "#29262b"
    textColor: "{colors.firelight-cream}"
    typography: "{typography.tiny}"
    rounded: "8px"
    height: "16px"
  toast:
    backgroundColor: "{colors.night-window}"
    textColor: "{colors.ash-text}"
    width: "330px"
    height: "46px"
  brand-frame:
    backgroundColor: "{colors.night-window}"
    rounded: "{rounded.brand-frame}"
---

# Design System: BFF – Best Friends in Forever

## Overview

**Creative North Star: "The Campfire Ledger"**

BFF is the record a group of friends keeps by the fire: who went where, who dinged, who died, who left a bag of loot for the others. The window is dark and calm so it sits quietly over the game world. Gold marks the moments worth noticing: a title, a highlight in the Feed, the one action that matters. Everything else is ash and smoke greys on near-black.

The system has two registers. **In the game** it's a ledger kept by the fire: flat, dense and legible at 10–15px, built from solid colour textures and 1px hairlines, so it never depends on Blizzard's frame templates. The Camp's fire lights the panel under its band, so the window is warm near the fire and darker at its foot (the Firelit Window Rule), while rows, bars and text stay flat. **On brand surfaces** (the CurseForge gallery, README banner, docs) the same palette sits over the game's own scenery. Teal joins gold as a thin accent, taken from the icon's second ring, and depth comes from the screenshot behind and a soft shadow under each frame.

BFF has its own flat skin. It deliberately rejects Blizzard's parchment, stone frames and ornate gilded borders.

**Key Characteristics:**
- Near-black windows (97% opaque) over the game, with 1px hairlines in firelight cream at 7–10% for structure, lit by the Camp's fire under its band.
- Ember Gold is the only accent in the game, and it means news. The Trophies tab's trophy colours are the one deliberate exception (and Catches shows items in their quality colours), and even there gold is news. Gold and teal appear together only on brand surfaces.
- Friz Quadrata names things (titles, headings, labels) and Arial Narrow carries everything else in the game. Cinzel and Archivo Narrow stand in for them on the web. The Camp's name tags are the one exception, in the pixel font Tiny5 (the Two Faces Rule).
- Square corners in the game; rounding is faked with stepped pixels only where a chip needs it.
- Small pixel glyphs in the Camp's own art carry the meaning of each Feed entry and each Reaction, so the Feed reads as part of the scene above it. Game icons are kept for the game's own things: items, professions on their tab, trophies, dungeons.

## Colors

A night palette: one warm accent glowing against cool, slightly violet near-blacks, plus small semantic colours for kinds of news.

### Primary
- **Ember Gold** (ember-gold): window titles; news text (the Feed's max level, joined and goal entries, the label, plate and timer of toasts for them, the featured label in While you were away); a goal bar once complete; "can play"; the primary button; unseen-count badges; a New Feed entry's unread dot; checkbox ticks; and the Play times heatmap, where it's a scale rather than news. On brand surfaces it's the solid title colour and the numerals of a how-to; **Ember Gold Deep** (ember-gold-deep) is the gold half of the braid divider. In the game it's the spark's arms and an on switch's track, an ember rather than news.

### Secondary
- **Brand Teal** (brand-teal): the brand icon's second ring. On brand surfaces: the teal half of the braid divider and of a frame's top line, and a faint light on slides without scenery. The addon never uses it as a UI colour, and its own icon is the Camp's fire (In-game icon).

### Neutral
- **Night Window** (night-window): every window's background, at 97% opacity in the game (toasts 88%). At 95%, bright world text read through a panel's empty space.
- **Header Plate** (header-plate): the title bar strip.
- **Raised Plate** (raised-plate): surfaces that sit a step above the window.
- **Brand Navy** (brand-navy): the icon's background, and the top of brand-surface gradients.
- **Ash Text** (ash-text): body text.
- **Smoke Muted** (smoke-muted): secondary text, the Character line under a Member, headerRight labels, unselected navigation.
- **Dusk Dim** (dusk-dim): tertiary text: death counts, tiny captions.
- **Firelight Cream** (firelight-cream, `Skin.WARM`): every wash and hairline in the game, at low alpha, so the neutrals read as lit by the fire rather than by a white lamp. Bar Fill stays white.
- **Hairline** (hairline) and **Border** (border): dividers and 1px frame edges. Firelight Cream at low alpha, so they work on any plate.
- **Bar Fill** (bar-fill) on **Bar Track** (bar-track): every progress bar but Roster XP (Crew goals, Professions). Neutral, so colour on a bar means something. Open Crew goals fill in their track's hue (Trophy Colours Rule).

### Semantic
- **XP Purple** (xp-purple, `Skin.XP`): Roster XP only, on an 18% track of itself. It's the game's own XP bar colour, borrowed so the bar reads as XP at a glance, the way Catches borrow item quality colours. No other bar or UI accent is purple.
- **Online Green** (online-green): online dots and map-pin rings, ding edges, levels gained (the bar's jump, "+N" and "new"). **Offline Grey** (offline-grey) for offline.
- Feed kind hues: **feed-death**, **feed-crew**, **feed-spare** and **feed-left** name kinds of news for the Trophy Colours Rule's track hues and for toasts (`Skin.FEED_HUES`). The Feed's glyphs carry their own colours in their art.
- Class colours come from the game (`RAID_CLASS_COLORS`) for Character names and map-pin dots. Don't redefine them.
- Item quality, for trophy tiers (Trophy Colours Rule) and items in Catches, rare finds (Catch Colours Rule) and Spares only: **quality-poor** (Catches only), **quality-uncommon**, **quality-rare** (lifted from the game's #0070dd so it reads on Night Window), **quality-epic** and **quality-legendary**. Common items have no quality colour: no edge, and their name in Ash Text.

### Named Rules
**The One Ember Rule.** In the game, gold is the only accent. If everything glows, nothing happened. A window shows gold on its title, on what is genuinely news, and on at most one primary action. Progress, status and your own name are not news: open bars are neutral, "You" is Ash, a given Reaction has no gold edge, leaving is said in grey, and a disabled button is never faded gold. The Play Times heatmap uses gold as a scale. Professions reserves amber for skill 300. The Crew card gives an epic square a gold edge while it's still open, since the epic is that week's news (`docs/design/crew-card.md`). The Trophies tab adds colour on purpose, but not gold: see the Trophy Colours Rule. Toasts name their kind in its Feed hue (plate, label and timer), and only a highlighted toast takes gold.

**The Trophy Colours Rule.** The Trophies tab is meant to feel rewarding, so it is the one place colour is the point. Two scales, both borrowed from what players already read, and gold still means news:
- **Track hues** reuse the Feed kinds, so a goal looks like the news it makes: Online Green for Crew levels and Everyone at level N, feed-death for Crew deaths, feed-spare for the profession tracks (Every profession in the Crew, Crew skill, Everyone a Journeyman), feed-crew for Types caught, feed-death for Rares slain. Only on the track icon's 1px edge and its bar's fill (at 75%).
- **Rung tiers** use WoW's item quality colours, by how many rungs the track has reached: the 1st and 2nd uncommon, 3rd and 4th rare, 5th and 6th epic, the 7th on legendary. Every profession's medals are all rare. A dungeon clear is epic, a raid clear legendary. A Rare kill is rare, a rare elite's epic. Only as a medal's 1px edge, and its value (or instance) in the medal's tooltip.
- **Gold stays news:** the latest-win plate, and the value under a medal reached in the last 3 days, unless it was reached quietly (the silent baseline, or who counts changing). A complete goal's bar and its "Complete" are still gold. Nothing else on the tab is.
Hues and tiers are `Skin.TROPHY_HUES` and `Skin.TROPHY_QUALITIES`; don't use them anywhere else.

**The Catch Colours Rule.** The Catches tab's progress bar fills in 60% Firelight Cream and turns gold when the Crew completes the list. The Catches tab (`docs/design/catches.md`) shows the game's items, and players read an item's worth by its quality colour, so items there keep it, in the quality colours above (`Skin.ITEM_QUALITIES`), and only on items: a caught tile's faded 1px edge (55%, as a Feed picture's; none for common), and an item's name, in a tile's tooltip and in Recent first catches. A rare find's Feed entry and toast do the same: the item's name, and the faded edge on its picture (none for common). Its compact row in While you were away colours the item name only. They aren't gold, since the item's colour is what makes them read like a game link. Common items' names stay Ash Text. Nothing else on the tab takes a quality colour: section counts, the bar and who caught what stay in the house colours, names in class colour and "You" in Ash Text. Gold stays news (One Ember): the 2px line under a tile first caught in the last 3 days, and the count and bar once every type is caught.

**The Two Rings Rule.** Gold and teal appear together only on brand surfaces, where the two-ring icon is. The addon never uses teal as a UI colour.

## Typography

**Display Font:** Friz Quadrata in the game; Cinzel on the web (with serif)
**Body Font:** Arial Narrow in the game; Archivo Narrow on the web (with Arial Narrow, sans-serif)

**Character:** A chiselled, slightly old-world serif for names of things, over a compact narrow sans that fits a lot of text into a 460px window without feeling cramped.

### Hierarchy
- **Window title** (Friz, 13px, Ember Gold): window and popup titles, and two titles inside tabs in Firelight Cream or gold: the Trophies latest win and What's new's heading.
- **Heading** (Friz, 12px, Ash Text): names of things inside a window: Crew goal names and an empty state's headline ("Quiet by the fire").
- **Story** (Friz, 22px, Firelight Cream) for the featured title in While you were away.
- **Prize** (Friz, 17px, Firelight Cream, gold once won): the week's prize on the Weekly missions tab, and the words under a patch being sewn on.
- **Section** (Friz, 11px, Smoke Muted, capitals) for panel sections and Feed days.
- **Label** (Friz, 10px, Dusk Dim, in capitals): popup labels, column headings (LEVEL, GAINED) and setup labels (DISPLAY NAME, START A CREW). The strings are written in capitals; the game can't add letter spacing, and Friz holds capitals at 10px where Arial Narrow crowds.
- **Body** (Arial Narrow, 15px): Member names, sidebar tabs and primary row text.
- **Text** (Arial Narrow, 14px): default UI text, buttons and inputs.
- **Small** (Arial Narrow, 12px): Character lines, checkbox labels, header-right status, level badges, small buttons, intro and helper lines.
- **Tiny** (Arial Narrow, 11px): badge text (unseen counts), chart captions (heatmap hours) and a medal's date. Nothing smaller ships.
- **Icon count** (Arial Narrow, 12px, outlined): the minimap icon's online count, and nothing else. The outline keeps it readable over the fire.
- **Figure** (Arial Narrow, 18px): the big progress numbers on the Trophies tab's tiles, and nothing else.
- **Camp name** (Tiny5, about 12px, sized to whole screen pixels): the names and levels gained on the Camp's name tags, and nothing else. Arial Narrow on Korean and Chinese clients, which Tiny5 has no glyphs for.
The gallery has its own scale, sized for 1920×1080 images that are also seen as roughly 300px-wide thumbnails on CurseForge:
- **Brand display** (Cinzel 600, 104px, 1.06, solid Ember Gold): the hero's title.
- **Brand title** (Cinzel 600, 96px): every other slide's title, 2–4 words, so it still reads in a thumbnail. Solid Ember Gold with a soft offset shadow for the scenery behind; never a gradient. 84px on the banner.
- **Brand caption** (Archivo Narrow, 34px, 1.38, Smoke Muted, at most 30ch): one sentence under a title. It's for the full-size view; the title alone has to carry the thumbnail. 32px on the banner.
- **Brand step** (Archivo Narrow, 40px) beside a **brand numeral** (Cinzel 600, 80px, Ember Gold): a numbered how-to. Chat commands in a step are Archivo Narrow 600 in Ember Gold, not a monospace.
- **Lockup** (Cinzel 600, 26px, 0.12em): "BFF" beside a 56px icon, on the hero only.
- No label above a title: the title names the feature itself.

### Named Rules
**The Two Faces Rule.** One serif to name things (titles, headings, labels), one narrow sans for everything else. No third family, except inside the Camp: its name tags are pixel art like the figures (the Lit Camp Rule), so their names are in Tiny5 (`Media/Tiny5.ttf`, SIL Open Font License, `Media/Tiny5-OFL.txt`), a pixel font that reads on the day sky where Arial Narrow didn't. Nothing outside the Camp's band uses it.

## Layout

The in-game windows are movable. The panel opens at 770×700, tall enough for all of Weekly missions with a two-row quilt, and resizes from a grip in its bottom right corner, down to 460×460 and up to 900×800, remembered account-wide; it has a 124px sidebar of 30px tabs and the content to its right. Its size never changes between tabs, rows stretch to its width, and long lists scroll inside it. Content is inset 12px (14px in the While you were away popup, which is 482 wide). Rows follow a steady rhythm: 44px Member rows (52px throughout a narrow Roster) with 20px alt rows under them, Feed entries at least 38px tall, 26px day and section headings, the Trophies tab as a gold latest-win plate (at least 60px), medals at least 63px wide on the shelf and 68px in the cabinet (40px icons, rows at least 72px tall), and 78px Working on tiles in two columns (one below 460px of inner width), with icons as tall as the title and value together, split by single-screen-pixel lines with no fill of their own, so the fire's light shows through, Play Times cells fitted to the available space, and 32px Professions rows of 21px tiles (a 2px bar under each), and the Catches tab's 28px tiles, 4px apart across and 7px down (room for a fresh tile's 2px gold line), in sections under a Heading, with 22px Recent first catches rows at the bottom. The Dungeons tab's level line scrolls sideways at 24px a level, with 21px label rows (only as many as are used) above a 20px axis and 23px dungeon lanes (20px bars) below it, between a 36px toolbar on top and a 38px level ruler at the bottom; its type is a step larger than the rest of the panel. In While you were away, the featured illustration fills 480×164. The title and details wrap within 232px. A single card shows its caption beside the 222×104 picture. Paired cards place captions underneath. Compact rows are at least 40px tall, and the footer stays put across pages. In the update section, the change wraps in Text, with any further line (the Crew update ask, then "and N more changes" in Smoke Muted) in Small 4px under it. The buttons sit 18px below the last line. When the update is all the popup has, its primary button is What's new instead of Open Feed, and the small What's new button by the label is hidden, so the window never shows three buttons for one change. With other news, the update comes first, right under the Camp, on a Raised Plate band (12px in at top and bottom, a Hairline under it) that keeps news about BFF apart from news about the Crew. Its label is Smoke Muted there, and the small What's new button closes the band in a 20px row of its own, 8px under the change, at the right with "and N more changes" at the left. Tabs are top-aligned. An empty view is never a lone line in a corner: its content is composed and centred (see Empty state). Toasts are 330×46 and stack 6px apart, up or down from a movable anchor that starts 160px from the top of the screen.

Brand images are 1920×1080, plus a 1600×520 banner and the `listing-*` images in the CurseForge description, which are the panel alone at 1400px wide. Split layouts put a 640px text column on one side, an 80px gap and 110–120px outer margins, and the screenshot column (`minmax(0, 1fr)`, 880px high) on the other side; the side alternates from slide to slide. Frames are measured into their column, so a wide shot can't push the copy, and never enlarged past 1.4x, so game text stays sharp. A second shot (a toast) sits below the first on the side away from the copy, overlapping only its bottom 28px. Only the hero carries the name and icon, small, top left: CurseForge already shows them beside the gallery. The last slide is a numbered how-to for starting a crew.

## Elevation & Depth

**In the game, depth is tonal and lit, never shadowed.** Layers step from the transparent world to Night Window, then Header Plate or Raised Plate, then cream washes (5–9%) for hover and selection. Structure comes from 1px hairlines. The only "lift" is the additive highlight on hover. With the Camp on, the fire's light adds the one gradient of depth: warm under the band, settling into night at the window's foot (the Firelit Window Rule).

**On brand surfaces, depth comes from the world.** The slide's own screenshot sits behind as scenery, only lightly softened (8px blur) so it still reads as a place, with Night Window falling over the text side. Slides without a screenshot (banner, how-to) use the navy-to-black gradient with a faint gold and teal light. A fine grain stops gradients banding. Screenshot frames sit on a soft offset shadow, with no mat, ring or glow.

### Shadow Vocabulary
- **Frame lift** (`0 0 0 1px rgba(255,255,255,.14), 0 4px 12px rgba(0,0,0,.35), 0 28px 64px rgba(0,0,0,.5)`): screenshot frames on brand images.
- **Mark lift** (`0 0 0 1px rgba(255,255,255,.15), 0 16px 48px rgba(0,0,0,.55)`): the icon on the banner (smaller on the hero lockup).
- **Title lift** (`text-shadow: 0 2px 10px rgba(14,13,20,.6)`): brand titles over scenery.

### Named Rules
**The Flat Ledger Rule.** Nothing in the addon casts a shadow. If something needs to stand out, give it a lighter plate or a gold edge. The only gradients are the fire's light (the Firelit Window Rule), news catching it included, and the glow painted into the in-game icon.

**The Lit Camp Rule.** The Camp (`docs/design/camp.md`) is the one place the addon is lit rather than a ledger: a night sky dithered towards the horizon, the fire's glow on the ground, pixel-art figures. The exception is scoped to the Camp's band, the popup's Camp, the New Year greeting's picture, the small figures on Roster rows and toasts, the Camp heads standing in for friends' dots on the Dungeons tab's line (hopping an art pixel now and then while played), and the dithered fills of its dungeon bars (`Media/Dither50.tga` and `Dither25.tga`, tinted cream, at the rows' art unit), and the in-game icon, which is the Camp's fire, the way the Trophy Colours Rule is scoped to the Trophies tab. Everything around it stays flat, but for the fire's light on the panel (the Firelit Window Rule). The other rules still hold inside it: no teal in the Camp (Two Rings), and gold in UI text only for news (One Ember): names are in class colour, and only a max level's gained tag is gold. The spark sprite is the Camp's only lasting gold mark on a person; a Cheer's burst flashes gold over the head for the length of its hop, and goes. Its colours live in the art (`scripts/camp-art.mjs`) and in `RAID_CLASS_COLORS`, never as one-off UI values. Figures' cloth is authored in the four greys of `CLOTH` in `scripts/camp-art.mjs` (listed under Figures in `docs/design/camp.md`), so the class tint multiplies to the prototype's tones. Art pixels are whole screen pixels at about 3 UI units in the band, 2 on rows and 2.5 on toasts, filtered `NEAREST`; names stay in UI units.

**The Firelit Window Rule.** With the Camp on, its fire lights the panel under the band (`UI/Firelight.lua`), so the window feels like a ledger kept by the fire rather than a sterile sheet. It's light, never decoration, and it's the only gradient in the addon's windows:
- **The glow:** the fire's orange (`Media/CampLight.tga`, drawn from the art's own colour), hung from the fire at the band's foot and added to the window under it: 16% strength at most, fading out in a half ellipse about 83% of the window wide and up to 300px down, with a brighter, shallow lip (30%) right where the band's ground meets the window. It breathes with the flames, stepping through a few strengths every 0.3s.
- **Night settles:** a shade rising from the window's foot, `night-settle` at the bottom and clear at the top of its rise (200px, or half the room under the band).
- **Embers:** now and then (every 1.4–3.6s, sometimes two together, at most six at once) an ember comes out from under the fire at the band's foot and drifts down into the window over 4–7s, swaying and cooling gold, orange, then red, on the Camp's own ember sprites at the band's art pixel. They fade out over the last 24px before the window's edges. WoW tells addons nothing of a reduced-motion preference, so turning the Camp off is how to stop them.
- **Warm neutrals:** every wash and hairline is Firelight Cream, and the sidebar is a warm near-black.
- **News catches the light:** your own row's gold wash and the latest-win plate are lit from the left (strong where the news starts, fading to the right), and the plate's top edge is brighter than its others. A Trophy you haven't seen yet catches it once, as the Trophies tab opens: a soft gold band of light sweeps the plate, and an unseen medal's edge flares gold and fades (Medal). That's the only light that moves over a row, and it plays once a visit for about a second, so it needs no off switch of its own. The Feed's timeline fades from the newest entry to the oldest.
- **Section labels** open with a small spark, a cross of ember at 75% with a gold heart, and their rule fades out. It's the fire's, not news: it never grows, moves or marks a row.
All of it is drawn on the panel's own layers, under every row, picture and line of text, so nothing is shaded and text keeps its contrast. It plays no sound and stops whenever the band is hidden: no Camp, no light. Only the panel is lit: the popup and toasts share the warm neutrals, but no glow, shade or embers. Its numbers live in `UI/Firelight.lua` and `Skin.lua`'s constants, never as one-off values.

## Shapes

Square in the game. Textures have no corner radius, so windows, buttons, inputs and pictures are hard-edged rectangles framed by 1px lines. A few places want softness: the selected-tab chip steps its corners in by 2px of single-pixel rows. Circles appear only through the game's portrait mask, for online dots and map pins (a class-coloured dot in a 3px ring, green while online, with a 1px Night Window keyline outside it so it reads on a bright map). Game icons are cropped inside their bevel (7–8% from each side) and given a faded 1px edge in their kind's colour. Feed glyphs have no edge: their own 1px outline in the art's black is their frame.

Brand surfaces soften slightly: screenshot frames have a 10px radius, and the icon a radius of about 22% of its size.

## Components

Quiet and flat. Components are faint fills and hairlines, so the content and the gold moments lead.

### Buttons
- **Shape:** square, 96×24 by default.
- **Primary:** Raised Plate mixed with 5% Ash Text, Firelight Cream text and a 1px Ember Gold edge at 80%. Reserve it for one clear affirmative action. Keep destructive actions and answers to factual questions neutral.
- **Secondary:** a 6% white fill with a 1px 10% white border, Ash Text.
- **Small:** the secondary plate at 20px high with Small text, for buttons inside rows and headings and for pickers that open a menu (Sort, Show, Withdraw). Window actions stay 24px.
- **Disabled:** primary or secondary, the secondary plate with Dusk Dim text and no hover. Never faded gold, which reads as a second primary.
- **Hover:** a 6% additive cream wash. The primary edge brightens to full gold.
- **Pressed:** darken the plate and move the label down 1px.
- **Dialogs:** use the standard window header and close button with a 14px inset. Escape dismisses. Enter accepts only a nonblank text field. In combat, standard window Escape handling applies.
- **Close:** a 22px square with a desaturated grey X and a 5% hover wash.
- **Header button:** the same 22px square holding a small flat glyph drawn from rectangles, Smoke Muted (Ash Text on hover), with a one-line tooltip. Only the panel's header has them: Report a bug and Get in touch, left of the close button.

### Chips
- **Navigation chip:** the selected tab gets a 13% cream chip (`Skin.CHIP`, also the selected chip in Quests and Settings) and the hovered one a 4% chip, inset 6px×2px with 2px stepped corners.
- **Badge:** a 14px-high plate at 8% cream with Small text, for levels. At least as wide as it is tall, and hidden when there's no value (no "-").
- **In-game icon:** the Camp's fire on its logs under a night sky (`Media/BFF.tga`, from `scripts/icon-art.mjs`), on the minimap button and in the game's AddOns list. Still at rest. On hover the fire's light reaches further and a few embers rise (`Media/BFFEmbers.tga`), fading in over 0.25s and out over 0.5s, in place of the game's button highlight. The online count is the Icon count font in Firelight Cream, over the icon's lower right corner with no plate, like the game's stack counts, and hidden at 0. Brand surfaces keep the two rings.
- **News pill:** what's new on a tab in the sidebar (`Skin.newsPill`): a dark, 16px-high, round-ended pill with the Unread dot at its left and a word or a number in Firelight Cream Tiny text. "New" on a new page, the unseen count on Feed and Spares. With no word the dot stands alone, without the pill: Our story has something unread. Hidden while its page is open, so it's never on a selected entry.

### Cards / Containers
- **Window:** Night Window at 97%, 1px Border all round, a 30px Header Plate with a Hairline under it, a gold Friz title 12px in, and close and status on the right (the panel leads with the Forever mark, shortens the title to BFF when space is tight and separates the status from the controls with a short vertical rule). Movable, closes on Escape.
- **Rows:** separated by top Hairlines, no backgrounds; hover gets a 5% wash. Your own Roster and Professions rows have a gold wash lit from the left, 10% fading to 2% (Firelit Window Rule). No coloured side stripes on rows.

### Section label
A Section heading at the left, opened by a 5px spark (an ember cross at 75%, gold heart) on the panel, with a rule running from it to the right edge or to whatever sits at the right (a count, a small button): 16% cream by the label, fading out to its end. Used for every section and for the Feed's day labels; the timeline's line stops short of a day label, so it needs no back and the fire's light shows behind it. The While you were away popup's labels have no spark. No boxed chips for labels.

### Progress bar
Bar Fill on Bar Track, square. 4px on Crew goal tiles. Colour replaces the fill only when it means something: green for levels gained, a Crew goal's track hue (Trophy Colours Rule), Ember Gold for a completed goal.
Quest progress uses four 6×5 segments with 2px gaps aligned at the right. Each step lights one segment in 64% Firelight Cream on a 14% track. All four lit means a friend is ready to turn in. Your own counts are in the tooltip.
Roster XP uses a 120×3px purple bar and a Tiny Dusk Dim percentage. The list width sets one layout for every Member, so changing a status or zone keeps the rows steady. At 480px of list width and above, bars line up beside the zone with 12px of clearance on either side of the XP column and a right-aligned percentage. In narrower lists the bar sits below the zone with its percentage 6px after it. Long zones shorten on the row and appear in full in the tooltip. XP stays hidden at max level (`Roster.xpPercent`).

### Medal
A trophy for a Crew goal rung reached, on the Trophies tab: the track's icon (a profession's own for Every profession in the Crew), 40px on an opaque back, with a 1px edge in its tier's quality colour, then its value (Small; Ember Gold while fresh) and date (Tiny, Dusk Dim) centred under it. Hover names the track, the value and the date. A clear's medal shows a dungeon's or raid's icon (`Skin.CLEAR_ICONS`) and the instance's name without "The "; hover names the instance, the date and the party. In the cabinet's dungeon and raid grids, an instance not cleared yet is a greyed slot: its icon desaturated at 35%, a faint edge, its name in Dusk Dim and its level range for the date. A Rare kill's medal shows a claw (`Skin.RARE_ICON`) and the Rare's name; hover names the Rare, its level and zone, the date and whose kill it was. The cabinet's Rares grid greys a Rare not slain yet the same way, with its level for the date. An unseen medal unveils once a visit: on the shelf, its edge flares Ember Gold and fades (0.45 s, 0.15 s apart, newest first). The latest-win plate's medal stamps in from 1.25× instead, with a soft gold sweep across the plate. The shelf holds one row of up to seven medals. Names can span two lines, with dates and level ranges aligned across the row. The shelf heading has a See all button with the total trophy count. Back to Goals occupies the same side of the cabinet heading.

### Inputs / Fields
- **Edit box:** 24px high, black at 35% with a 1px Border, 8px text inset.
- **Checkbox:** a 14px square at 4% white with a 25% white border, an Ember Gold tick inset 3px, and a Small Smoke Muted label clickable to its right. For choices in a menu (the Dungeons tab's Show).
- **Switch:** every on/off setting on the Settings view (`Skin.switch`). A 28×16 pill (two round ends and a middle, since textures have no radius) with a 14px round knob inset 1px: on, the knob sits right in Header Plate on an Ember Gold Deep track (Firelight Cream was too close to the ember in lightness), an ember rather than news; off, left in Smoke Muted on an Offline Grey track. The knob slides across in 0.12s when clicked. Disabled, the whole switch is at 40% and its label Dusk Dim. It sits at the right of a settings row whose whole width is clickable, with the hover wash.
- **Settings row:** a Body label in Ash Text on the left, wrapping in a narrow window, its control at the right 12px in, at least 34px high, split from the row above by a Hairline. Indent dependent rows within a section by 14px. Other controls include a segmented control (cells of Small text in a 1px Border, the chosen one on a 13% cream chip in Firelight Cream), small buttons, and a flat slider (a 4px Bar Track, Bar Fill up to a 6×14 Ash Text thumb, its percentage in Small Smoke Muted).

### Navigation
- **Version label:** the addon's version under Settings, Tiny Dusk Dim on an 18px row with the same Firelight Cream selection as the tabs. It opens What's new.
- **Sidebar tabs:** 30px rows in a 124px sidebar at 30% warm near-black, shorter in a window too short for them all (the minimum size with the Camp's band), so Settings stays clear. Roster, Feed and Play Times sit together at the top. Thin inset rules mark the start of the gameplay tabs at Trophies and the Settings footer. Body labels use Smoke Muted, changing to Firelight Cream on a 13% cream wash for the selected tab. The Feed, Our story, Weekly missions and Spares tabs show a News pill at their right when another tab is open. Weekly missions is shortened to "Missions" beside its pill.

### Feed picture (signature)
A small pixel glyph in the Camp's art on an opaque Night Window back, one per kind of news (`Media/FeedGlyphs.tga`, `Skin.FEED_GLYPHS`): a green arrow for a ding, a gold star for max level, a gold cup for a goal or a clear, a bone skull for a death, a Camp figure's head and shoulders with a spark for a new Character, two Camp figures (blue and gold) for joining, a grey figure walking off with a pack for leaving, a tied sack for a Spare given or claimed, a sealed letter for one sent, an open book for profession news, whatever the profession (a spark over it once maxed), a patch of cloth for a finished Crew card, and for an epic the glyph of its mission. A glyph is at most 11×11 art pixels outlined in the art's black, drawn at a whole number of screen pixels per art pixel (2 UI units, rounded to whole screen pixels) with square texels, centred in the 26px square, with no edge. It replaced full-colour spell icons, which each brought their own palette and bevel and made the timeline busy. A rare find keeps its item's game icon, with the faded 1px edge in its quality colour (Catch Colours Rule), since the picture is the item. Used on the Feed's timeline, where the line runs through the pictures' centres (16% cream at the newest entry, fading to 3% at the oldest), and on toasts. What's new draws one at 18px per change for its kind: a battle shout on gold for a big change, a gift on green for a new feature, a wrench on grey for a small change or fix.

### Professions
Crew Skills shows how many professions the Crew has. The left column names the active sort, dropping its sort icon when space is tight. Each profession header is clickable across the column width. The selected profession has an Ash Text underline. The tiles and the key below the last Member progress from dark brown to copper through Apprentice (#392725), Journeyman (#55352a), Expert (#77412e) and Artisan (#99512a). Skill 300 uses amber (#ffca68) with dark text.

### Spares
A 30px item picture and Body name use the item’s quality colour for the picture edge and name. The required level follows the name. Claim details wrap below it. Actions align to the right and stack below 420px of list width. The full inset strip under Yours accepts bag items and shows the chat alternative. The mailing reminder appears while you have an open offer.

### Play Times
The heading and Show menu share a row above the heatmap. The grid has a 3px extra gap every six hours and a 5px extra gap before Saturday. Centre each hour label over its cell. A Small local time caption and scale sit below the grid, with room for a note only when present. The scale runs from zero to the number of Members for the Crew, or the number of weeks for one Member.

### Feed layout
The event sits beside its picture in Body, switching to Text below 400px of list width. A right-aligned column of Small timestamps sits beside the Reaction buttons. When someone reacts, their names appear below the event with the Reaction glyph. Events and names wrap, and the timeline grows with the row. Later days have 10px of extra space above the heading.

### Greeting
A note from BFF's maker (`UI/GreetingWindow.lua`), 482 wide like While you were away: a 480×200 picture of the Crew round the fire under fireworks, outside Ironforge or Orgrimmar, then a Story-size title in Firelight Cream, two paragraphs in Text, a link box and one gold button. Figures are drawn at 4 units an art pixel, 3 from seven Members up, and have no name tags.

### Headline
The one new feature of a release worth opening at once (`UI/Headline.lua`): over it "NEW IN BFF 3.2.0" as a Section label in gold, a Story-size title in Firelight Cream, a sentence in Text, and a picture at the right: for Our story the globe, still, with the Crew's fire; for Weekly missions a small quilt (`UI/QuiltPicture.lua`), three sample patches and a calico square. On What's new it's a lit plate, at least 158px tall, with a gold button; in While you were away it takes the place of the fireside picture and the popup's gold button opens the page, beside What's new and without Dismiss. Gold buttons here widen to fit their words. The picture goes when the text would have less than 200px.

### Unread dot
A 6px Ember Gold dot in the 12px margin left of a Feed picture, level with its centre, on each New entry. It's the only mark on the row: the count lives on the sidebar's News pill, and a divider wouldn't work because a Reaction can make an older entry New.

What's new uses the same dot: in the margin left of the sidebar's version label while there are changes you haven't seen (never pulsing, and no NEW tag beside it), and in place of the spark beside each release that's new on this visit. Releases already seen show titles only, in Smoke Muted, with a Firelight Cream "+" on each change a click opens.

### Forever mark
An 18×9 infinity (`Media/Forever.tga`, `Skin.foreverMark`), drawn after the emblem's ribbon: fat around the loops and pinched at the crossing. It marks dungeons and raids new in WoW: Forever on the Dungeons tab's bars, in tooltips and in the Show menu's key, in Ash Text on a bar you fit and Smoke Muted elsewhere. It's never gold there, because a new dungeon isn't news. The one gold mark is in the panel header, before the window title, as part of the title (Ember Gold is the Window title's colour). It's a UI glyph, tinted and drawn at UI size, so it keeps its soft, antialiased alpha: hard alpha (every pixel fully on or off) is for the Camp's pixel art, which this isn't.

### Weekly missions
The Crew card's tab (`UI/CardTab.lua`), top to bottom:
- **Prize box** (`UI/PrizeBox.lua`): 82px high, a Camp scene of 72×40 art pixels at 2 UI units with the week's prize in it, its name in Prize type, and eight steps to fill. Its edge, words and steps turn gold only when it's won.
- **Missions:** three tiles across. Open ones are faded: a grey glyph and Smoke Muted words. A done one is in full colour with cloth at its right, a running stitch of Firelight Cream just inside its edge (`Media/Stitch.tga`, 5 on and 3 off; gold for an epic) and a green pixel tick in its corner, or by its glyph in a narrow window.
- **The quilt:** a red blanket at 2 units per art pixel, as many weeks across as fit and at least two rows, with knotted tassels at both ends (`Media/QuiltCloth.tga`, `Media/Tassel.tga`). Plain cloth runs between the weeks, with no stitches: they compete with the patches. The hem's stitches are red on red. Every square is a little puffy, lit from above-left, and what nobody did is linen. Weeks to come are calico with a stitched diamond, brown and plum in turn. This week's patch has a needle with a gold thread in it, and no outline.
- **Sewing on:** what got done since you last looked is sewn on when you open the tab: the cloth comes in thread by thread, the stitch runs round, the tick lands, and the steps count up. In a new week last week's patch is sewn big in the middle first, then flies to its place (`UI/Sewing.lua`, 3 s; a click skips it). With the Camp off nothing moves, as for the embers.

### Reaction button
A small square (28px in the Feed, 18–20px elsewhere) holding the Reaction's glyph (a party popper throwing confetti for Cheer, a flower for Respects, a hand tilted mid-wave (fingers, thumb and palm all stepping 2 rows per pixel) with motion lines either side for Welcome; up to 15×13 art pixels with the outline, from the Feed glyph sheet, so it may spill past its square), grey at 85% alpha until clicked. Once given it's full colour with no frame, and its tooltip says "You reacted". The click that gives it plays the Reaction's own motion (`UI/ReactionMotion.lua`), in its art pixels: Cheer's popper recoils and fires eight confetti pixels out of its mouth, up and to the right along the cone, that arc and fall (0.68s); Respects' flower bows and two petals drift down (0.88s); Welcome's hand waves twice from the wrist, its motion lines flashing on the side it swings away from (0.76s; `welcomeHand` and `welcomeMarksLeft`/`Right` on the glyph sheet). Only your own click plays it, never a redraw or a reaction someone else gave. The first marks were 9×9, grey at 55% with a 1px frame once given: in game they read as grey blobs, and the frame added a box for no reason. In a Feed entry's reactor list the same glyph leads the names at 1 UI unit per art pixel (rounded to whole screen pixels), and "You" is Ash Text among Smoke Muted names.

### Camp band
Full panel width, under the header and above the sidebar and every tab: about 120px, or about 78px in a window under 460px high, rounded to whole art pixels and bottom-aligned so the short one crops the sky. Each name sits on a pixel name tag above its figure: a solid tag in the art's outline black with cut corners, a lighter lip along its top and a tail down to the head, drawn in art pixels like the sprites. The name is in Camp name type, class-coloured ("You" in its class colour too), and the tag fits the name, cut to the room Core gives it. In While you were away the Camp spans 480px when there is no featured illustration, with levels gained over heads in Online Green, gold for max level. Plays no sound, and stops animating while hidden.

### Toast
330×46, Night Window at 88%, square. A 46px plate at the left, Night Window tinted 14% with the toast's hue and closed by a 1px divider in the hue at 28%, holds the Feed picture without its back, its glyph at 2.5 UI units per art pixel (a game icon 30px) (the Member's Camp figure instead, for an entry about a Member while the Camp is on). To its right, the kind's name in Section type and the hue (LEVEL UP, DIED, SPARE, REACTION), and under it Body text in Ash Text, news included (the gold label, plate and timer already say it), with an optional Reaction button at the right. A 3px timer in the hue at 94% drains over Bar Track from the plate to the right edge. The hue is the kind's: Online Green for a ding, feed-death for a death, feed-spare for Spares, feed-crew for professions, feed-left for leaving, a rare find's quality colour, otherwise Firelight Cream; Ember Gold for a highlighted toast. The "+N more" toast has no label, Body text in Smoke Muted centred on the plate's height, and Dusk Dim as its hue. Text cut short shows in full in a tooltip on hover. Toasts fade over 0.6s.

### Empty state
One component for every empty view (`UI/EmptyState.lua`, chosen in [#239](https://github.com/Shtian/bff-wow/issues/239)), stacked and centred: a small pixel **vignette** in the Camp's art on top, a **Heading** under it, one Small Smoke Muted **line** (at most 300px wide) on what will fill the view, and an **action** only where there's a next step. A view it fills on its own puts the block's middle about 40% of the way down; in a list (Spares, Trophies, Catches) it sits at the top, with the rest of the list below.

The vignettes are 40×22 art pixels each, drawn at the Camp band's art unit (a whole number of screen pixels near 3 UI units), so they read as pieces of the Camp. One rendering rule holds for all of them: the subject fits a box of about 24×14, stands on one ground line, is outlined in a dark tone like the Pocket Camp's tools (only light sources, fire and moon, aren't), lifted to `#2c2836` so it reads on the window, is lit from the left, and sits on a dithered patch of ground, cool with a small warm pool of firelight under the subject, warm all over under a fire. They move on the band's 6 ticks a second, and only while the Camp is on.

| View | When | Vignette | Headline | Line | Action |
|---|---|---|---|---|---|
| Feed | no entries | a fire burned down to embers | Quiet by the fire | Dings, deaths, new Characters and Crew wins land here, and wait for you while you're away. | none |
| Trophies | not settled | a stand with the cup's outline | Counting up the Crew | Goals the Crew has already reached show here once everyone's records are in. | none (Working on below) |
| Trophies | settled, none | a stand with the cup's outline | The shelf is bare | Every goal the Crew reaches, dungeon it clears and Rare it slays puts a medal here. | none (Working on below) |
| Play Times (The Crew) | nothing usual yet | an hourglass under the moon | Too soon to tell | Core's note: After 2 weeks of play, the hours the Crew usually plays show up here. | none |
| Spares | no Crew Spares | the crate, emptied, its lid off | The crate is empty | Got something your Crew could use? Drag it from your bags to the drop area below. | the drop slot already there |
| Professions | nobody in the Crew has one | an anvil on a stump | No trades yet | When anyone learns a profession, it shows up here with their skill. | none |
| Quests (Flagged) | no quest flagged | a notice board, bare pins and one torn scrap, a bird hopping along its roof | The board is bare | Flag a quest on the Yours tab to tell the Crew you'd like company. | none |
| Catches | Core's `empty` | a rod over a pond | Core's words (No catches yet, with the waters for your level) | | none |
| the Roster | alone, you started the Crew | a log by the fire, nobody on it | Your Crew hasn't arrived yet | Share your Crew code. Members join with /bff join, and show up here once one of them is online. | the Crew code in a read-only box that selects on focus, "Ctrl+C to copy" under it |
| the same | alone, you joined with a code | the same | Waiting for the Crew | You're in. The rest of the Crew shows up here once one of them is online. | none |

The alone state shows only on the Roster, while you're the only Member known (`crew().alone`): a card under your own row and its alts, and the footer's "Waiting for your Crew" line goes while it shows. The other tabs keep their own vignette while you're alone, so each still says what will fill it; the same campfire on every tab hid them. Catches and Professions count your own data, so they're only empty while you have none either. Dungeons, Catches' Nothing to show, a single Member's Play Times notes, What's new and Settings keep their own words.

The panel before joining a Crew is a 320px block centred in the window: Display name across, then Start a Crew and Join a Crew in two 150px columns split by a vertical Hairline.

### Tooltips
The game's own GameTooltip, with BFF's colours inside (class colour for the Character, Smoke Muted details, Online Green for online, Ember Gold for "can play"). A Roster row's tooltip opens beside the panel, level with the row, on whichever side has room; small controls (Reactions, heatmap cells, map pins) anchor to their right.

### Brand frame (brand surfaces)
A screenshot, usually cropped to about 1.3–1.5x the panel so scenery surrounds it, in a 10px-radius frame with a 1px hairline edge and a 2px gold-to-teal line along the top. A second, smaller frame may sit below it, overlapping only its bottom edge.

### Braid divider (brand surfaces)
A 2px line fading in from gold, meeting a teal line at a small white spark: the icon's two rings, drawn as a rule between a title and its caption.

## Do's and Don'ts

### Do:
- **Do** build in-game UI from `UI/Skin.lua` helpers (`window`, `button`, `chip`, `edge`, `feedPicture`) and its colour constants. Never add one-off RGB values.
- **Do** keep gold for news and the single primary action (The One Ember Rule).
- **Do** make every bar Bar Fill on Bar Track unless its colour means something.
- **Do** give every empty view the Empty state component: a Camp vignette, a Heading and one line, centred.
- **Do** use the Feed glyphs for kinds of news and Reactions (What's new still uses inline icons), and the game's own icons, cropped and edged, for the game's own things (items, professions, trophies). Class colours come from `RAID_CLASS_COLORS`.
- **Do** keep windows fixed in size across tabs, and scroll inside them.
- **Do** render brand images from `docs/gallery/` so every image shares one template.

### Don't:
- **Don't** use Blizzard parchment, stone frames, ornate gilded borders or Blizzard frame templates for BFF's look.
- **Don't** use teal in the addon (The Two Rings Rule).
- **Don't** add shadows, gradients or glows to in-game frames (The Flat Ledger Rule), outside the Camp, its fire's light on the panel (The Lit Camp Rule, the Firelit Window Rule) and the in-game icon.
- **Don't** introduce a third typeface.
- **Don't** fade a gold button to show it's disabled, or mark a row with a coloured side stripe.
- **Don't** put icons in the sidebar or box a label in a chip.
- **Don't** set text smaller than 11px.
