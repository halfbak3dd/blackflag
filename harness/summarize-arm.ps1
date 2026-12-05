# Summarize the last N seconds of a victory log: frame rate, frame times,
# texture queue, and frame generation. Raw evidence only; changes nothing.
#
#   .\scripts\summarize-arm.ps1
#   .\scripts\summarize-arm.ps1 -LogPath "$env:LOCALAPPDATA\victory\logs\foxhound-....log" -Seconds 60
param(
    [string]$LogPath = '',
    [int]$Seconds = 60
)

$ErrorActionPreference = 'Stop'

if (-not $LogPath) {
    $LogPath = (Get-ChildItem "$env:LOCALAPPDATA\victory\logs" -Filter *.log -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if (-not $LogPath -or -not (Test-Path -LiteralPath $LogPath)) {
    throw 'no victory log'
}

function Get-Ts([string]$line) {
    $t = $line -replace '\x1b\[[0-9;]*m', ''
    if ($t -match '(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d+Z)') {
        return [datetimeoffset]::Parse($Matches[1]).UtcDateTime
    }
    return $null
}

$fpsLines = Select-String -Path $LogPath -Pattern '\d+\.\d+ fps, [\d.]+ ms/frame' | Select-Object -Last 800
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

$s = $win.fps | Measure-Object -Average -Minimum -Maximum
$m = $win.ms | Measure-Object -Average -Minimum -Maximum
$d = $win.draws | Measure-Object -Average -Minimum -Maximum

'{0}: last {1} s ({2} -> {3}, {4} fps lines)' -f `
    (Split-Path $LogPath -Leaf), $Seconds, $win[0].ts.ToString('HH:mm:ss'), $last.ToString('HH:mm:ss'), $win.Count
'FPS     avg {0:N1}  min {1:N1}  max {2:N1}' -f $s.Average, $s.Minimum, $s.Maximum
'MS      avg {0:N1}  min {1:N1}  max {2:N1}' -f $m.Average, $m.Minimum, $m.Maximum
if ($d.Count) {
    'DRAWS   avg {0:N0}  min {1}  max {2}' -f $d.Average, $d.Minimum, $d.Maximum
}

$ftLines = Select-String -Path $LogPath -Pattern 'frame times:' | Select-Object -Last 800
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
    Select-String -Path $LogPath -Pattern $pattern | Select-Object -Last 1 | ForEach-Object {
        $_.Line -replace '\x1b\[[0-9;]*m', ''
    }
}

'QUEUE   ' + (Last-Line 'textures picked by index, the queue: .*waiting for their memory')
'ROOM    ' + (Last-Line 'the texture queue.s room:')
'NEUTRAL ' + (Last-Line 'neutral texture in the place of one not there')
'FG      ' + (Last-Line 'FSR 3 frame generation: \d+ presents with it on')

$crash = Select-String -Path $LogPath -Pattern 'first-chance exception|unhandled exception|write 0x[0-9a-fA-F]+: read-only' | Select-Object -Last 3
if ($crash) {
    'CRASH'
    $crash | ForEach-Object { $_.Line -replace '\x1b\[[0-9;]*m', '' }
}
