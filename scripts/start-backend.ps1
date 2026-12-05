$ErrorActionPreference = 'Stop'
$backendDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'backend'
$envPath = Join-Path $backendDir '.env'

if (-not (Get-Command node -ErrorAction SilentlyContinue) -or -not (Get-Command npm -ErrorAction SilentlyContinue)) {
  throw 'Node.js and npm are required. Install Node.js, then run scripts/setup-local.ps1.'
}
if (-not (Test-Path -LiteralPath $envPath)) {
  throw 'backend/.env is missing. Run scripts/setup-local.ps1 first to create local configuration.'
}
if (-not (Test-Path -LiteralPath (Join-Path $backendDir 'node_modules'))) {
  throw 'Backend dependencies are missing. Run scripts/setup-local.ps1 first.'
}
$configuredPort = Get-Content -LiteralPath $envPath | Where-Object { $_ -match '^\s*PORT\s*=' } | Select-Object -First 1
$port = if ($env:PORT) { [int]$env:PORT } elseif ($configuredPort) { [int](($configuredPort -split '=', 2)[1].Trim()) } else { 3000 }
$listenerLine = netstat -ano -p tcp | Where-Object { $_ -match "^\s*TCP\s+\S*:$port\s+\S+\s+LISTENING\s+\d+\s*$" } | Select-Object -First 1
if ($listenerLine -match '\s+(\d+)\s*$') {
  throw "Port $port is already in use by process $($Matches[1]). Stop that backend (or change PORT in backend/.env) before starting another copy."
}
$secretLine = Get-Content -LiteralPath $envPath | Where-Object { $_ -match '^\s*JWT_SECRET\s*=' } | Select-Object -First 1
$secret = if ($secretLine) { ($secretLine -split '=', 2)[1].Trim().Trim('"').Trim("'") } else { '' }
if ($secret.Length -lt 32 -or $secret -like '*replace-with-a-private-random-value*') {
  throw 'JWT_SECRET is missing or still the placeholder. Run scripts/setup-local.ps1 or set a private value of at least 32 characters in backend/.env.'
}

Push-Location $backendDir
try {
  npm run start:dev
  if ($LASTEXITCODE -ne 0) { throw "Backend stopped with exit code $LASTEXITCODE." }
} finally { Pop-Location }
