# 4K Playable Experience (FSR, 16 fps floor)

> **Scope:** this document describes a *playable* 4K configuration for the
> Enhanced `larp.exe` runtime. It is a template; tune to your hardware and
> treat game runs, captures, and visual judgments as user gates.

## 1. Prerequisites

- Complete `docs/setup-and-quickstart.md` first (game folder, `configure.cmd`,
  NVIDIA shader heap fix where applicable).
- A GPU that can hold the 4K render targets; the AMD RX 9060 XT (16 GB) is the
  reference card for these notes. VRAM reported by `Win32_VideoController` wraps
  above 4 GB — use the registry `HardwareInformation.qwMemorySize` for the real
  value.
- Start from a **clean cache**: delete `Larp\cache\` if it was used by an older
  build or looks oversized (80k+ pipelines). It regenerates on first launch.

## 2. Launch configuration

Use `templates/launch.ps1` (or apply these to your own `Larp\bin\launch.ps1`):

```powershell
$env:LARP_DISPLAY_MODE  = 'borderless'   # borderless fullscreen at startup
$env:LARP_D3D12_DRED    = '1'            # DRED breadcrumbs on TDR (diagnostic)
$env:LARP_FRAME_RATE     = '60'           # 60 fps cap
$env:LARP_STREAM_BUDGET  = 'default'      # 6236 MB; lower only if VRAM thrashes
```

- Borderless fullscreen avoids the windowed-mode hitching; Alt+Enter also toggles
  it at runtime.
- F9 opens the performance overlay (fps, frame pacing, VRAM, texture queue).
- F10 opens settings; F7 toggles first-person.

## 3. `options.ini`

```ini
frame_rate = 60
stream_budget = default
```

Lower `stream_budget` only on cards below 8 GB. On 16 GB, `default` is correct.

## 4. Title settings (`data\<titleid>\settings.ini`)

Recommended starting point for a playable 4K (RT on, lowered quality to avoid
TDRs on the RX 9060 XT):

```ini
rt_directional_shadows = low
rt_local_shadows = low
rt_lod_light_shadows = off
rt_dynamic_shadows = off
bvh_quality = low
graphics_quality_preset = default
```

For a true RT-off baseline, disable ray tracing in the in-game graphics menu
(F10) or set `graphics_quality_preset = 0`. RT is title-driven; there is no
`LARP_RT` switch.

## 5. Upscaler / frame generation

- In-game F10: enable FSR, mode **Balanced** (0.58), frame generation **2x**.
- Sharpening 0.5–0.7.
- The Enhanced binary's FSR 4 (on supported AMD cards) or FSR 3.1 is used
  automatically; DittoSR is optional (`bin\dittosr\`).

## 6. Measuring an arm

```powershell
.\harness\summarize-arm.ps1 -LogPath "Larp\logs\play.log" -Seconds 60 -Arm "4K-FSR-balanced"
.\harness\summarize-arm.ps1 -LogPath "Larp\logs\play.log" -Seconds 60 -Check
```

Target: **no sub-16 fps in heavy scenes**, p99 under ~75 ms, no texture
thrashing (QUEUE/ROOM lines stable). One change per arm, A/B against the same
vantage.

## 7. Known issues

- **TDR (`0x887A0006`)** on the RX 9060 XT with RT on; DRED breadcrumbs point
  at `PS_OctaOrtho_e9795e82_Wrapped`. RT-off baseline is the isolation step.
- **SSAO** is absent in larp; Route A candidate is
  `CS_ScreenProbes_TemporalResolve` (6 permutations, interface on the private
  `ssao-resolve-data` branch). Wrapper is opt-in via `bin\shader-replace\`,
  RT on.
- **Shader cache** grows large over many runs; delete `Larp\cache\` when it
  exceeds ~2 GB or after a version change.

## 8. Crash capture

On a TDR, `crashes.log` and `play.log` (with `LARP_D3D12_DRED=1`) contain the
breadcrumbs. Bundle with `larp.exe zip-logs`.
