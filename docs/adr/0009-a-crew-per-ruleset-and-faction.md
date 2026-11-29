# A Crew per ruleset and faction, each in its own slot

A player asked to use BFF with one group of friends on PvP and another on RP, without mixing them. Until now `BFF_DB` held one Crew for the whole account. But a Crew's channel only reaches Characters on the same ruleset and faction: Forever has one world per ruleset in each region, and the channel spike (#6) showed custom channels don't cross factions. So logging in a Character on another ruleset joined an empty channel, and that Character still showed up in the Crew's roster.

So each **ruleset and faction** now has its own Crew:

- **Each Crew's data lives in its own slot.** That's `BFF_DB.crews[slotId]`, which holds the code, the Member id, the records, Feed, goals, Spares, catches, channel moves, Appear offline, play times and the stray. A ruleset and faction points to its active slot from `BFF_DB.rulesets[key]`. Settings, panel and Pocket Camp positions, the minimap button and What's new state stay at the top level, because they belong to the player, not a Crew. Core gets the account table and the active slot.
- **A Member id belongs to a Crew.** Two Crews never see each other, so a shared id would give them nothing. A new id also keeps two Crews from sharing one record, and with it one set of Characters, looks and Spares. Rejoining a Crew you left brings back its slot, and so its id.
- **A Crew you left is an inactive slot.** It replaces `keptCrew`. Starting or joining a different Crew on the same ruleset and faction still deletes it, so only one left Crew is kept, as before.
- **How the key is built:**
  - On Forever, `GetRealmName()` and `GetNormalizedRealmName()` return `""`. `C_GameRules.GetCurrentGameModeRecordID()` names the ruleset: 14 is PvP, 15 Normal, 16 Roleplay, 18 Roleplay PvP. The GUID server IDs seen were 6856 (PvP), 6939 (Normal), 6944 (Roleplay) and 6943 (Roleplay PvP), checked in game on 2026-11-27. A ruleset can have several: two Characters in one Normal world, who whispered each other and shared the Crew channel, had 6855 and 6939 (#356). So a server ID points to a ruleset, but one server ID isn't the whole ruleset.
  - The key is the first of these that's available: `realm:<GetNormalizedRealmName()>:<faction>` if the name isn't empty (that's retail), otherwise `mode:<record id>:<faction>`, otherwise `default`.
  - The faction comes from `UnitFactionGroup("player")`.
  - The code checks what the game provides, never which game it is.
- **When an ID changes, BFF repairs the key.** A game-data row ID can be renumbered by a patch, and server IDs can change in a merge. So each ruleset entry also saves its record ID, its server IDs, and its name, read from your own Battle.net `richPresence` ("Forever - Normal - Stormwind City" gives "Normal"). A login whose key isn't found looks for an entry with the current server ID, then one with the current name, and moves it to the new key. An entry adds each server ID it sees, so a ruleset with several server IDs still repairs once a login on each one has been seen. The sync log notes the move. Only when nothing matches does it start a new entry.

## Moving the old data

This is BFF's first migration of saved data:

1. **Today's Crew data becomes one unplaced slot.** Placing it on whichever ruleset you log into first would be wrong whenever your first Character after the update isn't on the Crew's ruleset.
2. **A login places it** when its server ID is among those of the other Members' Characters, since your friends are where the Crew is. If you're alone in the Crew, your Main's server ID is used instead.
3. **Old records have no faction**, so placing it by server ID is **provisional** until BFF hears another Member through it. While it's provisional, the no-Crew card on the other faction of that ruleset offers "Bring your Crew here". When this login's server ID doesn't match, the no-Crew card says where the Crew is only when one of your Characters is on one of those server IDs and that server ID is saved on another ruleset's entry. Otherwise it asks once whether this is where the Crew is, because a server ID that doesn't match may still be this ruleset (#356). Joining the Crew's code places it here too, keeping your Member id.
4. **Placing it doesn't drop Characters.** At every login, the current Character is removed from any other slot's own record. That's how Characters of another ruleset or faction leave it: playing a Character shows where it belongs. Dropping by server ID when placing (as first built) dropped alts on another server ID of the same ruleset, so #356 removed it.
5. **The old top-level keys stay for a few releases**, so a player who goes back to an older BFF still finds their Crew. A later release deletes them.

## Considered Options

- **Key by realm name:** returns `""` on Forever.
- **Key only by server ID or only by the ruleset name:** a merge can change a server ID, and the name is in the client's language, so each one alone is fragile. Both are kept, but only for repairing the key.
- **Our own table of record IDs to ruleset names:** has to be updated for Hardcore and any new ruleset. The name read from `richPresence` works for rulesets we haven't seen.
- **Split all of `BFF_DB` per ruleset:** least code, but settings, positions and What's new would reset on each ruleset.
- **One table per ruleset instead of per Crew:** fixes "one Crew per ruleset" in place, so allowing several Crews (#317) would take a second migration. With slots, #317 only needs to change how the active slot is chosen.
- **Place the old data by your own Characters' server IDs:** a player whose Crew is on PvP and who logs an RP alt first would give it to RP.

## Consequences

- **The protocol doesn't change.** The channel, messages and records are as before. Mixed versions in one Crew work: an existing Crew keeps its Member ids, and a record that drops Characters wins by version on older clients too. Older clients just don't split by ruleset.
- **A player in two Crews is two Members**, each with its own display name and id.
- **Retail realms work the same way**, but connected realms haven't been tested.
- **A faction change through the paid service, or a Hardcore Character moving to another ruleset**, lands in a different key, the same as playing on another ruleset.
- **Until the old top-level keys are deleted**, the saved file holds two copies of the Crew data.
