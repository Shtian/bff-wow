# Our story

**Status:** draft, not built. It gets its own page, a line in While you were away, and **Import a backup** in Settings (2026-12-28). Making the link and importing a backup are both proven with the site's own code ([below](#what-has-been-tried)), and copying and pasting up to 150,000 characters works in game.

**The site's side** is built and live: `Shtian/bff-wow-web`. Where its docs and its code differ, this follows the code (`src/logic/export.ts`, `people.ts`, `diary.ts` in `prototypes/stack`).

## The idea in one line

**Our story** in BFF gives you a link. Opened in a browser, it shows what your Crew has done, day by day, on a map at bffcamp.com. Logged in, you can save it there, and **Import a backup** brings it back into BFF.

## What a player does

1. Opens **Our story** in BFF. The link is there, already selected.
2. Presses Ctrl+C (Cmd+C on a Mac) and pastes it into a browser.
3. Reads the story. No login is needed.
4. Does the same some weeks later, and the story has grown.

An addon can't open a browser or write to the clipboard, so copying is as short as it gets.

## What it says

| When | Words |
|---|---|
| Always, by the link | Press Ctrl+C, then paste it into your browser. |
| After Ctrl+C | Copied. Now paste it into your browser. |
| Always, smaller | Keep this link to yourself. Your Crew code is in it. |
| | Opening it lights your Crew's fire on the site's world map, without names. |
| While it's being made | One moment. |
| **Keep a Diary** is off | Keep a Diary is off, so new days aren't written down. The story has what came before. With a button that turns it on. |
| More than one Crew | It has all 3 of your Crews in it, also one you've left. This one comes first. |
| Nobody else in the Crew | Your story starts here. It gets better with friends in it, and every day you play. **Light your Crew's fire** then says "It takes two. Invite a friend, and yours burns on the globe too.", and the line about lighting it isn't shown. The site lights no fire for one Member. |

"Copied" means the keys were pressed in the box. The game doesn't tell an addon more than that.

Without a Crew there is no Our story.

## What is in the link

`https://bffcamp.com/crews#BFF1:<data>`, where the data is JSON, raw deflate, then base64 for addresses (`-` and `_`, no `=`). Browsers don't send what comes after `#`, so the site's server never sees it unless you log in and save.

The fields are in the site's `docs/export.md`. These are the rules this side has to get right:

1. **The Crew you're playing with is first,** then your others, then those you've left. Without a login the site opens the first one.
2. **All Crews are in it,** on every Ruleset, read from the saved slots. So the link holds the code of each.
3. **Who caught or killed something is a name, with the GUID beside it as `g`.** The site shows the name, and the import needs the GUID. BFF saves only a GUID (`catches[].c`, `rares[].c`, `goals.rareKills[].character`, and the same in `diary.left`). The site drops a GUID where the name should be, and keeps `g` in the backup.
4. **An empty list is left out.** Lua can't tell an empty list from an empty table, and one `{}` where the site expects a list makes it refuse the whole link. Missing means unknown there, which does no harm.
5. **A table with numbers for names is always an object,** also when the numbers happen to be 1, 2, 3. Otherwise trophy step 1 becomes step 0 on the site.
6. **Removed Members aren't in it,** since their records are already deleted. Only id and name are, under `removed`.
7. **Never in it:** gold, XP, the quest log, the Crew chat's name and password, and where windows stand. Friends' Play times, quests, Spares, Claims and Reactions aren't either.
8. **`ruleset.realm`** is the realm name, if BFF has one. A Crew from before Forever's rulesets is found by it.

**Friends' last spot and when they last played are left out,** also for Members who left. The site never reads them, and where a friend is now shouldn't leave the game without a reason. Decided 2026-12-28, and `export.md` says the same. Your own are in it.

### How long it gets

Measured on made-up Crews, with every Character playing every other day:

