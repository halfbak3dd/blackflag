# Summarize the last N seconds of a log: frame rate, frame times, percentiles,
# preparing/copies/copy-back, and VRAM. Raw evidence only; changes nothing.
#
# Supports two log formats, auto-detected:
#   v3 (Victory):   "X fps, Y ms/frame" and "frame times: median ... p95 ... p99"
#   larp:           "X fps, Y ms/frame (Z ms preparing: copies A ms B MB; C ms
#                   on the GPU; D ms copying back E MB), F draws/frame; dropped
#                   per frame: G without a host pipeline (H being made), I
#                   indirect executions"
#                   plus "times between presents over N frames: ... 95th
#                   percentile ..., 99th ..., longest ..."
#
#   .\scripts\summarize-arm.ps1
#   .\scripts\summarize-arm.ps1 -LogPath "...\play.log" -Seconds 60 -Arm "4K-FSR-balanced"
#   .\scripts\summarize-arm.ps1 -LogPath "...\play.log" -Seconds 60 -Check
param(
    [string]$LogPath = '',
    [int]$Seconds = 60,
    [string]$Arm = '',
    [switch]$Check
)

$ErrorActionPreference = 'Stop'

if (-not $LogPath) {
    $candidates = @(
        "$env:LOCALAPPDATA\victory\logs",
        "C:\comp layer projects\larp-amd\Larp\logs"
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) {
            $f = Get-ChildItem $c -Filter *.log -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($f) { $LogPath = $f.FullName; break }
        }
    }
}
if (-not $LogPath -or -not (Test-Path -LiteralPath $LogPath)) {
    throw 'no log found; pass -LogPath'
}

function Get-Ts([string]$line) {
    $t = $line -replace '\x1b\[[0-9;]*m', ''
    if ($t -match '(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d+Z)') {
        return [datetimeoffset]::Parse($Matches[1]).UtcDateTime
    }
    return $null
}

if ($Check) {
    Write-Host 'Dedicated GPU memory by process (over 200 MB):' -ForegroundColor Cyan
    try {
        Get-Counter '\GPU Process Memory(*)\Dedicated Usage' -ErrorAction Stop |
            Select-Object -ExpandProperty CounterSamples |
            Where-Object { $_.CookedValue -gt 200MB } |
            Sort-Object CookedValue -Descending |
            ForEach-Object {
                $pidText = ($_.InstanceName -split '_')[1]
                $name = if ($pidText) {
                    (Get-Process -Id $pidText -ErrorAction SilentlyContinue).ProcessName
                } else { '?' }
                '{0,8:N0} MB  pid={1} {2}' -f ($_.CookedValue / 1MB), $pidText, $name
            }
    } catch {
        Write-Host "GPU counter unavailable: $($_.Exception.Message)"
    }
    Write-Host ''
}

# Detect format: larp has "preparing:" in a frame line anywhere in the log.
$isLarp = $false
$probe = Select-String -Path $LogPath -Pattern 'ms/frame\s*\(' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($probe) {
    $pt = $probe.Line -replace '\x1b\[[0-9;]*m', ''
    if ($pt -match 'preparing:') { $isLarp = $true }
}
# Fall back: if no v3 fps lines at all, treat as larp.
if (-not $isLarp) {
    $v3probe = Select-String -Path $LogPath -Pattern '\d+\.\d+ fps, [\d.]+ ms/frame' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $v3probe) { $isLarp = $true }
}

