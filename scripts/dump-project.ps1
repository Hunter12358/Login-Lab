param(
    [string]$OutputPath = "artifacts/LoginLab-AI-Context.md",
    [switch]$IncludeDependencies,
    [switch]$IncludeBuildOutput
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$outputFullPath = [System.IO.Path]::GetFullPath((Join-Path $root $OutputPath))
$outputDirectory = [System.IO.Path]::GetDirectoryName($outputFullPath)

if (-not ($outputFullPath.StartsWith(($root.TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar), [System.StringComparison]::OrdinalIgnoreCase) -or $outputFullPath -eq $root)) {
    throw "OutputPath must be inside the project directory: $root"
}
if (-not (Test-Path -LiteralPath $outputDirectory)) {
    New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
}

$excludedDirectories = @(".git", ".idea", ".vscode", "coverage", "artifacts")
if (-not $IncludeDependencies) {
    $excludedDirectories += @("node_modules", ".dart_tool")
}
if (-not $IncludeBuildOutput) {
    $excludedDirectories += @("build", "dist")
}
$excludedNames = @(".env")
$excludedExtensions = @(".sqlite-wal", ".sqlite-shm", ".sqlite-journal", ".db-wal", ".db-shm", ".db-journal", ".log")
$fileList = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
$directoryStack = [System.Collections.Generic.Stack[string]]::new()
$directoryStack.Push($root)

while ($directoryStack.Count -gt 0) {
    $currentDirectory = $directoryStack.Pop()
    foreach ($entry in Get-ChildItem -LiteralPath $currentDirectory -Force) {
        if ($entry.FullName -eq $outputFullPath) { continue }
        if ($entry.PSIsContainer) {
            if ($entry.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { continue }
            if ($excludedDirectories -contains $entry.Name) { continue }
            $directoryStack.Push($entry.FullName)
            continue
        }
        if ($excludedNames -contains $entry.Name) { continue }
        if ($excludedExtensions -contains $entry.Extension.ToLowerInvariant()) { continue }
        $fileList.Add($entry)
    }
}

$relativePath = {
    param([string]$Path)
    $relative = $Path.Substring($root.TrimEnd([System.IO.Path]::DirectorySeparatorChar).Length).TrimStart([System.IO.Path]::DirectorySeparatorChar)
    $relative.Replace("\", "/")
}
$isDatabase = {
    param([System.IO.FileInfo]$File)
    $File.Extension.ToLowerInvariant() -in @(".sqlite", ".sqlite3", ".db")
}
$isBinary = {
    param([System.IO.FileInfo]$File)
    $textExtensions = @(
        ".c", ".cc", ".cpp", ".cs", ".css", ".dart", ".d.ts", ".go", ".h", ".html", ".java",
        ".js", ".json", ".jsx", ".lock", ".md", ".mjs", ".ps1", ".py", ".rs", ".sass", ".scss",
        ".sh", ".sql", ".svg", ".toml", ".ts", ".tsx", ".txt", ".xml", ".yaml", ".yml", ".map"
    )
    if ($textExtensions -contains $File.Extension.ToLowerInvariant()) { return $false }
    if ($File.Name -in @(".gitignore", ".gitattributes", ".editorconfig", ".prettierrc", ".npmrc", ".nvmrc", ".env.example")) { return $false }
    return $true
}
$redactEnvironment = {
    param([string]$Content)
    $sensitivePattern = '(?im)(^[\s]*(?:export\s+)?[A-Z0-9_]*(?:SECRET|PASSWORD|PASSWD|TOKEN|API[_-]?KEY|PRIVATE[_-]?KEY|CREDENTIAL)[A-Z0-9_]*\s*=\s*).*?$'
    [regex]::Replace($Content, $sensitivePattern, '$1[REDACTED]')
}
$getFence = {
    param([string]$Content)
    $longest = 2
    foreach ($match in [regex]::Matches($Content, '`+')) {
        if ($match.Length -gt $longest) { $longest = $match.Length }
    }
    return ('`' * ($longest + 1))
}

$builder = [System.Text.StringBuilder]::new()
[void]$builder.AppendLine("# LoginLab - complete AI project context")
[void]$builder.AppendLine()
[void]$builder.AppendLine("Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss K')")
[void]$builder.AppendLine("Project root: $root")
[void]$builder.AppendLine()
[void]$builder.AppendLine("## Project goal and scope")
[void]$builder.AppendLine("LoginLab is a locally hosted university learning project for authentication security. The Flutter Web client talks to a NestJS REST API. The backend owns authentication, policy enforcement, isolated deterministic simulations, event logging, and SQLite persistence. Keep the established stack and local-only educational scope; do not add cloud services or send attack traffic to external systems. Read AGENTS.md, docs/PROJECT_SPEC.md, and docs/API_CONTRACT.md before making cross-cutting changes. This snapshot contains the project instructions and documentation in full below.")
[void]$builder.AppendLine()
[void]$builder.AppendLine("## Snapshot safety and completeness")
[void]$builder.AppendLine("Every included project file has its relative path and full content below. Text files are shown as text; binary project assets are embedded as Base64. SQLite databases are exported read-only with schema and all rows in readable JSON. Password hashes and columns with secret, token, API key, private key, or credential names are redacted. Local .env files are represented by sanitized key/value lines; secret-like values are redacted. The dump does not include itself, .git history, IDE state, log/SQLite journal sidecars, or (by default) node_modules, .dart_tool, build, and dist output. Use -IncludeDependencies or -IncludeBuildOutput to add those local generated copies; the dump can become very large and they usually duplicate installable dependencies or source code.")
[void]$builder.AppendLine()

$databaseFiles = @($fileList | Where-Object { & $isDatabase $_ } | Sort-Object FullName)
$ordinaryFiles = @($fileList | Where-Object { -not (& $isDatabase $_) } | Sort-Object FullName)
$envFiles = @()
foreach ($envPath in @("backend/.env")) {
    $absoluteEnv = Join-Path $root $envPath
    if (Test-Path -LiteralPath $absoluteEnv -PathType Leaf) { $envFiles += Get-Item -LiteralPath $absoluteEnv }
}

[void]$builder.AppendLine("## Included file index")
foreach ($file in $ordinaryFiles) { [void]$builder.AppendLine("- ``$(& $relativePath $file.FullName)``") }
foreach ($file in $databaseFiles) { [void]$builder.AppendLine("- ``$(& $relativePath $file.FullName)`` (readable sanitized database export below)") }
foreach ($file in $envFiles) { [void]$builder.AppendLine("- ``$(& $relativePath $file.FullName)`` (sanitized environment configuration below)") }
[void]$builder.AppendLine()

[void]$builder.AppendLine("## Project files")
foreach ($file in $ordinaryFiles) {
    $path = & $relativePath $file.FullName
    [void]$builder.AppendLine()
    [void]$builder.AppendLine("------$($file.Name)------")
    [void]$builder.AppendLine("Path: ``$path``")
    [void]$builder.AppendLine("Size: $($file.Length) bytes")
    if (& $isBinary $file) {
        $content = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($file.FullName))
        [void]$builder.AppendLine("Encoding: Base64 (decode to recover the original binary file)")
        $fence = '```'
        [void]$builder.AppendLine($fence)
        [void]$builder.AppendLine($content)
        [void]$builder.AppendLine($fence)
    } else {
        $content = [System.IO.File]::ReadAllText($file.FullName)
        if ($file.Name -match '\.env($|\.)') { $content = & $redactEnvironment $content }
        $fence = & $getFence $content
        [void]$builder.AppendLine("Encoding: UTF-8 text")
        [void]$builder.AppendLine($fence)
        [void]$builder.AppendLine($content.TrimEnd("`r", "`n"))
        [void]$builder.AppendLine($fence)
    }
}

[void]$builder.AppendLine()
[void]$builder.AppendLine("## Local environment configuration (sanitized)")
if ($envFiles.Count -eq 0) {
    [void]$builder.AppendLine("No backend/.env file exists in this workspace.")
} else {
    foreach ($file in $envFiles) {
        $content = & $redactEnvironment ([System.IO.File]::ReadAllText($file.FullName))
        [void]$builder.AppendLine()
        [void]$builder.AppendLine("------.env------")
        [void]$builder.AppendLine("Path: ``$(& $relativePath $file.FullName)``")
        [void]$builder.AppendLine('```text')
        [void]$builder.AppendLine($content.TrimEnd("`r", "`n"))
        [void]$builder.AppendLine('```')
    }
}

[void]$builder.AppendLine()
[void]$builder.AppendLine("## Local SQLite database snapshots")
if ($databaseFiles.Count -eq 0) {
    [void]$builder.AppendLine("No SQLite database file currently exists in the project. The database will appear here after the backend creates it.")
} else {
    foreach ($database in $databaseFiles) {
        $dbPath = & $relativePath $database.FullName
        $helperPath = Join-Path $PSScriptRoot "export-database-for-ai.mjs"
        $databaseJsonLines = & node $helperPath $database.FullName
        if ($LASTEXITCODE -ne 0) { throw "Failed to export SQLite database: $dbPath" }
        $databaseJson = [string]::Join([Environment]::NewLine, @($databaseJsonLines))
        [void]$builder.AppendLine()
        [void]$builder.AppendLine("------$($database.Name)------")
        [void]$builder.AppendLine("Path: ``$dbPath`` (database contents are represented below; raw binary omitted)")
        [void]$builder.AppendLine('```json')
        [void]$builder.AppendLine($databaseJson)
        [void]$builder.AppendLine('```')
    }
}

[System.IO.File]::WriteAllText($outputFullPath, $builder.ToString(), [System.Text.UTF8Encoding]::new($false))
$outputSize = (Get-Item -LiteralPath $outputFullPath).Length
Write-Host "Created complete project context: $outputFullPath"
Write-Host "Included $($ordinaryFiles.Count) project files and $($databaseFiles.Count) SQLite database(s); sanitized $($envFiles.Count) local .env file(s)."
Write-Host ("Snapshot size: {0:N0} bytes" -f $outputSize)
