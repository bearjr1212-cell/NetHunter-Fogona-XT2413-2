[CmdletBinding()]
param([string]$Distro = "Ubuntu-22.04")
$ErrorActionPreference = "Stop"
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw "Open PowerShell as Administrator and run this installer again."
}
Write-Host "== Fogona NetHunter AOSP GKI build host ==" -ForegroundColor Cyan
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { throw "WSL is unavailable. Install current Windows updates, then run: wsl --install" }
wsl.exe --status
wsl.exe --set-default-version 2
if ($LASTEXITCODE -ne 0) {
    wsl.exe --install --no-distribution
    if ($LASTEXITCODE -ne 0) { throw "WSL platform installation failed; restart Windows if requested and rerun." }
}
$distros = wsl.exe --list --quiet 2>$null | ForEach-Object { $_.Trim([char]0).Trim() }
if ($distros -notcontains $Distro) {
    Write-Host "Installing $Distro..." -ForegroundColor Yellow
    wsl.exe --install --distribution $Distro --no-launch
    if ($LASTEXITCODE -ne 0) { throw "Ubuntu installation failed. If Windows requested a restart, restart and rerun." }
}
Write-Host "WSL and $Distro are installed." -ForegroundColor Green
Write-Host "Launch Ubuntu once from Start Menu and create your Linux username/password."
Write-Host "Then run .\windows\Build-Fogona.ps1 from this repository."
Write-Host "No phone flashing, partition writes, or reboot commands are used."
