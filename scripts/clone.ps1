param(
  [string]$Target = "Santosha",
  [string]$RepoUrl = "https://github.com/tompearson/Santosha.git"
)

$ErrorActionPreference = "Stop"
git clone --recurse-submodules $RepoUrl $Target
Set-Location $Target
git submodule update --init --recursive
Write-Host "Cloned into $Target. Next: see SETUP.md and run ./scripts/verify-setup.sh via Git Bash."