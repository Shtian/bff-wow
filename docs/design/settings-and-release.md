# Settings and releases

Answers [What's in the settings panel, and how are releases cut?](https://github.com/Shtian/bff-wow/issues/16). Builds on the panel in #7, sync in #8, code structure in #9 (`docs/design/code-structure.md`), joining a Crew in #10 (`docs/design/joining-a-crew.md`) and the Feed in #14 (`docs/design/feed.md`). The `.toc` and packager facts come from #3 and #5. Domain vocabulary from `CONTEXT.md`.

## Settings

### Where they live

A **Settings** view inside the BFF panel, drawn by `UI/SettingsTab.lua` in the panel's own flat look (no AceConfig, per #9, and no longer a page in the game's Settings panel). It scrolls inside the panel like the other tabs. It opens from:

- Settings at the foot of the panel's sidebar, which marks it with the selected chip,
- **Settings** in the minimap button's right-click menu (#7),
- `/bff settings`.

### What's on it

| Section | Setting | Default | From |
|---|---|---|---|
| **You** | Display name (2–16 characters) | Character name at setup | #10 |
| | Look shows a large preview beside the Head and Pet grids. Both grids include None. Hovering tries a choice on your figure. Clicking saves it and moves the outline to that choice. | none | #241, #242 |
| | Crew code, read-only, text selected for copying | | #10 |
| **Sharing** | Appear offline (Pause sharing) | off | #8 |
| | Leave Crew button (asks to confirm) | | #10 |
| | Keep a Diary | on | #497, `docs/design/diary.md` |
| | Delete Diary button, for every Crew (asks to confirm) | | #497, `docs/design/diary.md` |
| **Notifications and display** | Chat message for live events | on | #14 |
| | Show While you were away on login | on | #14 |
| | Show minimap button | on | #7 |
| | Show the Camp | on | #127, `docs/design/camp.md` |
| | Seasonal decorations (greyed out while the Camp is off) | on | #243, `docs/design/camp.md` (Seasons) |
| | Day and night (greyed out while the Camp is off) | on | `docs/design/camp.md` (Day and night) |
| | Race-specific heads (off: the hood for everyone; greyed out while the Camp is off) | on | #399, `docs/design/camp.md` (Race heads) |
| | Show your Crew on the world map | on | `docs/design/code-structure.md` (`mapPins()`, Where) |
| | Map pin size: Small, Medium or Large (greyed out while the map pins are off) | Medium | `docs/design/code-structure.md` (`mapPins()`) |
| | BFF window size and position, with a Reset button | | #109 |
| **Toasts** | Show toasts for live events | on | `docs/design/toasts.md` |
| | Sound, with a Play button | Friend online | `docs/design/toasts.md` |
| | Where toasts appear, with a Move button | | `docs/design/toasts.md` |
| **Pocket Camp** | Show the Pocket Camp | on | #161, `docs/design/pocket-camp.md` |
| | Backdrop opacity, a slider from 0% to 100% | 60% | `docs/design/pocket-camp.md` |
| | Lock its position and size | off | `docs/design/pocket-camp.md` |
| | In combat: Stay, Fade or Hide | Stay | #211, `docs/design/pocket-camp.md` |
| | Fade to, a slider from 0% to 100%, shown only while In combat is Fade | 25% | #211, `docs/design/pocket-camp.md` |
| **Troubleshooting** | "Friends online but not showing?" with a Find them button: searches the next channel generations and messages the missing Members (hidden without a Crew, while appearing offline or leaving). Its (?) tooltip says why it happens, that BFF also does this by itself, that a friend you can't see has to be online, and what to do when they're on another Character | | #445, ADR 0008 |
| | "Something else wrong?" with a Bug report button: opens `/bff report`, with a (?) tooltip | | #445 |

Not in a Crew: the Crew code and Leave Crew are hidden, Appear offline is greyed out, and the panel's setup view handles joining. The panel has no sidebar there, so Settings (from the minimap menu or `/bff settings`) takes the window's full width with a **Back** button on top to the setup view, and the panel comes back to setup next time it opens.

The **key binding** to open the panel goes in the game's own Key Bindings screen under a "BFF" header (`Bindings.xml`), not on this page.

