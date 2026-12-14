# The Crew chat is one Crew-wide value: the newest write among current Members' records wins

Players asked for a chat channel the Crew can talk in, joined for them when they join the Crew or when someone sets one up. Every Member must end up in the same channel, so its name and password are the first setting the whole Crew shares. ADR 0001 has no Crew-wide authority and every record has one writer, so the shared value is built from own records, the way channel generations are (ADR 0008):

- **Whoever sets, renames or clears the Crew chat writes it into their own record:** the name, the password typed by the person, and when it was set (server time). A clear is written the same way, with no name.
- **Each client uses the newest such write among current Members**, skipping left and Removed Members, with the Member id breaking a tie. A Removed Member can't change your Crew chat.
- **Any Member may change it, after a confirmation** that says it changes the Crew chat for every Member. There is no owner to check against.
- **It's not the Crew channel.** The Crew channel is BFF's hidden channel, derived from the Crew code; the Crew chat is a channel players type in.

Joining and leaving:

- A personal "Join the Crew chat" setting, on by default, joins the active Crew's chat. A `/leave` holds until the next login or `/reload`; the setting is how a person stays out.
- The first time BFF joins it, it adds the channel to `ChatFrame1`, and never touches chat windows again.
- BFF says the Crew chat's channel number in chat once a session, and shows it in Settings. A player who types in the hidden Crew channel is told where the Crew chat is.
- BFF waits out chat lockdown quietly, and says once per session when the channel limit is full.
- BFF never leaves a Crew chat when switching Crew or leaving the Crew. It leaves one it joined only when the shared value is renamed or cleared, so renames don't pile up channels.

When the game won't let a Member in (`INVALID_NAME`, `WRONG_PASSWORD`, banned), that client says so in chat and in Settings and asks for a new name. There are no generations for the Crew chat: players see and type its name, so it can't change behind their backs.

## Considered Options

- **A new Crew-wide record anyone may write:** a new kind of sync object and a protocol bump, for what newest-write-wins over own records already gives.
- **Not shared, each person types the name and password:** no auto-join, which was the point.
- **A password derived from the Crew code:** no second secret, but friends without BFF couldn't be told how to join.
- **Generations for the Crew chat, as for the Crew channel:** a visible name change nobody chose. A new name is picked by a person instead.
- **Restoring the password, or turning off announcements, when BFF's client owns the channel:** fights the game's own commands and possibly another Member's client. BFF leaves the game's channel settings alone.

## Consequences

- The record grows by one small field. Older clients relay it untouched but don't auto-join; their players can still `/join` by hand. A minor bump, not a protocol major.
- The password travels in records in plain text. Accepted: anyone who can read records has the Crew code anyway.
- The game makes the first joiner the channel's owner, and the owner can change the password, kick or ban from chat. BFF can't prevent that; a stale password shows up as the `WRONG_PASSWORD` notice.
- The game's channel bug (ADR 0008) can break the Crew chat when everyone has left it, which for a Crew that rarely overlaps will happen. The fix is a rename by any Member.
- A character in several Crews may stay in more than one Crew chat, since switching Crew never leaves one.
