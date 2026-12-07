# blackflag

A community-enhanced compatibility layer for an Xbox Series title, built on
**larp** (GPL-3.0-or-later). The base is larp's memory architecture
(heapfeed / sparse tiled resources / pooled placed textures / disk-backed PSO),
`series-x` 4K, hardware ray tracing, FSR / DLSS / DittoSR, and the shader
replacements. The delta over larp is the test harness and the A/B methodology;
optional SSAO/4K only where larp's own path does not cover.

No game files or assets are included. Bring your own copy. Not affiliated with
or endorsed by the game's developer or publisher.

## Download & install (full build)

**Release:** [v0.2.0-full](https://github.com/halfbak3dd/blackflag/releases/tag/v0.2.0-full)

The release zip is self-contained: **you only need your own game dump**
(`game_scarlett_master.exe` + RPF files). Everything else — the Enhanced
`larp.exe`, D3D12/DLSS/FSR loaders, shader replacements, launchers, harness,
and docs — is in the zip.

1. Download `blackflag-full.zip` from the release and extract it (e.g.
   `C:\Larp`).
2. Put your game dump in a folder (e.g. `I:\GTA6\ROGUE`).
3. Run `configure.cmd`, point it to that folder.
4. (Optional) copy `settings-recommended.ini` over
   `data\<titleid>\settings.ini` for the RX 9060 XT 16 GB tuning.
5. Run `series-x.cmd` (4K) or `series-s.cmd` (1080p).

The source is this repository (GPL-3.0-or-later). The release is the compiled
runtime; game assets never ship.

GPL-3.0-or-later. Credits: VIctory (Marvisak), Darner, and larp
(gamingwithhomie).

The v3 guard/write-watch work is **not** part of this base: larp's heapfeed /
sparse / texheap memory model is different, and the >64-view alias crash is a
v3-only path. The delta here is the harness, not a second memory backend.

## What's been added / fixed

### Pipeline TDR fix (RX 9060 XT)
- **make.rs per-frame cap** (`Queue::pop`): limits pipeline creation to N per
  frame (default 8, configurable via `LARP_PIPELINES_PER_FRAME`) to prevent
  GPU TDRs during world loading. Uncapped at menu for speed.
- **Deferred replay (D)**: draws/dispatches with unmade pipelines are recorded
  and replayed later instead of blocking the title thread. No visual loss
  (skips if target/bindings can't be proven identical). Opt-in via
  `LARP_DEFER_REPLAY=1`.
- **WC (write-combined) heap keep**: `LARP_WC_KEEP=1` skips decommit of freed
  pages. Opt-in, default off.

### SSAO (non-RT ambient occlusion)
- Route A candidate: `CS_ScreenProbes_TemporalResolve` (6 permutations).
- Interface: light = table 1 / entry 25, depth = table 0 / entry 86.
- Wrapper design: v3 `raise`/`seen` 12-tap depth crease (GPL, from
  `victory-gpu/src/shader_sources.rs`), opt-in via `LARP_SHADER_REPLACE`.
- TDR trigger identified: `PS_OctaOrtho_e9795e82_Wrapped` (reflection probe).
  Isolation data on private branch `ssao-resolve-data`.

### Harness
- `summarize-arm.ps1`: supports v3 and larp log formats, window percentiles,
  preparing/copies/copy-back breakdown, `-Arm` label, `-Check` (GPU memory).
- `set-title-settings.ps1`: one-key settings apply/restore with backup.

### 4K experience
- `series-x` (3840x2160) + FSR balanced + frame gen 2x.
- Borderless fullscreen (`LARP_DISPLAY_MODE=borderless`).
- DRED diagnostics (`LARP_D3D12_DRED=1`).
- See `docs/4k-experience.md` and `templates/`.
