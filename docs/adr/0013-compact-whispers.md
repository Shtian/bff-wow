---
status: accepted
---

# Compact whispers between updated friends

Protocol 2 compresses each complete message independently. A one-field change resends the player's whole record, including the quest log and Play times. Raising the DEFLATE level cannot remove data repeated across separate messages. BFF now uses the last published record as a compression dictionary and sends smaller representations of the other three messages. Gossip keeps its send intervals, ownership rules and version checks.

## Compatibility

BFF 3 stops accepting protocol 1, ending the one-way compatibility from ADR 0007. BFF 2 and 3 can still exchange full messages in both directions. The [communication modules](../design/communication.md) register the prefix directly and use ChatThrottleLib v32 for sending. No AceComm code is loaded.

## Choosing a format

The DIGEST on link up is a full protocol 2 message. Subsequent regular DIGESTs advertise protocol 3 in an optional `v` field. A full message associates a whisper sender's bare Character name with its Member id for this Crew session. After sending a full message to a known name, BFF can use compact whispers when that peer advertises support and lists the published own version, or leaves it out of a partial list. A matching compact DIGEST also establishes support. A fresh full DIGEST without the capability resets the sender's eligibility. Going down or changing Character resets outgoing compression. A departure forgets the address. A compact whisper from outside the known peers carries no Member id, so it is never trusted by itself. If a known Member has a Character of the sender's full name, BFF whispers them a full DIGEST with only its own version, and they are trusted once a full message comes back.

Core picks the eligible peers for each broadcast. The link sends them one direct whisper and generates the full message once if anyone else needs it. Protocol 2 peers keep receiving framed messages, including replies, catch-up records, departures and updates too large to fit a single compact whisper. A compact DATA or DIGEST needs the preceding DATA to have finished to that peer, since a short message could overtake it or replace it in the outbox. No delivery depends on a queued partial record.

## Wire format

One ASCII tag precedes a body escaped with LibDeflate's addon-channel encoding. The whole whisper fits in 255 bytes, contains no NUL and starts with a printable tag. Integers are big-endian.

| Tag | Representation |
| --- | --- |
| D | Zlib stream of the complete, stably serialized own record with the last 32 KiB of the previous serialized record as the preset dictionary. The receiver rebuilds the dictionary from the record it holds and restores the fixed two-byte zlib header (`78 BB`). The dictionary and output checksums travel on the wire. A different header falls back to protocol 2. The record id must match the sender before the normal merge. |
| G | A rotating one-byte salt and 32-bit FNV-1a of the salt and stably serialized map of **all published versions**, including removed Members. Even with more than ten Members a match checks the entire Crew. Changing the salt each round reduces the risk of a persistent hash collision. |
| W | Four bytes of server time, two each for map id and the existing four-decimal coordinates, and the four-byte FNV-1a hash of the Character GUID. Only a unique match among that Member's Characters can move the pin. |
| A | Four bytes of server time, then activity and form codes offset by 32 to avoid escaping 0 and 1. Zero before the offset means absent. The form byte includes the quest flag in bit 3. The lists in `Core/Compact.lua` define the codes. Preserve their order. Unknown states and out-of-range timestamps use full messages. |

A missing sender mapping, a version mismatch or an unusable dictionary triggers a full per-peer DIGEST through the existing resync timer. A crossing transfer gets time to finish. A pending ask and a resync to the same friend share one message. Recovery uses the normal rotating version lists and self-contained DATA replies. Hashes are comparison shortcuts, never evidence for accepting a new record. A lost or reordered update can require another round, especially under the one-minute limit on retries. Nothing new is saved.

## Measurement

Run `BFF_TRAFFIC=1 scripts/check.sh tests/traffic_spec.lua`. The test compares full protocol 2 messages and compact sends with the same virtual clock, throttle and outbox. It totals actual chunks sent to every peer, including headers and escaping. The throttle estimate adds the simulator's 40 bytes per whisper. It does not measure server delivery time.

CI exercises Crews of 2, 4, 6 and 14. Each steady run starts after two minutes of sync, plays for ten minutes and allows another 12 seconds on both sides for the slowest full update to drain. The grinding Member earns XP every five seconds, levels every two minutes and changes zone every three minutes. The active run adds movement, changes of activity, 24 quests and two professions. The tests check the final roster, level, XP and zone and require at least a tenfold reduction in framed bytes in all 12 steady runs. Cold login has its own check because first contact needs full records.

The table compares the original code at `0f4dd877` against the new code with the same workload. The original FakeNet had one extra measurement field to record the outgoing chunk. The repeatable control in the test suite uses the current full encoder, so its numbers can differ slightly from the archived baseline because serialization now sorts keys. The order of simultaneous replies can also affect the totals.

| Members | Workload | Original bytes | Compact bytes | Byte ratio | Whispers, original → compact | Ratio with overhead |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 6 | Login | 32,247 | 29,388 | 1.10× | 217 → 216 | 1.08× |
| 2 | Idle | 3,211 | 258 | 12.45× | 33 → 27 | 3.39× |
| 2 | Grinding | 5,095 | 491 | 10.38× | 47 → 34 | 3.77× |
| 2 | Active | 16,592 | 1,610 | 10.31× | 133 → 107 | 3.72× |
| 4 | Idle | 21,066 | 1,512 | 13.93× | 192 → 156 | 3.71× |
| 4 | Grinding | 27,147 | 2,229 | 12.18× | 237 → 180 | 3.88× |
| 4 | Active | 68,100 | 5,652 | 12.05× | 513 → 399 | 4.10× |
| 6 | Idle | 59,610 | 3,840 | 15.52× | 490 → 400 | 3.99× |
| 6 | Grinding | 69,305 | 5,005 | 13.85× | 560 → 435 | 4.09× |
| 6 | Active | 137,400 | 9,285 | 14.80× | 945 → 695 | 4.72× |
| 14 | Idle | 441,727 | 27,257 | 16.21× | 2,951 → 2,392 | 4.55× |
| 14 | Grinding | 469,768 | 30,286 | 15.51× | 3,133 → 2,483 | 4.59× |
| 14 | Active | 738,208 | 35,692 | 20.68× | 4,087 → 2,756 | 6.18× |
