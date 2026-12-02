---
bff: patch
---

Internal: the channel link decides what goes out next

The link keeps everything it hasn't sent in one outbox and hands ChatThrottleLib one chunk at a time: short messages first, long messages one friend at a time, and a newer own record, DOING, WHERE or DIGEST replacing a waiting one to the same friend. It moves on if ChatThrottleLib hasn't called back for 30 s. The trace says when a waiting message was replaced. See ADR 0012.