| Crew | Characters in the link |
|---|---|
| 4 Members, two weeks | 11,000 |
| 5 Members with 2 Characters each, 3 months | 22,000 |
| The same, a year | 51,000 |
| 10 Members with 3 Characters each, a year | 133,000 |

Chrome cuts a pasted link at 512,000 characters, and the site takes 700,000. So **one link can hold everything for years,** and "only what's new" isn't needed.

The site refuses a whole link that is over any of its limits, so BFF checks them first and stays below:

| Limit | The site's | BFF stops at |
|---|---|---|
| Characters in the link | 700,000 | 500,000, for Chrome |
| JSON before it's packed | 4,000,000 bytes | 3,500,000 |
| Crews | 20 | 20 |
| Friends in a Crew, also those who left | 100 | 100: those who left go first, oldest first |
| Characters of a Member | 60 | 60: last played first |

If it's too much, Crews you've left are dropped first, oldest first, then the others until only the one you're playing with is there. The page says which. If that one alone is too big, there is no link, and the page says "Your story has grown too big for a link." It should take decades, but must not be a link the site refuses.

## No new traffic

Nothing is sent to the Crew, no record field is added, and there is no protocol bump. BFF doesn't contact the site, and works the same if the site is gone.

## Where it goes

**Our story has its own page in the menu,** after Play Times, and **a line in While you were away** when there are new days to read. Decided 2026-12-28. An icon in the header, a book in the Camp and a strip in the Feed were tried and dropped.

**The page doesn't list what happened.** That is the Feed's job. It shows what the site gives, with the link at the foot, and makes people want to open it. Decided 2026-12-28.

The page is drawn with the addon's own code in `prototypes/our-story`: `node prototypes/our-story/render.mjs`, then open `build/index.html`. It needs what the gallery needs (`docs/gallery/README.md`). `art.mjs` draws the pictures from the site's own map.

**The page,** decided 2026-12-28. The globe from the site is on the right, with the Crew's fire on it. On the left:

| | Words |
|---|---|
| Headline | 18 days together |
| Under it | 14 zones, 6 dungeon clears and 5 friends |
| Above the list | On **bffcamp.com** you can |
| **Light your Crew's fire** | It burns among other Crews' on the globe. Visit theirs, and leave a log to say hello. |
| **Play the story** | Watch it unfold on a map, day by day. |
| **Add memories** | Log in to write about the best evenings together. |
| **Keep a backup** | Log in to save one. You can import it in Settings. |

The small panel has shorter lines, and so does any panel where the long ones don't fit, as when Keep a Diary is off. All four are always above the link.

A list of days, bars for each day, a map that plays in the panel, a book, and small fires for other Crews were tried and dropped.

**What can be promised about the globe,** from the site's code and `plan.md`:

| True | So don't say |
|---|---|
| Each Crew has one fire, in a home zone. Others can be in the same zone | That a spot is reserved or secured |
| Without a login it settles into embers after 14 days, and may burn out if the map is full. A saved Crew's never burns out | That it lasts, without saying "log in" |
| Anyone can look at a fire: figures, pets, zone, and a name if the Crew wrote one for the map | That you see who they are |
| Anyone can leave a log on another Crew's fire. The Crew is told how many, never who | "Connect", "meet" or "message" |

**The fire** is in the zone the Crew has the most days in, the same rule as the site's. The zone's place on the globe is worked out from the site's map. BFF doesn't know where other Crews are.

**The globe turns into place** each time the page opens, as on the site: from the open sea behind it, slowing down over 2.4 seconds. Then the fire lights. After that only the whirlpool in the sea turns, slowly, as on the site. The globe doesn't turn again when the panel is resized or redrawn. It is one picture of 1024 × 1024 with 48 frames of the globe and 24 of the whirlpool, made by `art.mjs`. Everything else on the page is there from the start, so nobody waits to copy the link. Decided 2026-12-28.

**The line in While you were away** is one more row, with a book. A band with a button, and a quiet link in the footer, were tried and dropped.

