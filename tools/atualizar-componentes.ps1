# Updates optional TejOS sidecar components (currently frame-rust live wallpaper engine).
# Mirrors tools\atualizar-github.ps1 so System Settings and the shell background checker
# can check, notify, auto-update, or manually update on demand with SHA-256 verification and rollback.
#
# Usage:
#   powershell -File tools\atualizar-componentes.ps1 -Verificar -Saida <path>
#   powershell -File tools\atualizar-componentes.ps1 [-Silencioso]
#   powershell -File tools\atualizar-componentes.ps1 -Tudo [-Silencioso]   # also triggers TejOS core updater
param(
    [switch]$Verificar,
    [switch]$Silencioso,
    [switch]$Tudo,
    [string]$Saida = '',
    [string]$Root = ''
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if (-not $Root) {
    $Root = Split-Path -Parent $PSScriptRoot
}
$liveDir = Join-Path $Root 'live'
$liveExe = Join-Path $liveDir 'frame-rust.exe'
$verFile = Join-Path $liveDir 'version.txt'
$repo = 'aliumutidiz/frame-rust'
$out = New-Object System.Collections.Generic.List[string]

function Save-Report {
    if ($Saida) {
        [System.IO.File]::WriteAllLines($Saida, $out, [System.Text.UTF8Encoding]::new($false))
    }
}
function Finish($msg, $pauseSec = 3) {
    if ($Verificar) { Save-Report; exit 0 }
    if (-not $Silencioso) {
        Write-Host $msg
        if ($pauseSec -gt 0) { Start-Sleep -Seconds $pauseSec }
    }
    exit 0
}
function Fail($msg) {
    $out.Add("frame_erro=$msg")
    if ($Verificar) { Save-Report; exit 0 }
    if (-not $Silencioso) { Write-Host "Error: $msg" -ForegroundColor Red; Start-Sleep -Seconds 5 }
    exit 1
}
function Norm-Ver($v) {
    if (-not $v) { return '' }
    return ($v.Trim() -replace '^[vV]', '')
}
function Compare-SemVer($a, $b) {
    $pa = @((Norm-Ver $a) -split '[^0-9]+' | Where-Object { $_ -ne '' } | ForEach-Object { [int]$_ })
    $pb = @((Norm-Ver $b) -split '[^0-9]+' | Where-Object { $_ -ne '' } | ForEach-Object { [int]$_ })
    $n = [Math]::Max($pa.Count, $pb.Count)
    for ($i = 0; $i -lt $n; $i++) {
        $va = if ($i -lt $pa.Count) { $pa[$i] } else { 0 }
        $vb = if ($i -lt $pb.Count) { $pb[$i] } else { 0 }
        if ($va -lt $vb) { return -1 }
        if ($va -gt $vb) { return 1 }
    }
    return 0
}
function Ensure-LiveSettingsNoPause {
    $cfg = Join-Path $env:APPDATA 'frame-rust\settings.json'
    if (-not (Test-Path $cfg)) { return }
    try {
        $raw = [System.IO.File]::ReadAllText($cfg, [System.Text.UTF8Encoding]::new($false))
        $raw = $raw.TrimStart([char]0xFEFF)
        $updated = $raw `
            -replace '"pause_on_fullscreen"\s*:\s*true', '"pause_on_fullscreen": false' `
            -replace '"pause_on_maximized"\s*:\s*true', '"pause_on_maximized": false'
        if ($updated -ne $raw) {
            [System.IO.File]::WriteAllText($cfg, $updated, [System.Text.UTF8Encoding]::new($false))
        }
    } catch {}
}

# Read installed version (prefer PE FileVersion, fallback to version.txt)
$atual = ''
if (Test-Path $liveExe) {
    try { $atual = (Get-Item $liveExe).VersionInfo.FileVersion } catch {}
    if (-not $atual -and (Test-Path $verFile)) {
        try { $atual = (Get-Content $verFile -TotalCount 1).Trim() } catch {}
    }
    $atual = Norm-Ver $atual
}
$out.Add("frame_atual=$atual")

if (-not $Verificar -and -not $Silencioso) {
    try { $host.UI.RawUI.WindowTitle = 'TejOS - Component Updater' } catch {}
    Write-Host "Installed frame-rust: $(if ($atual) { "v$atual" } else { 'not installed' })"
}

$headers = @{ 'User-Agent' = 'TejOS-ComponentUpdater/1.0'; 'Accept' = 'application/vnd.github+json' }
$rel = $null
try {
    $rel = Invoke-RestMethod -Headers $headers -Uri "https://api.github.com/repos/$repo/releases/latest" -TimeoutSec 20
} catch {
    # Fallback via public HTML page if GitHub API IP rate limit is hit
    try {
        $pg = Invoke-WebRequest -UseBasicParsing -Headers @{ 'User-Agent' = 'TejOS-ComponentUpdater/1.0' } -Uri "https://github.com/$repo/releases/latest" -TimeoutSec 20
        if ($pg.Content -match "/$repo/releases/expanded_assets/([^""'?#]+)") {
            $tag = $Matches[1]
            $as = (Invoke-WebRequest -UseBasicParsing -Headers @{ 'User-Agent' = 'TejOS-ComponentUpdater/1.0' } -Uri "https://github.com/$repo/releases/expanded_assets/$tag" -TimeoutSec 20).Content
            $assets = @()
            if ($as -match "href=""(/$repo/releases/download/$([regex]::Escape($tag))/([^""]*win64-portable\.zip))""") {
                $assets += [pscustomobject]@{ name = $Matches[2]; browser_download_url = "https://github.com$($Matches[1])" }
            }
            if ($as -match "href=""(/$repo/releases/download/$([regex]::Escape($tag))/(SHA256SUMS\.txt))""") {
                $assets += [pscustomobject]@{ name = $Matches[2]; browser_download_url = "https://github.com$($Matches[1])" }
            }
            if ($assets.Count -gt 0) {
                $rel = [pscustomobject]@{ tag_name = $tag; published_at = ''; assets = $assets }
            }
        }
    } catch {}
    if (-not $rel) {
        Fail "could not reach GitHub ($($_.Exception.Message))"
    }
}

$novoTag = "$($rel.tag_name)".Trim()
$novo = Norm-Ver $novoTag
$out.Add("frame_novo=$novoTag")
if ($rel.published_at) {
    $out.Add("frame_data=$(([datetime]$rel.published_at).ToLocalTime().ToString('dd/MM/yyyy HH:mm'))")
}

$needsUpdate = (-not $atual) -or ((Compare-SemVer $atual $novo) -lt 0)
$out.Add("frame_precisa=$(if ($needsUpdate) { '1' } else { '0' })")

if ($Verificar) {
    Finish ''
}

if (-not $needsUpdate) {
    if ($Tudo) {
        $coreUpd = Join-Path $PSScriptRoot 'atualizar-github.ps1'
        if (Test-Path $coreUpd) {
            if (-not $Silencioso) { Write-Host 'frame-rust is up to date. Checking TejOS core...' }
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $coreUpd
        }
    }
    Finish "frame-rust is already up to date (v$atual)." 2
}

$zipAsset = $rel.assets | Where-Object { $_.name -like '*win64-portable.zip' } | Select-Object -First 1
if (-not $zipAsset) { Fail "release $novoTag has no win64-portable.zip asset" }
$sumAsset = $rel.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' } | Select-Object -First 1

$tmp = Join-Path $env:TEMP ('tejos-frame-upd-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$ext = Join-Path $tmp 'extract'
$zipPath = Join-Path $tmp $zipAsset.name
New-Item -ItemType Directory -Force -Path $tmp, $ext | Out-Null

try {
    if (-not $Silencioso) { Write-Host "Downloading $($zipAsset.name)..." }
    Invoke-WebRequest -UseBasicParsing -Headers @{ 'User-Agent' = 'TejOS-ComponentUpdater/1.0' } -Uri $zipAsset.browser_download_url -OutFile $zipPath -TimeoutSec 180

    # Verify SHA-256 against SHA256SUMS.txt when available
    if ($sumAsset) {
        $sumPath = Join-Path $tmp 'SHA256SUMS.txt'
        Invoke-WebRequest -UseBasicParsing -Headers @{ 'User-Agent' = 'TejOS-ComponentUpdater/1.0' } -Uri $sumAsset.browser_download_url -OutFile $sumPath -TimeoutSec 30
        $expected = ''
        foreach ($line in (Get-Content $sumPath)) {
            if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
                if ($Matches[2].Trim() -eq $zipAsset.name) { $expected = $Matches[1].ToLowerInvariant(); break }
            }
        }
        if ($expected) {
            $got = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($got -ne $expected) {
                throw "SHA-256 mismatch for $($zipAsset.name): expected $expected, got $got"
            }
            if (-not $Silencioso) { Write-Host "SHA-256 verified ($($got.Substring(0, 12))...)." }
        }
    }

    if (-not $Silencioso) { Write-Host 'Extracting update package...' }
    Expand-Archive -Path $zipPath -DestinationPath $ext -Force

    # Locate folder containing frame-rust.exe (handles optional single top-level directory inside zip)
    $exeFound = Get-ChildItem -Path $ext -Recurse -Filter 'frame-rust.exe' | Select-Object -First 1
    if (-not $exeFound) { throw 'frame-rust.exe not found inside archive' }
    $srcDir = $exeFound.DirectoryName

    # Stop running frame-rust before swapping files
    $wasRunning = [bool](Get-Process -Name 'frame-rust' -ErrorAction SilentlyContinue)
    if ($wasRunning) {
        if (-not $Silencioso) { Write-Host 'Stopping running frame-rust...' }
        Get-Process -Name 'frame-rust' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
    }

    # Backup existing live directory for safe rollback
    $bakDir = Join-Path $Root 'live.bak'
    if (Test-Path $bakDir) { Remove-Item -Recurse -Force $bakDir -ErrorAction SilentlyContinue }
    if (Test-Path $liveDir) {
        Copy-Item -Path $liveDir -Destination $bakDir -Recurse -Force
    }

    try {
        New-Item -ItemType Directory -Force -Path $liveDir | Out-Null
        Get-ChildItem -Path $srcDir -Force | ForEach-Object {
            Copy-Item -Path $_.FullName -Destination (Join-Path $liveDir $_.Name) -Recurse -Force
        }
        [System.IO.File]::WriteAllText($verFile, "$novoTag`n", [System.Text.UTF8Encoding]::new($false))
        # Verify new binary exists and is non-empty
        if (-not (Test-Path $liveExe) -or (Get-Item $liveExe).Length -lt 1MB) {
            throw 'installed frame-rust.exe missing or truncated'
        }
    } catch {
        if (Test-Path $bakDir) {
            if (Test-Path $liveDir) { Remove-Item -Recurse -Force $liveDir -ErrorAction SilentlyContinue }
            Move-Item -Path $bakDir -Destination $liveDir -Force
        }
        throw "install failed (rolled back to previous version): $($_.Exception.Message)"
    }

    # Remove old backup only after verified install
    if (Test-Path $bakDir) { Remove-Item -Recurse -Force $bakDir -ErrorAction SilentlyContinue }

    # Ensure SequoiaMesa freeze fix stays applied in BOM-free UTF-8
    Ensure-LiveSettingsNoPause

    # Restart frame-rust if it was running or live wallpaper setting is enabled
    $cfgFile = Join-Path $env:APPDATA 'Shell\ajustes.txt'
    $wantLive = $wasRunning
    if (-not $wantLive -and (Test-Path $cfgFile)) {
        if (Select-String -Path $cfgFile -Pattern '^papel_vivo=1$' -Quiet) { $wantLive = $true }
    }
    if ($wantLive) {
        Start-Process -FilePath $liveExe -ArgumentList '--minimized' -WorkingDirectory $liveDir
    }

    if (-not $Silencioso) { Write-Host "Updated frame-rust to $novoTag successfully." -ForegroundColor Green }
} catch {
    Fail $_.Exception.Message
} finally {
    if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
}

if ($Tudo) {
    $coreUpd = Join-Path $PSScriptRoot 'atualizar-github.ps1'
    if (Test-Path $coreUpd) {
        if (-not $Silencioso) { Write-Host 'Now checking TejOS core update...' }
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $coreUpd
    }
}
Finish "Done." 2
