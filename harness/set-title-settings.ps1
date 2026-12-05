# Apply or restore one key in the title's settings.xml, with a timestamped
# backup. One key per run; the game must be closed for a change.
#
#   .\scripts\set-title-settings.ps1 -List
#   .\scripts\set-title-settings.ps1 -Key lodScale -Value 0.5
#   .\scripts\set-title-settings.ps1 -Key lodScale -Restore
#
# The default path is this PC's 4K test copy. Pass -SettingsPath for another.
param(
    [string]$Key = '',
    [string]$Value = '',
    [string]$SettingsPath = 'C:\comp layer projects\victory-fork-fps-30-60\vt-fork\data\7952987A\storage\settings\settings.xml',
    [switch]$List,
    [switch]$Restore
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $SettingsPath)) {
    throw "no settings file: $SettingsPath"
}

[xml]$xml = Get-Content -LiteralPath $SettingsPath

if ($List) {
    $xml.SelectNodes('//*[@value]') |
        Where-Object { $_.Name -match 'lodScale|texLod|maxTex|shadow|rtDynamic|directional|graphicsQuality|desiredFPS|fsr|vSync|frameRate' } |
        ForEach-Object { '{0} = {1}' -f $_.Name, $_.value }
    return
}

if (Get-Process victory -ErrorAction SilentlyContinue) {
    throw 'close the game first (it may rewrite settings on exit)'
}

if (-not $Key) { throw 'give -Key and -Value, or -List / -Restore' }
$dir = Split-Path -Parent $SettingsPath

if ($Restore) {
    $backup = Get-ChildItem -LiteralPath $dir -Filter ('settings-before-{0}-*.xml' -f $Key) -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $backup) { throw "no backup for $Key" }
    Copy-Item -LiteralPath $backup.FullName -Destination $SettingsPath -Force
    "restored $Key from $($backup.Name)"
    return
}

if (-not $Value) { throw 'give -Value with -Key' }
$node = $xml.SelectSingleNode("//$Key")
if (-not $node) { throw "key $Key not found" }

$old = $node.value
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupName = 'settings-before-{0}-{1}.xml' -f $Key, $stamp
$backupPath = Join-Path $dir $backupName
Copy-Item -LiteralPath $SettingsPath -Destination $backupPath

$node.value = [string]$Value
$xml.Save($SettingsPath)

'{0}: {1} -> {2}  (backup {3})' -f $Key, $old, $Value, $backupName
