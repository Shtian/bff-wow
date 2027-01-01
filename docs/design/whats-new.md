# What's new

What changed in BFF itself, shown in the game: a view in the panel, opened from the version under the sidebar, and a line in While you were away after an update. Settled with an HTML prototype and a design critique (the prototype is on the `prototype/whats-new` branch).

## The idea in one line

The version label carries the Unread dot while there are changes you haven't seen; clicking it opens a page of the newest releases, each change a short title with its detail under it.

## Where the text comes from

- **Bump files** are written for players: a short title (one sentence, at most about 70 characters), a blank line, then a paragraph of detail (`docs/design/settings-and-release.md`). Bumpy keeps the paragraphs in `CHANGELOG.md`, its first line indented under `- *(kind)*` and the rest with it.
- **The release build** writes the newest 8 releases of `CHANGELOG.md` into `ChangelogText.lua` as a Lua string (`scripts/changelog-text.sh`, run by `scripts/package.sh` before the packager copies the working tree). The checkout's copy is empty and is put back after the build, so it's never committed with text. A checkout has no What's new: its version is only a label. Nor has a beta (`2.17.0-beta-a1b2c3d`, see `settings-and-release.md`, "Betas"): `Changelog.version` only takes `X.Y.Z`, so a beta neither shows What's new nor tells friends its version.
- **Changelog** (`Core/Changelog.lua`) parses it: a release per `## X.Y.Z` heading with its `<sub>` date ("13 Nov"), an entry per bullet with its kind (major, minor, patch). The first paragraph is the title and the rest the detail. An older entry written as one paragraph splits after its first sentence. Code spans and bold lose their marks. An entry starting "Internal:" is marked internal, without the word in its title.

## Internal changes

What's new shows only what players notice. It leaves out internal entries, and a release with nothing else, as if it weren't there: it isn't new, isn't counted and has no section. A big change always shows, internal or not, since the whole Crew has to update for it. The version you're on still dates "You're on …", and saved data from before What's new still starts with the release before the one installed seen. `CHANGELOG.md`, the GitHub release and Discord keep internal entries.

## What's seen