### Fixed in v1

No other options: the "can play with you" range (±3), the 30-day hide and a chat line when a Member comes online all stay fixed or out. Feed sounds came in with toasts (`docs/design/toasts.md`), as the toast's sound only. Revisit after playtesting; "Member came online" would be a new notification, so v2.

### Storage

Everything is **account-wide** in `BFF_DB`, including the minimap button position (LibDBIcon's table lives inside it), except Appear offline (`paused`), which is saved in the Crew's slot (ADR 0009). Its entry in the list is marked `inSlot`. Core owns the layout and defaults (#9); UI reads and writes settings only through Core.

### One list in Core

Every local setting is an entry in one ordered list in `Core/Core.lua` (#85): its key, kind (`toggle` for on/off, `sound`, `choice` (one of its `choices`), `position`, `panelPlace`, `percent` or `columns` (a Pocket Camp width)), default, how it's saved, and the Settings page's section and label as finished text. The list drives:

- **Storage**, in the shape earlier versions saved, so nothing is migrated:

  | Key | Saved as |
  |---|---|
  | `paused` | `paused = true`, or nil |
  | `diary` | `diaryOff = true`, or nil while on |
  | `chatLines` | `chatLinesOff = true`, or nil while on |
  | `awayPopup` | `awayPopupOff = true`, or nil while on |
  | `minimap` | `hide = true` inside the minimap table LibDBIcon reads, or nil while on |
  | `camp` | `campOff = true`, or nil while on |
  | `seasons` | `seasonsOff = true`, or nil while on |
  | `dayNight` | `dayNightOff = true`, or nil while on |
  | `raceHeads` | `raceHeadsOff = true`, or nil while on |
  | `mapPins` | `mapPinsOff = true`, or nil while on |
  | `mapPinSize` | `"small"` or `"large"`, or nil for medium (anything else reads as medium) |
  | `pocketCamp` | `pocketCampOff = true`, or nil while on (a `pocketCamp = true` from when it was opt-in is ignored) |
  | `pocketCampOpacity` | `pocketCampOpacity`, a whole percentage from 0 to 100; nil for the default 60 |
  | `pocketCampLocked` | `pocketCampLocked = true`, or nil while off |
  | `pocketCampCombat` | Hide: `pocketCampCombatHide = true`, as Hide in combat was saved, so a save from before reads as Hide; Fade: `pocketCampCombatFades = true`; nil for both while Stay |
  | `pocketCampCombatFade` | `pocketCampCombatFadeTo`, a whole percentage from 0 to 100; nil for the default 25 |
  | `pocketCampAlts` | `pocketCampAltsOff = true`, or nil while on |
  | `pocketCampSpares` | `pocketCampSparesOff = true`, or nil while on |
  | `pocketCampPosition` | `{ x, y }` from the screen's bottom left: the bottom left corner the Pocket Camp would have at its usual width, so it's anchored on the fire whatever width it grows to; nil where it starts |
  | `pocketCampScale` | a whole percent, 50 to 300, how big the Pocket Camp is; nil at 100 |
  | `pocketCampColumns` | how wide the Pocket Camp can grow, in art pixels: one of its widths, 144 to 304 in steps of 32 (others snap to the nearest); nil at 112, its usual width |
  | `toasts` | `toastsOff = true`, or nil while on |
  | `toastSound` | the sound's name, or nil for the default |
  | `toastPosition` | `{ x, y }`, or nil for the default |
  | `panelPlace` | `{ width, height, left, top }` in whole UI units (top left corner from the screen's bottom left), size within 460×460 to 900×800; nil for the default 770×700, centred |
  | `dungeonsOffline` | `offlineOff = true` inside `together`, or nil while on |
  | `dungeonsAlts` | `alts = true` inside `together`, or nil while off |
  | `dungeonsNear` | `near = true` inside `together`, or nil while off |
  | `dungeonsAttunements` | `attunementsOff = true` inside `together`, or nil while on |
  | `dungeonsRaids` | `raids = true` inside `together`, or nil while off |
  | `catchesNames` | `names = true` inside `catches`, or nil while off |

  The Dungeons tab's choices keep the `together` table, the tab's old name, so an install from before the rename keeps them; renaming it would drop them.

- **Core's interface:** `setting(key)`, `setSetting(key, value)` and `settings()` (the page's sections). A setting set by a button (`panelPlace`, `toastPosition`) also carries `button`, the button's text (Reset, Move), beside its label. The named methods (`isPaused()`, `setToasts(on)` and the rest) stay as hand-written one-line wrappers, so they're greppable.
- **Events:** a real change fires `settingChanged(key, value)`, not `changed`; setting a value it already has fires nothing. Core's own reactions run first (Pause sharing pauses Gossip and fires `crewChanged`, so the link leaves or rejoins the Crew channel).
- **The page:** the panel's Settings view, in a scroll view of the panel's. A section label per section (You first, drawn by hand, then one per section of `settings()`), and under it a row per setting split by Hairlines: the label on the left, wrapping in a narrow window, and the control at the right. Every on/off setting is a **switch** (DESIGN.md, Inputs), and its whole row is clickable; the rows are built in a loop from `settings()`, so a new on/off setting needs only a list entry. Settings with no section, the Dungeons tab's Show menu choices (`docs/design/dungeons.md`) and the Catches tab's names checkbox (`docs/design/catches.md`), aren't on the page; those menus show them; nor are `pocketCampPosition`, `pocketCampScale` and `pocketCampColumns`, which dragging the Pocket Camp and its corner grip set. Map pin size is a segmented control (the chosen one on a chip), the sound a picker opening a menu with Play beside it, Move toasts and Reset BFF window small buttons, and the backdrop opacity a flat slider with its value; all read and write through `setting()` and `setSetting()`. A control greys out while what it needs is off. Leave Crew sits under Appear offline, and Delete Diary under Keep a Diary. Any `settingChanged` redraws the view while it's open.

Display name and Look aren't in the list: they're part of your Member record and spread to the Crew.

The panel's size and position (`panelPlace`, #109) is saved through Core, not the game's window-layout cache, which is applied before the panel is created. `setPanelPlace(width, height, left, top)` saves where a move or resize left it, `resetPanelPlace()` goes back to the default, and `panelPlace(screenWidth, screenHeight)` says where it opens on this screen: shrunk to fit and moved onto it, with nil `left` and `top` for centred. The grip in the panel's bottom right corner resizes it (double-click resets), and the Settings page has its Reset under Notifications and display, greyed out while the panel is at its default.

Core also decides where each Live event goes: `feedEntry`, `reaction`, `spare` and `missionDone` carry `outlets = { chat, toast }` from the chat-line and toast settings, and App shows them as told. With both off nothing is announced or marked seen, so they wait for While you were away, except `missionDone`, which isn't kept.

## Releases

### Versioning and changelog: bumpy

Releases and the changelog are managed by [`@varlock/bumpy`](https://github.com/dmno-dev/bumpy/).

- **Bump files:** a PR that changes shipped files carries `.bumpy/<name>.md`, naming `bff` with `patch`, `minor` or `major` and its changelog entry. Agents create them with `bumpy add` (non-interactive); the repo gets bumpy's `add-change` agent skill.
- **Writing the entry:** players read it in game, in What's new (`docs/design/whats-new.md`). Its first line is a short title in the player's words, one sentence of at most about 70 characters ("Members you removed stay removed."); then a blank line and a paragraph of detail. A fix needing no detail can be the title alone. A change players won't notice starts "Internal:", spelled exactly so, and What's new leaves it out (a `major` one still shows). A bump file holds one entry, so a change with both an internal part and one players notice gets two bump files. Bumpy keeps the paragraphs in `CHANGELOG.md`, and What's new shows the title, with the detail under it cut to two lines.
- **Bump level.** Use `major` for a protocol bump (`Codec.PROTOCOL`), `minor` for a new feature and `patch` for other changes. Protocol 3 negotiates compact whispers per peer and retains protocol 2 for older friends (ADR 0013). A change to optional fields alone can keep the current protocol number.
- **Which PRs need one:** `changedFilePatterns` covers only shipped files (`*.toc`, `*.lua`, `*.xml`), excluding `tests/`, `Dev/` and `scripts/`, plus `.pkgmeta`, since it pins the libraries that ship. Docs, tests and tooling PRs need none. The patterns can't use `!` exclusions (any one matching pattern counts), so the folders are left out with an extglob.
- **Repo files:** a minimal root `package.json` (`"name": "bff"`, `"version": "0.0.0"`, `"private": true`, bumpy pinned as a dev dependency) and `.bumpy/_config.json` with the package's `managed`, `publishCommand`, `skipNpmPublish` and `changedFilePatterns`. `"private": true` keeps npm out of it; bumpy skips private packages unless they're marked `managed`, and then runs their custom `publishCommand`.
- **Versions:** semver, staying `0.x` until v1 is complete. No prerelease versions in git or on GitHub: a beta is a bumpy snapshot that only goes to CurseForge (see Betas). `package.json` starts at `0.0.0`, which bumpy treats as never released, and the first bump file is a `minor`, so the first Versioned release PR makes it `0.1.0`.
- **Changelog:** bumpy writes `CHANGELOG.md` from the bump files. The release build writes its newest 8 releases into `ChangelogText.lua` for What's new (`scripts/changelog-text.sh`, run by `scripts/package.sh`); the checkout's copy stays empty. It also ships in the zip (`.pkgmeta`: `manual-changelog` with `filename: CHANGELOG.md`, `markup-type: markdown`); the packager's generated changelog isn't used.

### Flow

```text
PR with a bump file        -> test.yml (luacheck, comment check, busted) + bumpy-check.yml (comments the release plan)
merge to main              -> bumpy ci release opens/updates the "Versioned release" PR
                              (bumps package.json, writes CHANGELOG.md)
merge the Versioned release PR
  -> release.yml: test.yml (luacheck, comment check, busted), then bumpy ci release publishes:
       draft GitHub release for tag bff@X.Y.Z (notes from the bump files)
       publishCommand: scripts/package.sh X.Y.Z (zip to CurseForge and the draft release)
       tag pushed, release finalised
```

Bumpy's tags are always `<name>@<version>` (`bff@0.1.0`); that isn't configurable.

`release.yml` follows bumpy's split-job layout: a `plan` job decides between `version-pr` and `publish`, and only the publish path runs the tests and the packager. The tests run in their own job because bumpy won't publish from a working tree with untracked files, and the Lua setup leaves some.

An optional `BUMPY_GH_TOKEN` secret (a fine-grained token with contents and pull-request write access on this repo) makes the Versioned release PR trigger the test and bumpy check workflows. Without it, that PR gets no checks, which is fine since `release.yml` runs the tests before publishing anyway.

No `BUMPY_GH_TOKEN` is set today, so Settings → Actions → General → **Allow GitHub Actions to create and approve pull requests** must be on. Otherwise `version-pr` fails with "GitHub Actions is not permitted to create or approve pull requests".

`.bumpy/_config.json` names `versionPr.branch` (`bumpy/version-packages`) explicitly: bumpy (as of 1.19.0) replaces the whole `versionPr` object instead of merging it with its defaults, so setting only the title left the branch `undefined`. The default preamble (bumpy's logo and blurb) is dropped the same way, which is fine.

### Building the zip: `scripts/package.sh <version>`

Bumpy owns the tag, the GitHub release and its notes. The BigWigs packager only builds:

1. Create a local tag `v<version>`, so the packager's `@project-version@` (used in `## Version:`) becomes `v0.1.0` rather than `bff@0.1.0`. It's never pushed.
2. Run the packager (pinned to a release tag) in build-only mode (`-d`): fetch the `.pkgmeta` externals and write `BFF-v<version>.zip`, leaving out `tests/`, `Dev/`, `scripts/`, `.bumpy/`, `package.json`, `package-lock.json` and `node_modules/`.
3. Write `release.json` with `jq` in the packager's format: one entry for the zip, with a metadata row per interface in the `.toc` (`forever` for `16001`, `mainline` for `120105`). The packager only writes it in its GitHub upload step, which never runs here.
4. `gh release upload bff@<version>` with the zip and `release.json`.

When `CF_API_KEY` and `CURSEFORGE_PROJECT_ID` are both set, step 2 runs without `-d` and with `-p <project id>`, so the packager also uploads the zip to CurseForge. That happens before step 4, so a failed CurseForge upload stops the publish with the GitHub release still a draft. If either is missing, the script says so and builds only. The packager also uploads to GitHub, WoWInterface and Wago when it finds their tokens, so the script unsets those: bumpy owns the GitHub release, and BFF isn't on the other two.

On CurseForge the file is a `release` (the build tag `v<version>` has no alpha or beta in it). Its changelog is `CHANGELOG.md` (`manual-changelog`) as rewritten for the build (see CurseForge changelog), and its game versions come from the `.toc`'s interfaces: Forever (CurseForge's game version type 88568) for `16001`, retail for `120105`. When CurseForge doesn't list the exact version, the packager picks the closest lower one.

### CurseForge changelog

CurseForge shows bumpy's `<sub>` date as text and puts each bullet on a line above its entry, so `scripts/package.sh` rewrites `CHANGELOG.md` for the build with `scripts/curseforge-changelog.mjs` and puts the checkout's copy back afterwards. It refuses to run while `CHANGELOG.md` has uncommitted changes. The rewritten one, on CurseForge and in the zip, has the newest 10 releases and a link to the full changelog on GitHub. Each release has its date in the heading and its entries under Big update (`major`), New (`minor`) and Improvements and fixes (`patch`), with the title in bold and the detail under it. "Internal:" entries are left out unless they're major, as in What's new.

To see it: `node scripts/curseforge-changelog.mjs < CHANGELOG.md`.

### Betas

`.github/workflows/beta.yml` uploads a beta of the pending release to CurseForge, for Members who want to test it before it's out. It runs the tests, then `bumpy publish --snapshot beta` (not `ci release`, which on a PR comments npm install instructions): bumpy works out the next version from the pending bump files and runs the `publishCommand` with `<next>-beta-<short sha>` (`2.17.0-beta-a1b2c3d`). Nothing goes to git: no commit, tag, GitHub release or `CHANGELOG.md` entry, and the bump files stay pending for the real release. With no pending bump files it fails, as there's nothing to make a beta of.

Two ways to start it:

- **The `beta` label on a PR** uploads a beta of the PR's head commit (not GitHub's merge commit, so the version's sha is one in the PR) It uploads once: the label comes off again however the run went, so adding it again uploads the PR's latest commit. Uploading on every push instead would fill CurseForge with betas. A PR from a fork gets no secrets, so this only works for branches in this repo.
- **Actions → beta → Run workflow** uploads a beta of the branch picked there, normally `main`. Only this way can allow a major bump (below).

After an upload the run's summary names the version, with a link to CurseForge, and so does a comment on the PR: the labelled one, or the open PR for the branch a Run workflow picked.

Either way the first job fails unless the repo owner started it (added the label, or ran the workflow), since the beta goes to CurseForge under BFF's name. Adding labels and running workflows already needs triage or write access, and the owner is the only collaborator today.

For a prerelease version `scripts/package.sh`:

- builds with the tag `v2.17.0-beta-a1b2c3d`, so the `.toc`'s version says so and the packager uploads a CurseForge **beta** file (a tag with "beta" in it). The CurseForge app only offers it to players who chose beta files for BFF; everyone else stays on releases.
- puts the pending entries at the top of the zip's `CHANGELOG.md` (`scripts/pending-changelog.sh`, from `bumpy status --json` so it reads bump files as bumpy does; it leaves out `none` entries, and "Internal:" ones unless they're major, as What's new does), so CurseForge shows what the beta brings. `ChangelogText.lua` is written first, from the released entries only.
- uploads to CurseForge only, and fails if `CF_API_KEY` or `CURSEFORGE_PROJECT_ID` isn't set. There's no GitHub release to upload to, so WowUp's GitHub source never sees a beta, and no Discord post.

In game, a beta's version isn't `X.Y.Z`, so `Changelog.version` returns nil for it: What's new is off on a beta, and a beta never writes its version to its own record. That's on purpose: friends on the release never hear "BFF 2.17.0 is out" before it is. The flip side: a beta player isn't told "BFF X is out" in chat either, not even for a hotfix released while they're on the beta, since their own version is nil too. The CurseForge app still offers them the release, and after updating, What's new shows everything since the last release they were on. `tests/newer_bff_spec.lua` and `tests/changelog_spec.lua` pin all of this.

**Major betas.** The workflow refuses a pending `major` release (from `bumpy status --json`) unless started with Run workflow and **allow_major**. This protects Crews when a new protocol makes the beta unreadable to release players. The check also applies to protocol 3, even though its full messages remain compatible with protocol 2.

Running it again on the same commit uploads another file with the same version: bumpy only checks npm for an earlier snapshot.

### Discord announcement

After `publish` succeeds, `release.yml`'s `notify-discord` job posts the new release (title, link and the first 1500 characters of its notes, cut at a word with a link to the rest) to a Discord webhook. Each entry starts with an icon for its bump level (🚨 major, ✨ minor, 🔧 patch), and the biggest level in the release sets the embed's colour (red, gold, teal) and a footer line, and the title always has its own 🔥, so a major release, where the whole Crew should update together, stands out. Bumpy's "Published to" list and metadata comment are cut from the notes. It can't fail a release: it runs after `publish`, and `continue-on-error: true` keeps a bad webhook from failing the run. It skips itself while the `DISCORD_WEBHOOK_URL` secret is unset. The post turns off mentions, so a stray `@everyone` in a changelog pings nobody.

It's a job in the workflow, not a `release: published` workflow: it works with or without `BUMPY_GH_TOKEN`, and only runs once the zip and the CurseForge upload are done. It looks the release up by the version in `package.json` at the release commit and skips a draft, so a release bumpy couldn't finalise is never announced as the previous one.

Setup: in the Discord channel, Edit Channel → Integrations → Webhooks → New Webhook → Copy Webhook URL, then add it as the **secret** `DISCORD_WEBHOOK_URL` (Settings → Secrets and variables → Actions).

### CurseForge setup

1. Create the project on CurseForge (authors.curseforge.com → Create Project, game World of Warcraft) and wait for approval.
2. Make an API token at authors.curseforge.com → API tokens.
3. In the GitHub repo: the token as the **secret** `CF_API_KEY`, the numeric project ID (on the project page, "Project ID") as the **variable** `CURSEFORGE_PROJECT_ID` (Settings → Secrets and variables → Actions).

The project ID lives in a repo variable, not as `## X-Curse-Project-ID:` in the `.toc`, so turning CurseForge on doesn't need a release.

Bumpy creates the draft release, runs the `publishCommand`, then finalises the release and pushes the tag, so the upload goes to a **draft** release whose tag doesn't exist on the remote yet. A dry run on 2026-10-31 proved that works: `gh release upload` found a draft by its pending tag name and attached both files, and no tag was created.

`scripts/package.sh <version> --no-upload` builds into `.release/` without uploading. The packager needs bash 4, so on the Mac run it in a Linux container.

### The `.toc`

The released `.toc` keeps `## Interface: 16001, 120105` and has no `AllowLoadGameType` (#5): it costs nothing on Forever, and the retail dev loop and the released zip stay the same file. Bump the retail number when retail patches. "Forever launch day" on the map revisits it: add Forever's launch interface number, and drop the retail one once testing has moved to Forever.

### Installing

- **CurseForge app** (and WowUp's CurseForge search): once the project is set up, as above.
- **WowUp:** add the GitHub repo URL; WowUp reads `release.json` from the latest release.
- **By hand:** download the zip from GitHub releases and unzip it into `Interface\AddOns`.

The README gets a short install section with both.

## Changes to `docs/design/code-structure.md`

- Layout gains `Bindings.xml`, `package.json`, `.bumpy/`, `CHANGELOG.md` and `scripts/package.sh`.
- `release.yml` runs bumpy, not the packager directly.

## Not decided here

- The settings page layout beyond the sections above. It's a canvas page (`Settings.RegisterCanvasLayoutCategory`) with standard-looking controls, since the vertical layout has no text box for the display name. The Defaults button leaves BFF's settings alone.
- Forever's launch interface number and game type (map: "Forever launch day").
