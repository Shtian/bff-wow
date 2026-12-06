---
"bff": patch
---

Internal: a dev-only `/bffdev mem` profiler that reports which functions allocate the most memory, in a window you can copy from. It starts each sample with a full collection, notices when the GC runs anyway, and leaves out calls a GC step landed in. The bug report window is now built by a shared `Skin.copyWindow`, which the profiler uses too. Nothing players see changes.
