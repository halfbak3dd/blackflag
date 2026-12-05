# Delta over larp

## Ported

- `harness/summarize-arm.ps1` — last-N-seconds frame/queue/VRAM/neutral summary.
- `harness/set-title-settings.ps1` — one-key settings apply/restore with backup.
- The fixed-vantage A/B method: same scene, one change, p95/p99, texture queue,
  VRAM, crash packet.

## Optional, only if larp does not cover it

- SSAO for interiors if the 156 larp shader replacements do not fix them.
- A 4K title-profile variant only if larp's `series-x` / FSR path lacks it.

## Not ported

- The v3 guard/write-watch >64-view/alias fix and the guard heap. larp uses
  heapfeed / sparse / texheap / PSO instead of page guards, comparison and
  mirroring; the v3 crash path does not exist in this base.
- The v3 backend rebuild. larp is the backend.

## Rules

- GPL-3.0-or-later; keep the source and credits.
- No game files, BCPack tables, title profiles, compiled shaders, saves or
  logs in the repo.
- Profile/config stays closed beta.
- Game runs, captures and visual judgments are user gates.
