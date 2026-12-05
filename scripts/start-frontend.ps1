param(
  [string]$ApiBaseUrl = 'http://localhost:3000/api'
)

$ErrorActionPreference = 'Stop'
$frontendDir = Join-Path (Split-Path -Parent $PSScriptRoot) 'frontend'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter was not found on PATH. Install Flutter with Web support, then run scripts/setup-local.ps1.'
}
if (-not (Test-Path -LiteralPath (Join-Path $frontendDir '.dart_tool/package_config.json'))) {
  throw 'Flutter package metadata is missing. Run scripts/setup-local.ps1 first.'
}
$webListenerLine = netstat -ano -p tcp | Where-Object { $_ -match '^\s*TCP\s+\S*:5000\s+\S+\s+LISTENING\s+\d+\s*$' } | Select-Object -First 1
if ($webListenerLine -match '\s+(\d+)\s*$') {
  throw "Port 5000 is already in use by process $($Matches[1]). Stop the existing Flutter web server before starting another copy."
}

Push-Location $frontendDir
try {
  flutter run -d chrome --web-port 5000 "--dart-define=LOGINLAB_API_BASE_URL=$ApiBaseUrl"
  if ($LASTEXITCODE -ne 0) { throw "Flutter stopped with exit code $LASTEXITCODE." }
} finally { Pop-Location }
