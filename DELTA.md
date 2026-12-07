# Delta over larp

Base: upstream larp `v1.2.4-amd` (`15c6efc`), branch `merge-1.2.4`, plus the
v0.3.1 reserved-worker fix.

## Ported

- **One worker reserved for draw requests** during play in
  `crates/larp-gpu/src/pipeline/make.rs`. Requested pipelines already bypass the
  background cap, but with four low-preload workers all making background
  pipelines a first draw waited 1,048 ms (a 1,078 ms present). Worker 0 now
  takes only requested work in play; every worker still prewarms at the menu.
  Requested pushes wake all workers. Cache: NONE.
- **Per-frame background pipeline cap** in
  `crates/larp-gpu/src/pipeline/make.rs`. Default 8 background pops per frame
  in play; `LARP_PIPELINES_PER_FRAME=0` uncaps it. Draw-requested pipelines
  bypass the cap, the menu prewarm stays uncapped, and a 100 ms frame gap
  reopens it for loading/transitions. This is the community hitch-reduction
  change.
- **Two-press Quit** in the new look and the classic panel. It skips the
  title's suspend/save routines (`end_title_quit`) and only flushes the
  layer's pipeline cache before exiting. Window close and `XLaunchNewGame`
  keep the upstream 1 s suspend path.
- **Package and harness**: `blackflag-full.zip` release asset, install docs,
  launcher defaults for pad prompts/no map mouse/borderless, and the
  `harness/` A/B summarizer.

## Not ported / dropped

- Deferred draw replay (`LARP_DEFER_REPLAY`) and the write-combined heap keep
  (`LARP_WC_KEEP`): not part of this base.
- Broad force-keep and the old visual/transmission shader-replacement folders:
  superseded by upstream v1.2.4-amd's translator and shader replacements.
- SSAO/non-RT lighting work: still a separate project; not claimed here.

## Rules

- GPL-3.0-or-later; keep the source and credits.
- No game files, compiled shaders from the title, saves, logs or caches in git.
  The release zip is a GitHub Release asset, never a repository blob.
- One change per run for hardware testing; no cache resets.
- The six indoor RT/VBuffer warnings are a known upstream limitation, not a
  regression fixed by this delta.
