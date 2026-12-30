# BFF – Best Friends in Forever

![BFF – Best Friends in Forever](docs/gallery/out/00-banner.png)

A World of Warcraft: Forever addon for friends who don't always play at the same time. It shows everyone's characters, levels and whereabouts, and tells you what your friends did while you were away. No server, no account, and no shared guild needed.

## What it does

<table>
<tr>
<td colspan="2"><picture><source srcset="docs/gallery/out/pocket-camp.webp" type="image/webp"><img src="docs/gallery/out/pocket-camp.gif" alt="A campfire on screen"></picture><br><b>A campfire on screen.</b> The Pocket Camp keeps your online friends with you while you play: each one shown fighting, fishing, crafting or resting, with a gold star for every ding. On by default; turn it off in Settings.</td>
</tr>
<tr>
<td width="50%"><img src="docs/gallery/out/01-hero.png" alt="While you were away"><br><b>While you were away.</b> On login, every ding, death and new character your friends had since you last played.</td>
<td width="50%"><img src="docs/gallery/out/03-camp.png" alt="Gather round the fire"><br><b>Gather round the fire.</b> Your friends around one campfire at the top of the panel: awake while they play, asleep while they don't, with a grave for each recent death and a flower once someone pays respects.</td>
</tr>
<tr>
<td><img src="docs/gallery/out/04-roster.png" alt="Your whole crew"><br><b>Your whole crew.</b> Every friend's characters, levels and whereabouts, and when each was last seen.</td>
<td><img src="docs/gallery/out/05-feed.png" alt="Cheer every ding"><br><b>Cheer every ding.</b> One click sends a cheer for a ding, respects for a death, or a welcome for someone new.</td>
</tr>
<tr>
<td><img src="docs/gallery/out/06-goals.png" alt="Level up together"><br><b>Level up together.</b> Goals the whole crew works towards, and trophies for what you do together, like clearing a dungeon. Nobody is ranked.</td>
<td><img src="docs/gallery/out/07-spares.png" alt="Pass on spare gear"><br><b>Pass on spare gear.</b> Offer an item to your friends. Whoever claims it first gets it by in-game mail.</td>
</tr>
<tr>
<td><img src="docs/gallery/out/08-when.png" alt="When everyone plays"><br><b>When everyone plays.</b> A heatmap of the hours each friend usually plays, in your own time zone.</td>
<td><img src="docs/gallery/out/09-professions.png" alt="Who crafts what"><br><b>Who crafts what.</b> Every friend's professions and skill in one grid, so you know who to ask for a craft.</td>
</tr>
<tr>
<td><img src="docs/gallery/out/10-together.png" alt="Dungeons together"><br><b>Dungeons together.</b> See which friends are close to your level, and the dungeons you can run together.</td>
<td><b>Quest together.</b> Browse each friend's quest log to see what you share and what they can share with you. Flag a quest to tell the Crew you'd like company on it.</td>
</tr>
</table>