**The facts** come from the Diary of the Crew you're playing with: days written down, the first of them, different zones, clears, and Members in the Crew.

**The line in While you were away:** "Our story has 8 new days to read", with **Read it**, which opens the page. "New" means since the link was last made: BFF can't know what was read on the site.

- At most every two weeks, and only when the Diary has new days since the link was last made.
- Before the first time: once, when the Diary has seven days. "Our story has its first week in it."
- Never the only thing in the popup. It doesn't open it by itself.

## Import a backup

The site keeps your last three exports, for you only, and gives one back as text to copy: `BFF1:<data>`. It is the link's content without `friends`, the records of those in the Crew now. Names can still be in `removed`, `diary.left` and the Feed. The site already tells people to go to **Settings** and press **Import a backup**.

**Where:** a row in Settings, "Import a backup from bffcamp.com", above Delete the Diary. Also a quiet link on the page you see without a Crew, "Had BFF before? Import a backup", since that is where someone with a wiped disk lands.

| Step | Words |
|---|---|
| Paste | Copy your backup from your account on bffcamp.com, then press Ctrl+V here. |
| Check | Your backup from 27 November 2026 has: a Crew on Normal, with 18 days in its Diary. Old guild, a Crew you left. The settings you had changed. |
| | It adds to what BFF has here and replaces nothing. Anything newer your friends have is kept too. |
| Done | Welcome back. Your Crews, your Diary and your settings are back. Friends show up when they're online. With **Open Our story**. |

The check doesn't use the friends' names a backup may hold in the Feed, so a Crew without a label is "A Crew on Normal".

| When it can't | Words |
|---|---|
| Not a backup | This isn't a backup from bffcamp.com. |
| Damaged or cut short | Part of this backup is missing. Copy it again with the Copy button on the site. |
| From a newer BFF | This backup is from a newer BFF. Update BFF first. |
| The Character you're on isn't in it | Asks before going on: "Fenwick isn't in this backup. Don't import it if this is another WoW account." Two accounts with the same backup would be the same Member. |
| In combat or an instance | Blocked, like changing Crew. |

**The box holds only the start of what is pasted.** The game works through pasted text one character at a time, and each takes longer the more the box holds: 40,000 characters stopped it for about 2 seconds and 100,000 for 13, on an M2 Mac. So the box gets `SetMaxBytes(2048)`, and `OnChar` collects every character in a table until a frame passes without a new one. Then the box shows "Backup pasted, 38,000 characters". The same 100,000 then took 0.7 seconds. Baganator and EllesmereUI import this way on Forever. If the box is full but nothing more was collected, the limit is lifted and the player is asked to paste once more.

The link from Our story can be pasted too. Its friends are ignored.

### What it does

It changes the saved data, and then BFF starts over as after a login. So the rules for listening before writing ([several-installs.md](several-installs.md), ADR 0014) protect what is newer among your friends.

1. **Which Crew:** same Ruleset and same code. One you don't have is added, and you rejoin it by its code. One you had left stays left.
2. **All or nothing.** Everything is checked and merged in a copy of the saved data, which replaces it only when every Crew went well. The site keeps fields it doesn't know as they are, so a backup can hold anything: `me` and the records in `diary.left` go through the same check as a record from a friend, and the rest is checked field by field. One bad Crew gives `damaged` and changes nothing.
3. **You:** the backup's Member id is taken back. If you already have a record with that id, the two are merged as with a friend's copy, and yours keeps its version.
4. **If you had joined as someone new,** the two become one **at once**, by asking for it right after the import. Without that it waits for a friend to be online.
5. **The Diary** is merged with `Diary.merge`. Trophies keep the earliest date.
6. **Removed Members:** what you chose here wins. A Member Removed in the backup but in the Crew here stays. The Diary of someone Removed here must not come back with the backup, but `removed` only has an id and a name, and the Diary goes by Character. So Remove notes the Characters' GUIDs in `removed[id].guids` from now on, and the import leaves those out of zones, milestones, clears, `left` and `former` before `Diary.merge`. For someone Removed before that, `diary.left[id]` and the `former` entries with that id are still left out, and the GUIDs in them are used the same way. Only if the backup has neither can their days come back, without a name.
7. **Label and Together marks** only fill what is empty.
8. **Spares:** if both sides used the same number for different items, `OwnCopies.merge` gives yours a new one. `spareItems`, `spareWinners` and `givenNames` must follow it, as in `Spares:ownTakenIn`, before the backup's fill the gaps. If you had joined as someone new, they are filled in after the two have become one. `nextSpare` is the highest on either side, and above every number in the merged record. A Spare or Claim withdrawn since the backup may come back once, as between two computers.
9. **The Feed and Play times** only come along for a Crew you didn't have.
10. **Settings** only change if they're still at their default.
11. **Which Character uses which Crew** is filled in where BFF has no answer.
12. **Numbers used as names** are text in JSON. They become numbers again field by field, never for Member ids, which can be all digits.

