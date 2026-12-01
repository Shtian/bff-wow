---
bff: patch
---

Internal: a DIGEST that crosses a long DATA no longer makes friends send the record again

A record in a DATA counts as on its way to a friend until its last chunk to them has gone out, plus 2 s, instead of for 2 s after hand-over. The link tells Core through a `progress` callback on `send`. If the link never says it went, the window ends 30 s after hand-over, and a failed send ends it at once.