**Our story.** BFF keeps a diary of where your crew went and what you did. Copy the link from **Our story** and watch it on a map, day by day, at [bffcamp.com](https://bffcamp.com).

## Start a crew

1. Everyone in the group installs BFF.
2. One friend types `/bff start` and shares the crew code.
3. The others type `/bff join <code>`.

## Commands

| Command | What it does |
|---|---|
| `/bff` | Open or close the panel (also a key binding and the minimap button) |
| `/bff roster`, `/bff feed`, `/bff trophies`, `/bff playtimes`, `/bff story`, `/bff spares`, `/bff professions`, `/bff dungeons`, `/bff quests`, `/bff catches`, `/bff whatsnew` | Open the panel on that tab |
| `/bff spares add <item>` | Offer an item from your bags: shift-click it in after `add` |
| `/bff start`, `/bff join <code>`, `/bff leave` | Start, join or leave a crew |
| `/bff code` | Show your crew code |
| `/bff name <name>` | Set the name your friends see |
| `/bff settings` | Open Settings |
| `/bff minimap` | Bring back a hidden minimap button |
| `/bff report` | Open a diagnostics report (versions, link state and the recent sync log) to copy into a bug report |
| `/bff debug sync` | Print the sync trace in chat as well: a line for each message sent and received, and for the link going up or down. Off again after a reload. The trace is always kept for `/bff report` |
| `/bff debug traffic` | Toggle a live graph of outgoing sync bytes and whisper counts. Close it to stop measuring. |
| `/bff help`, `/bff help <command>` | List the commands, or say more about one |

### Check compact whispers in game

With another BFF 3 Crew member online, open `/bff debug traffic`. Let the initial sync finish, click **Reset**, then move around outside combat and instances. Watch **Last compact** for an update type, recipient and both sizes. BFF 2 friends and updates that need the full format still count toward the totals. Those sends can bring the ratio close to 1x.

Gold estimates the same updates encoded in the full v2 format. Teal counts bytes that ChatThrottleLib reports as sent. Both include BFF chunk headers and exclude game and network overhead. The estimate keeps the current message contents, including capability announcements, and doesn't simulate an older client's scheduling. BFF only does the extra encoding while the graph is open and sends no test whispers.

Each pair of bars covers four seconds. The graph shows the last two minutes, while the totals cover sends queued and confirmed since opening or resetting the window.

## Install

- **CurseForge:** [BFF – Best Friends in Forever](https://www.curseforge.com/wow/addons/bff-best-friends-in-forever), or search for it in the CurseForge app.
- **WowUp:** Get Addons → Install from URL, and paste `https://github.com/Shtian/bff-wow`. WowUp picks up new releases from there.
- **By hand:** download `BFF-vX.Y.Z.zip` from the [latest release](https://github.com/Shtian/bff-wow/releases/latest) and unzip it into the game's `Interface\AddOns` folder, so you get `AddOns\BFF\BFF.toc`.

## Development

Libraries aren't committed. Fetch the ones `.pkgmeta` declares into `Libs/` once, and again after a library bump:

```sh
scripts/fetch-libs.sh
```

Tests run under LuaJIT, like WoW's Lua 5.1:

```sh
brew install luajit luarocks
luarocks --lua-version 5.1 --lua-dir "$(brew --prefix luajit)" --local install busted
luarocks --lua-version 5.1 --lua-dir "$(brew --prefix luajit)" --local install luacheck

scripts/check.sh    # luacheck, then busted; CI runs the same
```

Design notes: [`docs/design/code-structure.md`](docs/design/code-structure.md) and the rest of `docs/design/`. [`docs/design/architecture.html`](docs/design/architecture.html) is the original draft, kept for history.

### Testing in game

In a development checkout on Retail or Forever, open `/bffdev` and choose **Start sim (4)** or **Start crowd (12)**. The UI reloads into a temporary local Crew. You can also start directly with `/bff sim` or `/bff sim crowd`. You can stay in your usual Crew. Its saved records and channels are separate from the simulator.

Use **BFF panel** to see the feature you're testing, select a Member to trigger actions, or open **Event log** to inspect messages. Each `/reload` starts a fresh test Crew with the same group size and selection. Closing the console leaves the simulator running. **Exit sim** or `/bff sim stop` reloads back into normal play. A fresh login also ends the simulation.

After entering the simulator, use `/bff debug traffic` and look for **Simulation** in the window. Let the first sync settle, reset the graph and move around outdoors. The graph counts your character's outgoing updates to online simulated friends, including the actual compact or full chunks chosen for each one. The simulator skips WoW's network and ChatThrottleLib. Release builds leave out the simulator.

### Gallery images

The CurseForge gallery and the banner above are rendered from in-game screenshots with `npm run gallery`. See [`docs/gallery/README.md`](docs/gallery/README.md).

## Releasing

Releases are cut with [bumpy](https://github.com/dmno-dev/bumpy) (see `docs/design/settings-and-release.md`). A PR that changes shipped files (`changedFilePatterns` in `.bumpy/_config.json`) needs a bump file:

```sh
npm install
npx bumpy add --packages "bff:patch" --message "What changed, for the changelog."
```

Merging to `main` opens or updates the "Versioned release" PR. Merging that publishes the GitHub release `bff@X.Y.Z` with the zip and `release.json`, and uploads the zip to CurseForge once the `CF_API_KEY` secret and `CURSEFORGE_PROJECT_ID` variable are set.

## Community

Join the [BFF Discord](https://discord.gg/UUgabv2DHQ) to chat, share an idea, or follow new releases. Bugs and ideas are just as welcome in [GitHub issues](https://github.com/Shtian/bff-wow/issues) or in the comments on [CurseForge](https://www.curseforge.com/wow/addons/bff-best-friends-in-forever).

## Support

If BFF brings your crew together and you'd like to say thanks, you can [buy me a coffee](https://buymeacoffee.com/mltdwymkxn). It's never expected.

## Thanks

Some of BFF came from ideas players left in the comments on CurseForge:

- **kayloohoo** wanted a little campfire to keep on screen, with friends animated by what they're up to. Love it! That's the Pocket Camp.
- **absolutezabba12** wanted to hide friends' pins on the map, see sharper positions, and swap the dots for the Camp's characters. Done, done and done! Friends now show up live on the map as their Camp figures, and you can turn it off.
- **TheDolmenDuke** wanted to see friends shopping, at the auction house, fighting and handing in quests, plus a dungeon icon of its own. So good! Now the Pocket Camp shows what each friend is doing right now.
- **Moonghost** wanted to see friends in their shapeshift forms. Yes please! Bears, cats, travel, aquatic and moonkin forms and Ghost Wolf now hang out by the fire.
- **sad_feynman94** wanted everyone at the Camp to look like their race. Great idea! Now your Dwarf looks like a Dwarf, by the fire and on the map.
- **tottemms** wanted to see each friend's Legacy Points. Nice one! Hover a friend on the Roster or in the Pocket Camp to see their total.

## License

MIT, see [`LICENSE`](LICENSE). The libraries in `Libs/` keep their own licenses.
