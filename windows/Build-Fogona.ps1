[CmdletBinding()]
param([string]$Distro = "Ubuntu-22.04", [int]$Jobs = 4)
$ErrorActionPreference = "Stop"
if ($Jobs -lt 1) { throw "Jobs must be at least 1." }
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$RepoLinux = (wsl.exe -d $Distro -- wslpath -a "$RepoRoot").Trim()
if ($LASTEXITCODE -ne 0 -or -not $RepoLinux) { throw "Could not resolve repository path inside WSL." }
$LinuxCommand = "cd '$RepoLinux' && chmod +x scripts/wsl-bootstrap-and-build.sh scripts/build-nethunter-aosp-gki.sh && JOBS=$Jobs bash scripts/wsl-bootstrap-and-build.sh"
wsl.exe -d $Distro -- bash -lc $LinuxCommand
if ($LASTEXITCODE -ne 0) { throw "Fogona build failed. Read the WSL output above." }
Write-Host "Build finished. Artifacts are in the repository dist folder." -ForegroundColor Green