Importing the same backup twice changes nothing.

## Words that must change

- **Keep a Diary** says "Stays on this computer". That is no longer true for someone who opens the link. Proposed: "Keep a Diary: where you and your Crew went and what you did, day by day. It stays on this computer until you open Our story".
- `diary.md` says that nothing shows the Diary yet.
- The README and `docs/curseforge-description.md` get a line and a link to the front page, `https://bffcamp.com`, not to `/crews`.

## Code

- **`Core/Story.lua`,** pure. `Story.content(db, options)` makes the table and `Story.text(content)` the JSON. It has its own small JSON writer, where a list is marked as one, for rules 4 and 5.
- **Core's interface:** `story()` gives `{ text, crews, left, dropped }`, `storyFacts()` the facts, and `storyShown()` notes that the link was made. It starts from `self.account`, with the active slot first.
- **Settings** are those that differ from their default, by `SETTINGS` in Core, so a new setting comes along by itself. `paused` and the four window places are skipped.
- **`Core/Backup.lua`,** pure. `Backup.read(json)` gives the content or `damaged`, `Backup.summary(content)` what the check shows, and `Backup.into(db, content)` changes the saved data. It has its own small JSON reader, with a limit on depth.
- **Core's command** `importBackup(content)` runs it, starts the session over and calls `recogniseYou()`.
- **`UI/ImportBackup.lua`** draws the three steps.
- **`Comm/Payload.lua`** gets `fromBackup(text)`, which gives the JSON or one of `notABackup`, `tooNew` and `damaged`. It takes both kinds of base64. It also gets `forAddress(text)`: LibDeflate's `CompressDeflate`, then base64. BFF already ships LibDeflate, and tests can run it.
- **`UI/StoryTab.lua`** draws the page. It shows "One moment." and makes the link on the next frame.
- **Saved:** `storyShownAt` and `storyRemindedAt` in the Crew's slot.
- **`/bff story`** opens it.

**Not the client's own JSON.** Forever has `C_EncodingUtil` with JSON, deflate and Base64, which answers the site's open question. But its `SerializeJSON` may fail on tables with numbers for names, and offline tests can't run it. Its `CompressString` is the way out if LibDeflate turns out to be slow in game.

## Tests

1. A made-up Crew gives the JSON in `tests/fixtures/story-1.json`. The site gets the same file in `tests/exports`, so a change on either side fails a test.
2. The link unpacks to that JSON, with only letters an address can hold.
3. The active Crew is first, left Crews are last and say `left`.
4. Catches, Rares and goals have names, also for a Member who left.
5. No gold, Crew chat, XP or friends' Play times, in any Crew. No last spot or last played for a friend or a Member who left.
6. Empty tables are left out. A trophy track with only step 1 is an object.
7. A Removed Member's Characters aren't anywhere but in `removed`.
8. Broken saved data is skipped and never an error.
9. The messages sent are the same whether or not the link is made.
10. The line in While you were away follows its rules.

