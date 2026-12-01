---
bff: patch
---

Internal: friends no longer send a Member their own record after a reply carried a newer one

When a reply to a friend's DIGEST includes your own record, that version now counts as sent, so your DIGEST lists what friends can already hold. Before, while an own change waited to go out, your DIGEST kept listing the version before it, and friends who had the newer one from the reply sent your whole record back to you on every DIGEST.
