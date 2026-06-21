# MySQL seed data for load testing
# Usage:
#   .\perf\run-seed.ps1
#   .\perf\run-seed.ps1 -VerifyOnly
#   .\perf\run-seed.ps1 -CleanupOnly
# Env: PERF_DB_HOST / PERF_DB_USER / PERF_DB_PASSWORD / PERF_DB_NAME

param(
    [switch]$VerifyOnly,
    [switch]$CleanupOnly
)

$ErrorActionPreference = "Stop"
$PerfDir = $PSScriptRoot

$DbHost = if ($env:PERF_DB_HOST) { $env:PERF_DB_HOST } else { "localhost" }
$DbUser = if ($env:PERF_DB_USER) { $env:PERF_DB_USER } else { "root" }
$DbPassword = if ($env:PERF_DB_PASSWORD) { $env:PERF_DB_PASSWORD } else { "980617" }
$DbName = if ($env:PERF_DB_NAME) { $env:PERF_DB_NAME } else { "liuxianglitian" }

$Mysql = "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
if (-not (Test-Path $Mysql)) {
    $cmd = Get-Command mysql -ErrorAction SilentlyContinue
    if ($cmd) { $Mysql = $cmd.Source }
}
if (-not (Test-Path $Mysql)) {
    Write-Host "[ERROR] mysql client not found." -ForegroundColor Red
    exit 1
}

function Invoke-SqlFile {
    param([string]$FilePath)
    Write-Host "[SQL] $FilePath" -ForegroundColor Cyan
    Get-Content -Path $FilePath -Raw -Encoding UTF8 | & $Mysql -h $DbHost -u $DbUser "-p$DbPassword" $DbName
    if ($LASTEXITCODE -ne 0) { throw "SQL failed: $FilePath" }
}

Write-Host "Database: ${DbUser}@${DbHost}/${DbName}" -ForegroundColor Yellow

if ($CleanupOnly) {
    Invoke-SqlFile (Join-Path $PerfDir "seed-cleanup.sql")
    Write-Host "[OK] Cleanup done." -ForegroundColor Green
    exit 0
}

if (-not $VerifyOnly) {
    Invoke-SqlFile (Join-Path $PerfDir "seed-load-data.sql")
    Write-Host "[OK] Seed data loaded." -ForegroundColor Green
}

Invoke-SqlFile (Join-Path $PerfDir "seed-verify.sql")

Write-Host ""
Write-Host "Manual review checklist:" -ForegroundColor Yellow
Write-Host "  students_total        ~ 10001"
Write-Host "  scores_total          ~ 44004"
Write-Host "  perf_students         = 10000"
Write-Host "  match_count           ~ 10000"
Write-Host ""
Write-Host "Next: start backend with perf profile, then run JMeter." -ForegroundColor Green
