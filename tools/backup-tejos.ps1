# Creates a timestamped backup of TejOS custom binaries, settings, and Win11 shell state (keeps last 5).
param([string]$Label = 'manual')
$ErrorActionPreference = 'Stop'

$inst = Join-Path $env:LOCALAPPDATA 'Programs\TejOS'
$bin = Join-Path $inst 'bin'
$tools = Join-Path $inst 'tools'
$cfg = Join-Path $env:APPDATA 'Shell'
$backupRoot = Join-Path $inst 'backups'
$stamp = (Get-Date -Format 'yyyyMMdd-HHmmss') + "-$Label"
$dest = Join-Path $backupRoot $stamp

New-Item -ItemType Directory -Force -Path (Join-Path $dest 'bin') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $dest 'tools') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $dest 'cfg') | Out-Null

foreach ($f in @('TejOSShell.exe', 'TejOSWindow.dll', 'TejOSWindow32.dll', 'versao.txt')) {
    $src = Join-Path $bin $f
    if (Test-Path $src) { Copy-Item $src (Join-Path $dest "bin\$f") -Force }
}
foreach ($tName in @('atualizar-github.ps1', 'backup-tejos.ps1', 'restore-win11.ps1')) {
    $up = Join-Path $tools $tName
    if (Test-Path $up) { Copy-Item $up (Join-Path $dest "tools\$tName") -Force }
}

foreach ($c in @('ajustes.txt', 'dock.txt', 'tejos-custom-repo.txt', 'wacos-custom-repo.txt')) {
    $src = Join-Path $cfg $c
    if (Test-Path $src) { Copy-Item $src (Join-Path $dest "cfg\$c") -Force }
}

# Save native Win11 Explorer/Taskbar registry snapshot
$regOut = Join-Path $dest 'win11-state.txt'
$adv = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -ErrorAction SilentlyContinue
$mm = if ($adv -and $null -ne $adv.MMTaskbarEnabled) { $adv.MMTaskbarEnabled } else { 1 }
$hi = if ($adv -and $null -ne $adv.HideIcons) { $adv.HideIcons } else { 0 }
Set-Content -Encoding utf8 $regOut @("MMTaskbarEnabled=$mm", "HideIcons=$hi")

# Keep only the 5 most recent backups
$dirs = Get-ChildItem $backupRoot -Directory | Sort-Object CreationTime -Descending
if ($dirs.Count -gt 5) {
    $dirs | Select-Object -Skip 5 | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output "Backup saved: $dest"
