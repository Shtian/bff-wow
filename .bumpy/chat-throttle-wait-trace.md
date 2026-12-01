---
bff: patch
---

Internal: the sync trace shows how long chunks wait in ChatThrottleLib

A whisper chunk's trace line now ends with how long it waited in ChatThrottleLib when that was 1 s or more, and `/bff report` shows the longest wait this session next to the link state.
