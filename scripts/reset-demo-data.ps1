$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$backendDir = Join-Path $projectRoot 'backend'

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
  throw 'Node.js is required to reset the local SQLite database.'
}
if (-not (Test-Path -LiteralPath (Join-Path $backendDir 'node_modules\better-sqlite3'))) {
  throw 'The SQLite driver is missing. Run scripts/setup-local.ps1 first.'
}
$envPath = Join-Path $backendDir '.env'
$configuredPort = if (Test-Path -LiteralPath $envPath) {
  Get-Content -LiteralPath $envPath | Where-Object { $_ -match '^\s*PORT\s*=' } | Select-Object -First 1
} else { $null }
$port = if ($env:PORT) { [int]$env:PORT } elseif ($configuredPort) { [int](($configuredPort -split '=', 2)[1].Trim()) } else { 3000 }
$listenerLine = netstat -ano -p tcp | Where-Object { $_ -match "^\s*TCP\s+\S*:$port\s+\S+\s+LISTENING\s+\d+\s*$" } | Select-Object -First 1
if ($listenerLine) {
  throw "The backend is listening on port $port. Stop it before resetting the database, then run this script again."
}

Write-Output 'This clears saved event and simulation history and restores default security settings.'
Write-Output 'It keeps user accounts and password hashes unchanged and creates a database backup first.'
$confirmation = Read-Host 'Type RESET to continue'
if ($confirmation -cne 'RESET') {
  Write-Output 'Reset cancelled; no database changes were made.'
  exit 0
}

Push-Location $projectRoot
try {
  node (Join-Path $PSScriptRoot 'reset-demo-data.mjs')
  if ($LASTEXITCODE -ne 0) { throw "Demo data reset failed with exit code $LASTEXITCODE." }
} finally { Pop-Location }
