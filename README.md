# blackflag

A community build of **larp** (GPL-3.0-or-later) for an Xbox Series title on
Windows, focused on the RX 9060 XT 16 GB. This release rebases the project on
upstream **v1.2.4-amd** and adds two focused changes: smoother background
pipeline creation and a Quit that does not wait on the title's save-on-exit.

No game files or assets are included. Bring your own copy. Not affiliated with
or endorsed by the game's developer or publisher.

## Download & install (v0.3.2-full)

Release: https://github.com/halfbak3dd/blackflag/releases/tag/v0.3.2-full

The release zip is self-contained: you only need your own game dump
(`game_scarlett_master.exe` + its RPF files). The zip contains the Enhanced
`larp.exe`, D3D12/FSR runtimes, larp's shader replacements, launchers and docs.
The NVIDIA DLSS runtime is intentionally not bundled; this is an AMD build.

1. Download `blackflag-full.zip` from the release and extract it
   (for example `C:\Larp`).
2. Put your game dump in a folder (for example `I:\GTA6\ROGUE`).
3. Run `configure.cmd` once and point it to that folder.
4. Run `series-x.cmd` (4K) or `series-s.cmd` (1080p).
5. Optional: tune F10. The package starts at 60 fps, stream budget 6000 MB,
   borderless output, controller prompts and no mouse on the map.

The first start builds the shader cache. It can take 30-60 minutes; let it
finish once. Later starts reuse the cache.

## What is in this build

- **Upstream v1.2.4-amd base** (`15c6efc`): the AMD/water/transmission and
  12-byte null-view fixes from upstream, including correct underwater
  rendering and 0 dropped pipelines per frame on the matched baseline.
- **Background pipeline cap** (`crates/larp-gpu/src/pipeline/make.rs`): at most
  8 background pipelines start per frame during play (default; `0` uncapped
  through `LARP_PIPELINES_PER_FRAME`). Draw-requested pipelines always bypass
  the cap, the menu prewarm is uncapped, and a 100 ms frame gap reopens it so
  long loads still drain. One base worker also stays free for draw-requested
  pipelines during play; this fixes a measured 1,048 ms first-draw wait while
  all low-preload workers were busy on background makes. All workers still
  prewarm at the menu. This is the hitch-reduction change; it is not an fps
  guarantee.
- **Streamed zlib fix** (`crates/larp-hle/src/modules/dstorage.rs`): blocks
  that inflate to exactly their destination size no longer fail with
  `0x8007000d`. That failure caused a measured 1.05 s stall and a climbing
  mip-handle warning on the official control.
- **Cap diagnostics**: once a second at debug, the layer logs cap frame/pops,
  denied background pops, and frame/stall resets for stutter runs.
- **Save-free Quit**: the menu's Quit row needs two presses and skips the
  title's suspend/save routines. It releases input, flushes the layer's
  pipeline cache (bounded writer wait) and exits. Window close/Alt+F4 keeps
  the normal 1 s suspend path.
- **Controller-first defaults**: pad prompts, no mouse on the map, borderless
  output. The release bundles SDL3.dll so DualShock 4/DualSense pads are seen
  by SDL when XInput cannot see them; connect the pad before launching so the
  prompt style is chosen for it. Change settings in `bin\launch.ps1` or F10.

## Reporting problems

For a crash, hang, TDR or a 1 fps drop, use `series-x-diag.cmd` or
`series-s-diag.cmd`. They run `bin\larp-diag.exe`, built with the diagnostics
feature, with DRED crash packets, a 5 s stall dump and pipeline/RT debug logs.
Same save/settings/cache as the normal run; it is slower, so do not use it for
normal play.

After reproducing, run `bin\larp.exe zip-logs`; the ZIP appears in
`logs\larp-logs-<stamp>.zip`. Attach it to a GitHub issue with your GPU and
driver, CPU/memory, series-x or series-s, and what happened. The ZIP contains
logs, settings and any DRED data, never the game.

## Known issues

- **Indoor RT/VBuffer lighting is not fixed.** The same six RT warnings as
  upstream v1.2.4-amd remain; coffee cups/cupboards and some reflections can
  be lit incorrectly with RT off. This release does not claim to fix them. In
  a denser area a seventh program (`caf96a3229145fa6`) also logged the
  missing-console-structures warning; it is not yet tied to a visible problem.
- This is a community test build. Frame pacing and water have been checked on
  one RX 9060 XT; wider hardware reports are the point of this release.
- No HDR10, frame-generation or upscaler guarantee is added beyond upstream.

## Build from source

The source is this repository (GPL-3.0-or-later). Windows, Rust toolchain from
`rust-toolchain.toml`:

    cargo build --release -p larp

A release should stamp the window/log build name:

    set LARP_BUILD=blackflag v0.3.2
    cargo build --release -p larp

The binary is `target\release\larp.exe`. Put it beside the launcher's `bin`
folder and keep the upstream `D3D12`, `fsr` and `shader-replace` folders.

## Credits and licence

GPL-3.0-or-later. larp by gamingwithhomie and contributors; blackflag packaging
and testing by the community. Upstream: https://github.com/larpcity/larp

Game assets never ship. Do not redistribute the game dump.
