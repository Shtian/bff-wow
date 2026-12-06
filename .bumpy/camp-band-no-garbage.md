---
"bff": patch
---

Internal: the Camp band's animation, in the Pocket Camp and the BFF window, reuses its tables from frame to frame instead of building new ones six times a second, so BFF makes far less garbage while a Camp is shown.