# ---- larp format ----
if ($isLarp) {
    $frameLines = Select-String -Path $LogPath -Pattern '[\d.]+\s+fps,\s+[\d.]+\s+ms/frame\s*\(' -ErrorAction SilentlyContinue
    $frames = foreach ($l in $frameLines) {
        $ts = Get-Ts $l.Line
        $t = $l.Line -replace '\x1b\[[0-9;]*m', ''
        if (-not $ts) { continue }
        if ($t -match '([\d.]+)\s+fps,\s+([\d.]+)\s+ms/frame\s+\(([\d.]+)\s+ms preparing:\s+copies\s+([\d.]+)\s+ms\s+([\d.]+)\s+MB;\s+([\d.]+)\s+ms\s+on the GPU;\s+([\d.]+)\s+ms copying back\s+([\d.]+)\s+MB\),\s+([\d.]+)\s+draws/frame') {
            [pscustomobject]@{
                ts       = $ts
                fps      = [double]$Matches[1]
                ms       = [double]$Matches[2]
                prep     = [double]$Matches[3]
                copyMs   = [double]$Matches[4]
                copyMB   = [double]$Matches[5]
                gpuMs    = [double]$Matches[6]
                backMs   = [double]$Matches[7]
                backMB   = [double]$Matches[8]
                draws    = [double]$Matches[9]
            }
        }
    }
    if (-not $frames) { throw 'no larp frame-rate lines in the log' }

    $last = ($frames | Select-Object -Last 1).ts
    $win = @($frames | Where-Object { $_.ts -ge $last.AddSeconds(-$Seconds) })
    if (-not $win) { throw "no frame-rate lines in the last $Seconds s" }

    if ($Arm) { "ARM     $Arm" }
    '{0}: last {1} s ({2} -> {3}, {4} frame lines)  [larp]' -f `
        (Split-Path $LogPath -Leaf), $Seconds, $win[0].ts.ToString('HH:mm:ss'), $last.ToString('HH:mm:ss'), $win.Count
    $f = $win.fps | Measure-Object -Average -Minimum -Maximum
    $m = $win.ms  | Measure-Object -Average -Minimum -Maximum
    'FPS     avg {0:N1}  min {1:N1}  max {2:N1}' -f $f.Average, $f.Minimum, $f.Maximum
    'MS      avg {0:N1}  min {1:N1}  max {2:N1}' -f $m.Average, $m.Minimum, $m.Maximum
    $p = $win.prep   | Measure-Object -Average -Maximum
    $c = $win.copyMs | Measure-Object -Average -Maximum
    $g = $win.gpuMs  | Measure-Object -Average -Maximum
    $b = $win.backMs | Measure-Object -Average -Maximum
    $cm = $win.copyMB | Measure-Object -Average -Maximum
    $bm = $win.backMB | Measure-Object -Average -Maximum
    'PREP    avg {0:N1}  (worst {1:N1})' -f $p.Average, $p.Maximum
    'COPIES  ms avg {0:N1} (worst {1:N1})  MB avg {2:N1} (worst {3:N1})' -f $c.Average, $c.Maximum, $cm.Average, $cm.Maximum
    'GPU     avg {0:N1}  (worst {1:N1})' -f $g.Average, $g.Maximum
    'COPYBACK ms avg {0:N1} (worst {1:N1})  MB avg {2:N1} (worst {3:N1})' -f $b.Average, $b.Maximum, $bm.Average, $bm.Maximum
    $d = $win.draws | Measure-Object -Average -Minimum -Maximum
    if ($d.Count) { 'DRAWS   avg {0:N0}  min {1}  max {2}' -f $d.Average, $d.Minimum, $d.Maximum }

    # Per-report percentiles (over the window's per-report ms) — labeled as such.
    $sorted = $win.ms | Sort-Object
    $n = $sorted.Count
    if ($n -ge 2) {
        $p95i = [Math]::Ceiling(0.95 * $n) - 1
        $p99i = [Math]::Ceiling(0.99 * $n) - 1
        if ($p95i -lt 0) { $p95i = 0 }
        if ($p99i -lt 0) { $p99i = 0 }
        if ($p95i -ge $n) { $p95i = $n - 1 }
        if ($p99i -ge $n) { $p99i = $n - 1 }
        'PCTL(report) p95 {0:N1}  p99 {1:N1}  (n={2})' -f $sorted[$p95i], $sorted[$p99i], $n
    }

    # True window percentiles from larp's own line.
    $pctLine = Select-String -Path $LogPath -Pattern 'times between presents over' -ErrorAction SilentlyContinue | Select-Object -Last 1
    if ($pctLine) {
        $pt = $pctLine.Line -replace '\x1b\[[0-9;]*m', ''
        if ($pt -match '95th percentile ([\d.]+), 99th ([\d.]+), longest ([\d.]+)') {
            'PCTL(window) p95 {0}  p99 {1}  longest {2}' -f $Matches[1], $Matches[2], $Matches[3]
        }
    }

    # Larp's own lines (v3-only strings don't exist here).
    function Last-Line([string]$pattern) {
        $l = Select-String -Path $LogPath -Pattern $pattern -ErrorAction SilentlyContinue | Select-Object -Last 1
        if ($l) { ($l.Line -replace '\x1b\[[0-9;]*m', '') } else { $null }
    }
    $cm = Last-Line 'card memory: budget'
    if ($cm) { 'CARDMEM ' + $cm }
    $cm2 = Last-Line 'card memory: streamed textures'
    if ($cm2) { 'CARDMEM ' + $cm2 }

    $crash = Select-String -Path $LogPath -Pattern 'first-chance exception|unhandled exception|write 0x[0-9a-fA-F]+: read-only|host GPU failure|device removed|page fault' -ErrorAction SilentlyContinue | Select-Object -Last 3
    if ($crash) {
        'CRASH'
        $crash | ForEach-Object { $_.Line -replace '\x1b\[[0-9;]*m', '' }
    }
    return
}

# ---- v3 format ----
$fpsLines = Select-String -Path $LogPath -Pattern '\d+\.\d+ fps, [\d.]+ ms/frame' -ErrorAction SilentlyContinue | Select-Object -Last 800
$fps = foreach ($l in $fpsLines) {
    $ts = Get-Ts $l.Line
    $t = $l.Line -replace '\x1b\[[0-9;]*m', ''
    if ($ts -and $t -match '([\d.]+) fps, ([\d.]+) ms/frame') {
        [pscustomobject]@{
            ts = $ts
            fps = [double]$Matches[1]
            ms = [double]$Matches[2]
            draws = if ($t -match '(\d+) draws/frame') { [int]$Matches[1] } else { $null }
        }
    }
}
if (-not $fps) { throw 'no frame-rate lines in the log' }

$last = ($fps | Select-Object -Last 1).ts
$win = @($fps | Where-Object { $_.ts -ge $last.AddSeconds(-$Seconds) })
if (-not $win) { throw "no frame-rate lines in the last $Seconds s" }

if ($Arm) { "ARM     $Arm" }
'{0}: last {1} s ({2} -> {3}, {4} fps lines)' -f `
    (Split-Path $LogPath -Leaf), $Seconds, $win[0].ts.ToString('HH:mm:ss'), $last.ToString('HH:mm:ss'), $win.Count
$s = $win.fps | Measure-Object -Average -Minimum -Maximum
$m = $win.ms | Measure-Object -Average -Minimum -Maximum
'FPS     avg {0:N1}  min {1:N1}  max {2:N1}' -f $s.Average, $s.Minimum, $s.Maximum
'MS      avg {0:N1}  min {1:N1}  max {2:N1}' -f $m.Average, $m.Minimum, $m.Maximum
$d = $win.draws | Measure-Object -Average -Minimum -Maximum
if ($d.Count) {
    'DRAWS   avg {0:N0}  min {1}  max {2}' -f $d.Average, $d.Minimum, $d.Maximum
}

$ftLines = Select-String -Path $LogPath -Pattern 'frame times:' -ErrorAction SilentlyContinue | Select-Object -Last 800
$ft = foreach ($l in $ftLines) {
    $ts = Get-Ts $l.Line
    $t = $l.Line -replace '\x1b\[[0-9;]*m', ''
    if ($ts -and $t -match 'median ([\d.]+) ms, p95 ([\d.]+), p99 ([\d.]+)') {
        [pscustomobject]@{
            ts = $ts
            med = [double]$Matches[1]
            p95 = [double]$Matches[2]
            p99 = [double]$Matches[3]
        }
    }
}
$ftw = @($ft | Where-Object { $_.ts -ge $last.AddSeconds(-$Seconds) })
if ($ftw) {
    $fmed = $ftw.med | Measure-Object -Average
    $f95 = $ftw.p95 | Measure-Object -Average -Maximum
    $f99 = $ftw.p99 | Measure-Object -Average -Maximum
    'FRAME   med {0:N1}  p95 {1:N1} (worst {2:N1})  p99 {3:N1} (worst {4:N1})  n={5}' -f `
        $fmed.Average, $f95.Average, $f95.Maximum, $f99.Average, $f99.Maximum, $ftw.Count
}

function Last-Line([string]$pattern) {
    $l = Select-String -Path $LogPath -Pattern $pattern -ErrorAction SilentlyContinue | Select-Object -Last 1
    if ($l) { ($l.Line -replace '\x1b\[[0-9;]*m', '') } else { $null }
}

$q = Last-Line 'textures picked by index, the queue: .*waiting for their memory'
if ($q) { 'QUEUE   ' + $q }
$r = Last-Line 'the texture queue.s room:'
if ($r) { 'ROOM    ' + $r }
$n = Last-Line 'neutral texture in the place of one not there'
if ($n) { 'NEUTRAL ' + $n }
$fg = Last-Line 'FSR 3 frame generation: \d+ presents with it on'
if ($fg) { 'FG      ' + $fg }

$crash = Select-String -Path $LogPath -Pattern 'first-chance exception|unhandled exception|write 0x[0-9a-fA-F]+: read-only|host GPU failure|device removed|page fault' -ErrorAction SilentlyContinue | Select-Object -Last 3
if ($crash) {
    'CRASH'
    $crash | ForEach-Object { $_.Line -replace '\x1b\[[0-9;]*m', '' }
}
