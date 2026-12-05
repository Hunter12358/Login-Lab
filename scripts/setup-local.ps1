$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$backendDir = Join-Path $projectRoot 'backend'
$frontendDir = Join-Path $projectRoot 'frontend'
$envPath = Join-Path $backendDir '.env'

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
  throw 'Node.js is required. Install Node.js 24 or a compatible supported release, then run this script again.'
}
if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
  throw 'npm was not found. Reinstall Node.js with npm, then run this script again.'
}
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter was not found on PATH. Install Flutter with Web support, then run this script again.'
}

if (-not (Test-Path -LiteralPath $envPath)) {
  Copy-Item -LiteralPath (Join-Path $backendDir '.env.example') -Destination $envPath
  Write-Output 'Created backend/.env from the project example.'
}

$lines = @(Get-Content -LiteralPath $envPath)
$nodeEnvironment = ($lines | Where-Object { $_ -match '^\s*NODE_ENV\s*=' } | Select-Object -First 1)
if ($nodeEnvironment -match '=\s*production\s*$') {
  throw 'setup-local.ps1 is for local development. NODE_ENV is production in backend/.env; change it to development before using the demo setup.'
}

$secretLine = $lines | Where-Object { $_ -match '^\s*JWT_SECRET\s*=' } | Select-Object -First 1
$secret = if ($secretLine) { ($secretLine -split '=', 2)[1].Trim().Trim('"').Trim("'") } else { '' }
if ($secret.Length -lt 32 -or $secret -like '*replace-with-a-private-random-value*') {
  $bytes = [byte[]]::new(48)
  $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
  try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
  $secret = [Convert]::ToBase64String($bytes)
  $lines = @($lines | Where-Object { $_ -notmatch '^\s*JWT_SECRET\s*=' })
  $lines += "JWT_SECRET=$secret"
  Write-Output 'Generated a private local JWT secret and saved it to backend/.env.'
}

if ($lines -match '^\s*DEMO_SEED_ENABLED\s*=') {
  $lines = @($lines | ForEach-Object {
      if ($_ -match '^\s*DEMO_SEED_ENABLED\s*=') { 'DEMO_SEED_ENABLED=true' } else { $_ }
    })
} else {
  $lines += 'DEMO_SEED_ENABLED=true'
}
Set-Content -LiteralPath $envPath -Value $lines -Encoding utf8

Push-Location $backendDir
try {
  if (-not (Test-Path -LiteralPath (Join-Path $backendDir 'node_modules'))) {
    Write-Output 'Installing backend dependencies...'
    npm install
    if ($LASTEXITCODE -ne 0) { throw "npm install failed with exit code $LASTEXITCODE." }
  } else {
    Write-Output 'Backend dependencies are already installed.'
  }
} finally { Pop-Location }

Push-Location $frontendDir
try {
  Write-Output 'Checking Flutter packages...'
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed with exit code $LASTEXITCODE." }
} finally { Pop-Location }

Write-Output ''
Write-Output 'Local setup is ready. Demo seeding creates missing accounts only; it does not change existing passwords.'
Write-Output 'Next: run scripts/start-backend.ps1 and scripts/start-frontend.ps1 in separate PowerShell terminals.'