For the import:

11. A wiped disk with no friend online: Crew, Member id, Diary, first catches and trophies are back.
12. A wiped disk with friends who have newer history: the newer history wins, and nothing old is told as news.
13. Joined as someone new first: the two become one, and a friend who comes online later agrees.
14. Imported twice, or over newer data: nothing is lost and nothing doubled.
15. A Crew left since the backup stays left. One left in the backup is added as left, also on another Ruleset.
16. Damaged, cut short, too new and not a backup each give their own answer, and change nothing.
17. A setting you've changed stays as it is.
18. A backup without the current Character asks first.
19. A damaged second Crew changes nothing in the first.
20. Two different Spares with the same number keep their own bag item and winner.
21. A Member Removed in the backup but here now stays. One Removed here stays away, also from the Diary.

And for the link: over each limit above, it is still one the site takes, or there is none.

## What has been tried

`prototypes/our-story/export.lua` makes the link from saved data. On a Crew played by BFF's own code, with a Member who left, the site's `readExport` took it, and the story was the same as from the site's stand-in (`tools/bff-buttons.html`). The four sizes above were read too.

`prototypes/our-story/import.lua` reads a backup back. `import_try.lua` makes a link, runs it through the site's own code for reading an export and making a backup, wipes BFF and imports it. Its ten cases cover 11–16, 19, 20 and the first half of 21 above and pass, with BFF's own sessions talking to each other. It does Crews, not yet settings (17) the question about the Character (18), or the Diary of someone Removed (21). To run it: `BFF_WEB=<checkout of the site> busted prototypes/our-story/import_try.lua`.

The backup of the year with 5 Members is 38,000 characters, and a very big one 100,000. Reading that took 0.05 seconds outside the game.

## To check in game first

These decide if the boxes work as drawn. A small test addon answers them in five minutes, and needs no Crew except for the last one:

- Text of 6,000, 40,000, 100,000, 150,000 and 500,000 characters: can it be selected, copied and pasted whole, and does the game freeze?
- Does the box see Ctrl+C, and Cmd+C on a Mac?
- How long does the link take to make and read back for a real Crew?

1. `scripts/fetch-libs.sh`, then `node prototypes/our-story/text-test/build.mjs "<AddOns folder>"`.
2. In the game, type `/bfftext` and follow the three steps for each length. If a plain box stops the game or loses text, try the short one, which collects the letters without holding them.
3. Paste the longest one into a browser's address bar or a text editor too, since that is where the link goes.
4. Log out. The results are in `BFFTextTest.lua` under `SavedVariables`, without the texts.

**Tried 2026-12-28** on an M2 Mac. Everything was copied and pasted whole, and the box sees Cmd+C and Cmd+V:

| Characters | Showing and selecting | Pasting into a plain box | Pasting into the box that holds the start |
|---|---|---|---|
| 6,000 | under 0.001 s | 0.05 s | 0.05 s |
| 40,000 | under 0.001 s | 2.1 s | 0.3 s |
| 100,000 | 0.002 s | 13.1 s | 0.7 s |
| 150,000 | 0.003 s | not tried | 1.1 s |

The game stands still while it pastes. So the page can show its link in a plain box, and the import uses the other one. 500,000 characters is not tried, and no Crew is near it.

**A real Crew's link** was 10,500 characters (41,000 bytes of JSON). It took 0.04 seconds to make and 0.02 to read back, so it can be made in one go when the page opens. At that pace a year's link of 51,000 takes about 0.2 seconds.

Then read one real link on the site's dev deployment before the release, and don't commit it.

## Building it

1. **The page and the link,** `minor`. Core, tests, the page, `/bff story`, the changed words, **Our story** in `CONTEXT.md`.
2. **Import a backup,** `minor`, in the same release as the page. The site and the page both promise it.
3. **The line in While you were away,** `minor`.

**Not in this:** writing memories in BFF, and a fire link, which the site no longer needs from BFF.
