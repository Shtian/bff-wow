---
status: accepted
---

# The link decides what goes out next

Inside an instance the game lets BFF send about 10 addon messages at once, then about one a second (#370; the wiki's per-prefix limit, which it says applies to whispers only in instanced content). ChatThrottleLib retries a refused message itself, and once it holds several, its priorities don't decide the order: a one-chunk DOING handed over at `ALERT` went out only after 9 DATA chunks, 10 s late, and a DIGEST waited 8 s and went out listing versions that were already old (#381). A minimum gap between own DATA sends was considered first and dropped: a simulation showed it saves about one whole record in a boss kill, nothing in a wipe, and slows the open world. ADR 0007's outbox only kept order within each peer: one-chunk messages and every peer's next chunk all went to ChatThrottleLib at once.

So the channel link now keeps everything it hasn't sent in its own outbox, and **hands ChatThrottleLib one chunk at a time for the whole link**, the next when the callback for the one before comes. ChatThrottleLib then never holds more than one of BFF's chunks, so the order is BFF's. The link doesn't count the game's limit itself. Outside an instance the callback comes at once and chunks go at ChatThrottleLib's own rate. Inside, a refused chunk waits in ChatThrottleLib until the game allows it, and nothing else of BFF's queues behind it.

The order:

1. **Short messages first.** Every one-chunk message (DIGEST, DOING, WHERE) goes before any chunk of a longer message, oldest first.
2. **Long messages one friend at a time.** The oldest long message goes to one friend in full, then to the next, so the first friend has it after about 9 s inside an instance instead of everyone getting it at the end.
3. **A newer message replaces a waiting one of the same kind.** Your own DATA, a DOING, a WHERE or a DIGEST that hasn't started to a friend is replaced by a newer one of the same kind to them, which takes its place in the line. A message already started finishes. A reply with other Members' records is never replaced.

## Considered Options

- **Count the game's limit in BFF** (10 at once, 1 a second, inside an instance only): more exact, but it copies numbers the wiki says the server can change at any time, and it needs to know when BFF is "in an instance" the same way the server does. Handing over one chunk at a time adapts to whatever the limit is, at the cost of up to ChatThrottleLib's 0.35 s retry per chunk once the limit is hit.
- **A minimum gap between own DATA sends:** see above. Replacing a waiting own DATA does the useful part of it, and only when something is actually queued.
- **Keep handing one-chunk messages over at once, at `ALERT`:** that's what failed inside instances.
- **Each friend's chunks in turn** (round robin): every friend gets a long message at about the same time, which is the end. Finishing one friend first gets the record to the first friend sooner and the last no later.
- **Build a DIGEST when it goes out** (Core hands the link a function, #381's first idea): with short messages first a DIGEST waits a few seconds at most, so in a boss kill the out-of-date copies go from 4 to 2 without it. Building each copy as it goes would remove those 2, but it changes the port for little. Left for later, if a trace shows out-of-date DIGESTs again.
- **Let a short message of your own cut into a long one already going:** a long message paused behind others can go quiet for more than Framing's 30 s, and the friend then reports it lost.

## Consequences

The figures come from a simulation of the link, chunk by chunk, fitted to the #370 trace: 4 friends inside an instance unless said otherwise.

- Inside an instance a DOING or DIGEST waits at most for the chunk ChatThrottleLib holds and the short messages ahead of it. In a boss kill the longest DOING wait goes from 101 s to 4 s and the longest DIGEST wait from 96 s to 4 s. Most of #381 goes with it: out-of-date DIGEST copies go from 4 to 2.
- Your record goes after the short messages, and once the game's limit is hit each chunk can wait up to ChatThrottleLib's 0.35 s retry. In the #370 trace (2 friends) the last friend has the record after about 12 s instead of 8 s.
- One friend at a time gets the average friend your record sooner (a boss kill's Clear after 21 s instead of 41 s with short messages first alone), and the last friend no later.
- A long reply already going holds back your own DATA for as long as it takes. When a friend logs in and is owed 35 chunks, your ding reaches the others after 61 s on average instead of 56 s, and the friend logging in has their reply after 41 s instead of 68 s. Short messages still go first.
- Replacing waiting messages matters when your own records overlap: in a boss kill with a ding and a reaction, 132 chunks become 87. When nothing is waiting it does nothing.
- Outside an instance almost nothing changes: DOING already went first there.
- If ChatThrottleLib never calls back for a chunk, nothing else goes. The link stops waiting after 30 s, counts that chunk as gone and moves on, as Core's in-flight window already does (`code-structure.md`, Sync).
- The link port changes: `send` also says which kind of message it is (own DATA, DOING, WHERE, DIGEST, or a reply), so the link can put short ones first and replace a waiting one. Core still decides what to send and when. No protocol change.
- `progress(name, true)` is never called for a replaced message. Core's 30 s in-flight fallback covers it, and the newer message carries a newer version anyway.
- This supersedes ADR 0007's outbox (one chunk at a time per peer, one-chunk messages at once). Its framing stands.
