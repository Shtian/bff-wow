---
status: accepted
---

# One Member across several installs, one writing at a time

SavedVariables are kept per computer, so the same player on a second computer, or after a wipe, starts with a new Member id (#362). Even with the same id, two installs overwrite each other today: each stamps its record with the current time at login, so the stale one wins.

We keep ADR 0001's rule of one writer per record, but the writer is now **the install that is online**, not one install forever. The game makes this safe: a Character belongs to one WoW account, and a WoW account can only be logged in once. Installs that share a Character are therefore never online together.

- **Your Characters are your identity.** A live record holding one of your Character GUIDs is yours. The record that joined first keeps its Member id. The other becomes a tombstone that names it.
- **Listen before you write.** After login an install doesn't send its own record until friends have had a chance to answer. Until then it lists the version it loaded from disk, and friends reply with anything newer, as they already do for any record that is behind.
- **Take in, don't replace.** A copy of your record that another install wrote is merged into yours field by field, and the result is published as a new version.

The full rules are in [several installs](../design/several-installs.md).

## Considered Options

- **Only fold duplicates in the Roster** (#360, shipped): hides the second row, but the two records still count twice in Goals and drift apart.
- **One record per install, folded everywhere:** no merging, but every reader of records (Goals, Trophies, Spares, Play times, Reactions) must fold, old installs never go away, and deaths and levels count twice until each one does.
- **A version per install in every record and DIGEST:** detects every conflict exactly, but needs a protocol bump and more bytes in every DIGEST, for something few players have.
- **Pairing the computers with a code:** explicit, but a wiped computer has nothing left to pair with, and the Characters already prove it.

## Consequences

- No protocol bump and no new messages. A record another install has contributed to gains one number (`after`), and the tombstone of a merged record gains one id (`now`). Older clients ignore and relay both.
- Your own changes reach friends up to 10 seconds later after a login, 30 at most. Being online shows at once.
- It also recovers what a client crash loses today: friends hold the version from the lost session, and it is taken in at the next login.
- Friends must have received the data. What an install never sent stays on that install until it is next online.
- **Leaving a Crew counts on every install.** The others move it to Left Crews at their next login.
- **Several WoW accounts for one person stay out of scope,** as in ADR 0001. They can be online together, so they'd break the rule this rests on.
