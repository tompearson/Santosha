# Start local Santosha demo (RAG + embed). Delegates to scripts/start-demo.sh via Git Bash.
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$Args
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$bash = @(
  "${env:ProgramFiles}\Git\bin\bash.exe",
  "${env:ProgramFiles(x86)}\Git\bin\bash.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $bash) {
  Write-Error "Git Bash not found. Install Git for Windows or run from Git Bash: ./scripts/start-demo.sh"
}

$unixRoot = (Resolve-Path $root).Path -replace '\\', '/'
$extra = ($Args | ForEach-Object { $_.Replace("'", "'\''") }) -join ' '
& $bash -lc "cd '$unixRoot' && ./scripts/start-demo.sh $extra"
exit $LASTEXITCODE