---
"bff": patch
---

Internal: a dev-only `/bffdev mem` profiler that reports which functions allocate the most memory, in a window you can copy from. The bug report window is now built by a shared `Skin.copyWindow`, which the profiler uses too. Nothing players see changes.
