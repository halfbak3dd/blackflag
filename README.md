# blackflag

A community-enhanced compatibility layer for an Xbox Series title, built on
**larp** (GPL-3.0-or-later). The base is larp's memory architecture
(heapfeed / sparse tiled resources / pooled placed textures / disk-backed PSO),
`series-x` 4K, hardware ray tracing, FSR / DLSS / DittoSR, and the shader
replacements. The delta over larp is the test harness and the A/B methodology;
optional SSAO/4K only where larp's own path does not cover.

No game files or assets are included. Bring your own copy. Not affiliated with
or endorsed by the game's developer or publisher.

GPL-3.0-or-later. Credits: VIctory (Marvisak), Darner, and larp
(gamingwithhomie).

The v3 guard/write-watch work is **not** part of this base: larp's heapfeed /
sparse / texheap memory model is different, and the >64-view alias crash is a
v3-only path. The delta here is the harness, not a second memory backend.
