# Gallery images

The CurseForge gallery and the README banner, all in one look: the game's own scenery behind, the addon's dark window and gold, the icon's teal as a thin accent, Cinzel titles and Archivo Narrow text. The rules are in the brand register of `DESIGN.md`.

The addon in every slide is drawn from its own code, not screenshotted, so a change to the UI shows up on the next render. In-game screenshots only give the scenery behind it.

1. `npm run gallery:panel` writes the shots to `shots/rendered/<id>.png` (gitignored: they're 4K, so render them rather than commit them; see "Rendered shots" below).
2. `npm run gallery` writes `out/<id>.png`: 1920×1080 for the gallery, 1600×520 for the README banner, 1400px wide for the images in the CurseForge description. `npm run gallery -- 02` renders only the slides whose id starts with `02`.

A missing shot stops the render. To preview the layout before you have them all, run `npm run gallery -- --draft`: missing shots become dashed placeholders, and those slides get a red DRAFT stamp so they can't be uploaded by mistake.

## Rendered shots

`panel/scenes.lua` loads the whole addon against an emulated WoW client (`panel/wow.lua`, the frame API and layout; `panel/api.lua`, the game API), starts a Crew and the simulated Members from `Dev/Sim.lua`, plays a short story (an away session, Spares, a dungeon clear, a rare, a goal, cheers) and records what each scene draws. `panel/page.html` draws that over the scene's scenery screenshot at 2× (3840×2160), blurring the scenery under the frame so the old in-game frame doesn't show through. So crops in `slides.json` for rendered shots are in 2× pixels; the render prints each frame's box to crop around.

1. `brew install luajit ffmpeg` once, and `npm ci`.
2. Put the game's Friz Quadrata in `panel/fonts/FRIZQT__.TTF` (gitignored: it's Blizzard's). Take it from the game's CASC storage with a tool such as wow.export. Arial Narrow comes from macOS. Without the font, `npm run gallery:panel -- --draft` uses a stand-in.
3. `npm run gallery:panel` (about 30 s), or `npm run gallery:panel -- feed` for the scenes whose id starts with that.
4. Change what's shown in `panel/scenes.lua`: the story steps (each a `Dev/Sim.lua` action or a Core call), and one entry per scene with its scenery, where the frame sits on it, and the old frame to cover. Item names and icons are looked up on Wowhead once and kept in `panel/items.lua`; game icons are downloaded to `panel/build/`.

A texture the page has no art for prints `no art for …`: add a stand-in to `Icons.STAND_INS` in `panel/icons.lua`, or a drawing to `BUILTIN` in `panel/page.html`.

## Taking scenery screenshots

Only needed for new scenery. The panel tabs, the Camp band, While you were away, the toasts and the Pocket Camp are drawn over these at the spots set in `panel/scenes.lua`, so a retaken screenshot needs its frame at the same spot, or a new spot there.


- Full screen at native resolution, with a scenic spot behind the panel. That screenshot is the slide's background, only lightly softened, so pick a place worth seeing.
- Raise the UI scale a step or two. A frame is never enlarged past 1.4x, so a bigger panel in the capture means bigger, sharper text in the image.
- **Crop every shot** with `"crop": [x, y, width, height]` (pixels in the screenshot) in `slides.json`. Take about 1.3–1.5x the panel's size, so some bright scenery frames the dark panel. Without a crop the whole screen is shown, the panel ends up tiny, and the render warns about it.
- `camp.jpg` is the Camp band at the top of the panel. Crop it wide and short, around the band with a little of the panel below, and have a few friends online and asleep, a grave with a flower and a spark (`/bffdev` can set these up).
- `pocket.png` is the Pocket Camp, used on the banner and on its own slide. Have four or five friends online doing different things (one fighting, one fishing, one in a dungeon doorway), and crop it tight to the Camp with a little scenery around it.
- `away.jpg` is the While you were away popup: choose **Start sim (4)** in `/bffdev`, then **Away** after the reload; it shows once sync settles (about 10 s).
- `toast.jpg` is shown below the While you were away popup on the cover. Crop it tight to one or two toasts (`/bffdev toast`, a death next to a ding).
- The panel tabs (`roster`, `feed`, `goals` (Trophies), `spares`, `when` (Play Times), `professions`, `together` (Dungeons)) share one crop: take them in one session without moving or resizing the panel or turning the camera, and keep minimap buttons and the quest tracker clear of the crop's corners.
- Fill each tab before the shot: alts expanded on the Roster, reactions sent in the Feed, a cleared dungeon on the Trophies shelf (Dungeon in `/bffdev`), one Spare claimed, every Member's professions shared. If a tab stays thin, the gap is in the sim's data in `Dev/Sim.lua`.
- Mock data (dev checkout): `/bffdev` opens the console to start a local test Crew, and `/bffdev toast` shows sample toasts.

## Slides

Each entry in `slides.json` has:
- `id`: the file name.
- `layout`: `left` or `right` (the copy's side), `hero` (the cover, copy on the left, with the small BFF lockup), `steps` (a numbered how-to, no screenshot), `plain` (the shot alone, no copy; set `width` and `height` to the crop's proportions) or `banner` (the icon and title, with its shot on the right when it has one).
- `title`: 2–4 words, so it reads in a CurseForge thumbnail (about 300px wide).
- `caption`: one sentence, for the full-size view.
- `shots`: one, or two on the hero, where the second sits below the first.
- `steps`: for `steps` only. Wrap a chat command in backticks to set it in gold.
- `pixelated`: on a shot, scale it without smoothing. For pixel art like the Pocket Camp; leave it off for shots with text.

`width` and `height` default to 1920×1080. Keep product terms lowercase in captions ("crew", "characters"); the reader doesn't know them yet.

## The Pocket Camp animation

`out/pocket-camp.webp` (the README) and `out/pocket-camp.gif` (the CurseForge description, and the README's fallback) are drawn from the addon's own code, not recorded in game. `pocket/timeline.lua` runs `Camp.pocket` and `UI/CampScene.lua` against a stub of the WoW frame API and records every texture, scene by scene; `pocket/page.html` draws those from `Media/` over a blurred crop of `shots/away.jpg`. So new poses, animations and season art show up on the next render.

1. `brew install luajit ffmpeg webp` once, and `npm ci`.
2. `npm run gallery:pocket` writes both files (about a minute). `npm run gallery:pocket -- --stills 30,120` writes only those frames, to `pocket/build/stills/`, to check a scene.
3. Change what's shown in `pocket/timeline.lua`: one function per scene, each a few `show` (who's online and what they're doing) and `hold` (for how long) calls. Keep the text to a title per scene; the camp should speak for itself.

## The listing's text

The CurseForge description lives in [`docs/curseforge-description.md`](../curseforge-description.md). CurseForge doesn't read it from the repo: paste it into the project's description (Markdown) after changing it. Its images load from `out/` on `main`, so commit and merge new renders before pasting. They're the `listing-*` slides: cropped to the panel so its text reads at the description's width, and without a title, since the description has its own. Those slides aren't for the gallery carousel, which has the others. The exception is `listing-globe.png`, the live globe on bffcamp.com: `npm run gallery:globe` captures it again.

The rest of the listing is set by hand in the authors console:

- **Summary:** "Keep up with friends who play at different times: see what they did while you were away, and keep a campfire of everyone online on screen."
- **Images:** give each gallery image the slide's `title` as its title and its `caption` as its description, keep them in `slides.json` order (leave out the banner and the `listing-*` slides), and turn on the carousel (shown at the top of the project page).
- **Links:** Source (the GitHub repo), Issues (`/issues`) and the buy me a coffee page, in the project's social links.