- `db.changesSeen` is the version last seen, account-wide. A change is new while its release is newer than it and no newer than the version running.
- **A fresh install** (empty saved data) starts with the version installed seen: there's nothing to catch up on.
- **Saved data from before What's new** starts with the release before the one installed seen, so only that release is new.
- **A visit:** opening What's new marks every change seen at once. The releases that were new stay marked until the view is left, as the Feed's New entries do, so you can read them.
- **While you were away** says it once per update (`db.changesTold`), after a login once sync has settled. An update with no other news still opens the popup, with only that section. With Camp on, your Character sits by the fire in the seasonal illustration. Short notes appear beside the fire with the remaining change count in the footer. Longer notes sit below the picture at full width. With the popup turned off, only the dot says it, and the update counts as told: turning the popup back on doesn't bring up an old one. When the update is the popup's only section, its primary button is What's new rather than Open Feed, and the small What's new button by the section label is hidden. An update with a headline says that first ([below](#the-headline)). `/bffdev update [more/long/story/missions/major]` (dev checkout only) opens that popup with sample update text, since a dev checkout has no changelog text. `/bffdev update news [more/long/story/missions/major]` instead does what the console's **Away** button does and puts the sample update in that popup, under the news.

## The headline

A release can have one feature worth opening at once. `WhatsNew.HEADLINES` has its title, sentence, button and page, the picture beside it (`picture`: `globe` for Our story, `quilt` for Weekly missions), and the start of the change's title that it belongs to ("Our story:"). The title in the bump file stays an ordinary sentence, so nothing odd shows in `CHANGELOG.md` or on Discord. If several new releases have one, only the newest is used.

- **What's new** shows it on a lit plate above everything else, while its release is new on that visit.
- **While you were away** says it once (`db.headlineTold`, apart from `changesTold`, so the next small update has its own line). Alone, it takes the picture's place and the gold button opens its page, with What's new beside it and no Dismiss (the window's close button does that). With other news it is the first line of the update's band, with a small button to the page. With the popup turned off it counts as said.

## The New Year greeting

A note to the players, not about a change: their own Crew round a fire under fireworks, a thank you for feedback and bug reports, and the link to **All of us** (`https://bffcamp.com/together`) in a box to copy. `Core/Greeting.lua` has the words and when it's said, and `UI/GreetingWindow.lua` the window. `UI/GatheringScene.lua` draws the picture: the backdrop (`Media/NewYear.tga`, two of 240×100 art pixels under each other in a 256×256 sheet, drawn at 2 units each), the Camp's fire and a figure per Member, who wave and hop now and then.

- **Where:** outside Ironforge for the Alliance and Orgrimmar for the Horde, by the Character you're playing (`Greeting.place`).
- **Who is there:** everyone the Roster shows, awake even when offline, you first, then online Members, then the most recently seen, 15 at most. With the Camp turned off there is only the fire.
- **Seats** (`Greeting.seats`): up to 4 sit in one row with their pets; 5 and 6 in two rows; from 7 the figures are a size smaller. Nobody has a pet from 5, since there's no room.

- **Only in a Crew:** sync settles only there. Someone without a Crew isn't told, and it isn't counted as said.
- **Said once** per account (`db.greetingSaid`, the greeting's key), in January 2027 only, after a login once sync has settled. It counts as said once its window is open (`greetingShown()`), so a game closed in combat before that says it at the next login.
- **Not on a fresh install:** they haven't sent any feedback yet.
- **With the popup turned off** it isn't shown, and counts as said.
- **Before the news:** Core makes While you were away's summary only when the greeting closes (`greetingClosed()`), so closing the game while reading it loses no news. That comes a frame after the window closes, so the Escape that closed it can't close both. In combat both wait until it ends, and `greetingClosed()` waits too.
- `/bffdev greeting [alliance/horde]` opens it (dev checkout only), without counting it as said.

## The view

From top to bottom, in the panel's content area (no window of its own, so the panel keeps its size):

1. **A Title in Firelight Cream and a Small line**, the line right-aligned on the title's row when it fits and below it when it doesn't. With changes new: "Updated to 2.3.0" and "5 changes since 2.1.0". When the newest 5 releases don't hold all of them: "… · the last 5 updates are below". With nothing new: "What's new in BFF" and "You're on 2.3.0, from 15 Nov".
2. **Make sure the whole Crew updates too**, when a major release requires the Crew to update together (3.0.0 keeps 2.x compatibility and skips this warning). The notice uses a lit plate like the Trophies' latest win: a faint gold wash with a gold edge, brighter along the top (the Flat Ledger Rule's way to stand out) saying Members on an older BFF see the out-of-date notice and stop seeing you. It names the Members known to run a version older than that release, in their class colour with their version ("Still on an older BFF: Mirelle (1.6.2)"), or says everyone is on it or later when there are other Members and every one's version is known. A Member whose version isn't known (from before BFF told it) is neither named nor vouched for.
3. **The newest 5 releases**, each under a section label with its version on the left, in Firelight Cream while it's new on this visit, and its date ("15 Nov") in Small Smoke Muted at the end of the rule, with 10px of room above it, a row per change: an 18px Feed picture for its kind, its title in Text and its detail in Small Smoke Muted, cut to two lines. Wrapped lines have 2px of extra spacing. A click shows the detail whole, until the view is left. A new release has one Unread dot in place of its section spark. A release already seen shows titles only, in Smoke Muted, and a click shows its detail. A change a click would open has a Firelight Cream "+" at the right of its row (a "-" while open) and the hover wash; a change with nothing more to show has neither, so a click never seems to do nothing. Rows have no Hairlines: they read like the releases' rules, so releases and changes looked alike; the pictures mark where each change starts.
4. **A Small Dusk Dim line about older updates**, when the changelog holds more than 5: how many you missed aren't shown here, and that older ones are on BFF's CurseForge page.

**Kinds** show as the picture, not as tags (bumpy's major, minor and patch are the release tool's words): a big change is a battle shout on a gold edge, since it asks something of you; a new feature a gift on green, something gained; a small change or fix a wrench on grey (`Skin.CHANGE_PICTURES`, `Skin.CHANGE_EDGES`). Hovering a change shows its kind to the left of the picture ("Big change", "New feature", "Small change or fix", from Core). Otherwise gold appears only as the Unread dots and the plate's edge (the One Ember Rule).

## Friends' versions

Each Member's record carries `bff`, the BFF version they run (a release version; a checkout sends none). It's written whenever the own record is, so a friend's update reaches the Crew on their next login. Older BFFs ignore the field, so it needs no protocol bump.

When another Member of the Crew runs a newer release than yours, BFF says so in one chat line, naming the highest version, a Member who has it (with how many others do) and CurseForge: "BFF 2.14.0 is out: Mirelle has it. Update on CurseForge to get what's new." It checks when another Member's record is applied and once sync has settled after a login, so versions saved from earlier sessions count too. It's said once per version, account-wide (`db.newerBffTold`, the highest version told), and again only for a version newer than that. Only release versions count on both sides: a checkout never says it, and a Member on a checkout never sets it off. Members who left or were removed don't count. A major release isn't covered: it bumps the protocol, so an older client can't read the newer record and gets the "out of date" notice instead.

## Not decided here

- Showing the out-of-date friends anywhere else (the Roster), or before a major release is seen.
- A slash command to open the view.
