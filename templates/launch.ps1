# Recommended launch.ps1 for the 4K playable experience (AMD RX 9060 XT 16 GB).
# Drop into Larp\bin\launch.ps1 (back up the original first).
#
# Key switches:
#   LARP_DISPLAY_MODE = borderless   -> borderless fullscreen at startup
#   LARP_D3D12_DRED   = 1           -> DRED breadcrumbs on TDR (diagnostic)
#   LARP_FRAME_RATE   = 60          -> 60 fps cap
#   LARP_STREAM_BUDGET= default     -> 6236 MB (fine for 16 GB VRAM)

# --- paste from here into your Larp\bin\launch.ps1 after the env cleanup line ---
# Get-ChildItem env:LARP_* | ForEach-Object { Remove-Item "env:$($_.Name)" }

$env:LARP_CACHE_DIR     = Join-Path $here 'cache'
$env:LARP_DATA_DIR      = Join-Path $here 'data'
$env:LARP_FRAME_RATE    = '60'
$env:LARP_DLSS_PATH     = Join-Path $bin 'dlss'
$env:LARP_FSR_PATH      = Join-Path $bin 'fsr'
$env:LARP_DS_TRIGGERS   = '1'
$env:LARP_PROMPTS       = 'auto'
$env:LARP_TRAINER       = '1'
$env:LARP_DISPLAY_MODE  = 'borderless'
$env:LARP_D3D12_DRED    = '1'
# --- end paste ---
