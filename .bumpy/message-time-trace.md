---
bff: patch
---

Internal: the sync trace times whole messages to each peer on a real clock

When a message of several chunks has all gone to a peer and that took 1 s or more, the trace says how long, counted from its first chunk. Chunk waits now use `GetTimePreciseSec()`, since `GetTime()` jumps after a hitch. `/bff report` shows the slowest message this session in place of the longest chunk wait.
