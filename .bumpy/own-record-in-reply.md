---
bff: patch
---

Internal: friends no longer send a Member their own record back

A reply to a friend's DIGEST that would carry your own record while an own change waits to go out now sends own DATA to everyone instead. Before, the reply gave that friend a version your DIGEST didn't list yet, and friends holding it sent your whole record back to you on every DIGEST until your own send went.
