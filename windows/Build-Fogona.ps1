[CmdletBinding()]
param(
    [string]$Distro = 'Ubuntu-22.04',
    [ValidateRange(1, 64)][int]$Jobs = 4,
    [switch]$AllowUnverifiedSource
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Stop-Build([string]$Message) {
    Write-Error $Message
    exit 1
}

Write-Host '=== Fogona XT2413-2 NetHunter kernel build ===' -ForegroundColor Cyan
Write-Host "Repository: $((Resolve-Path (Join-Path $PSScriptRoot '..')).Path)"
Write-Host "WSL distro: $Distro | parallel jobs: $Jobs"

# This is intentionally a hard gate: the public source candidate is -1-2,
# while the installed phone build is -1-14. Exact source provenance is unresolved.
if (-not $AllowUnverifiedSource) {
    Stop-Build @'
The exact Motorola U1TFS34.100-35-14-1-14 source/dependency manifest has not been recovered.
The configured build uses the public U1TFS34.100-35-14-1-2 source candidate, which is NOT
proven identical or ABI-compatible with the installed -1-14 build.
If you knowingly want to build this research candidate, rerun with:
  .\windows\Build-Fogona.ps1 -Jobs 4 -AllowUnverifiedSource
This produces test artifacts only; it does not flash the phone.
'@
}

$wsl = Get-Command 'wsl.exe' -ErrorAction SilentlyContinue
if (-not $wsl) { Stop-Build 'WSL is missing. Open elevated PowerShell and run: wsl --install' }

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$wslStatus = & wsl.exe --status 2>&1
if ($LASTEXITCODE -ne 0) {
    Stop-Build "WSL is not ready. Install/update WSL with 'wsl --install', restart if requested, then retry.`n$($wslStatus -join "`n")"
}

$distroList = & wsl.exe --list --quiet 2>$null
if ($LASTEXITCODE -ne 0) { Stop-Build 'Could not enumerate WSL distributions.' }
$installed = @($distroList | ForEach-Object { (($_ -replace "`0", '').Trim()) } | Where-Object { $_ })
if ($installed -notcontains $Distro) {
    Stop-Build "WSL distro '$Distro' is not installed. Run: wsl --install --distribution $Distro; launch it once and create its Linux user, then retry."
}

$versionInfo = & wsl.exe --list --verbose 2>&1
if ($LASTEXITCODE -ne 0) { Stop-Build 'Could not read WSL distro versions.' }
$versionLine = $versionInfo | Where-Object { $_ -match [regex]::Escape($Distro) } | Select-Object -First 1
if (-not $versionLine -or $versionLine -notmatch '\s2\s*$') {
    Stop-Build "'$Distro' must run as WSL 2. Convert it with: wsl --set-version $Distro 2"
}

$repoLinux = (& wsl.exe -d $Distro -- wslpath -a "$repoRoot" 2>&1 | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or -not $repoLinux) {
    Stop-Build "Could not translate repository path into WSL: $repoRoot`n$repoLinux"
}

# Escape single quotes for the bash single-quoted path.
$repoLinuxQuoted = "'" + $repoLinux.Replace("'", "'\''") + "'"
$linuxCommand = "set -euo pipefail; cd $repoLinuxQuoted; test -f scripts/wsl-bootstrap-and-build.sh; test -f scripts/build-nethunter-aosp-gki.sh; chmod +x scripts/*.sh; export JOBS='$Jobs'; bash scripts/wsl-bootstrap-and-build.sh"

Write-Host 'Starting the Linux build inside WSL2...' -ForegroundColor Yellow
Write-Host 'The first run downloads build dependencies, the public source candidate and the compiler.'
& wsl.exe -d $Distro -- bash -lc $linuxCommand
if ($LASTEXITCODE -ne 0) {
    Stop-Build "Build failed with exit code $LASTEXITCODE. Review the WSL output and logs. No phone partitions were written."
}

$dist = Join-Path $repoRoot 'dist'
if (-not (Test-Path (Join-Path $dist 'SHA256SUMS'))) {
    Stop-Build "WSL returned success but dist/SHA256SUMS is missing: $dist"
}
Write-Host "Build script completed. Artifacts: $dist" -ForegroundColor Green
Write-Host 'Verify SHA256SUMS and review BUILD-STATUS.md before any device testing.'
Write-Host 'No boot image is flashed; no partition is written; the phone is not rebooted.'
