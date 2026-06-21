# 命令行压测
# 用法：
#   .\perf\run-jmeter.ps1
#   .\perf\run-jmeter.ps1 -Plan list-grade-chart
#   .\perf\run-jmeter.ps1 -Plan mixed-read
#   .\perf\run-jmeter.ps1 -Plan all

param(
    [ValidateSet("get-student", "list-grade", "list-grade-name", "list-grade-chart", "mixed-read", "all")]
    [string]$Plan = "get-student"
)

$ErrorActionPreference = "Stop"
$PerfDir = $PSScriptRoot
$JmeterDir = Join-Path $PerfDir "jmeter"
$ResultsDir = Join-Path $PerfDir "results"
New-Item -ItemType Directory -Force -Path $ResultsDir | Out-Null

$Plans = @{
    "get-student"      = "get-student-baseline.jmx"
    "list-grade"       = "list-grade-baseline.jmx"
    "list-grade-name"  = "list-grade-name-baseline.jmx"
    "list-grade-chart" = "list-grade-chart-baseline.jmx"
    "mixed-read"       = "mixed-read-baseline.jmx"
}

$JmeterBin = $null
if ($env:JMETER_HOME) {
    $JmeterBin = Join-Path $env:JMETER_HOME "bin\jmeter.bat"
}
if (-not $JmeterBin -or -not (Test-Path $JmeterBin)) {
    $cmd = Get-Command jmeter -ErrorAction SilentlyContinue
    if ($cmd) { $JmeterBin = $cmd.Source }
}
if (-not $JmeterBin -or -not (Test-Path $JmeterBin)) {
    Write-Host "[ERROR] JMeter not found." -ForegroundColor Red
    exit 1
}

function Run-Plan {
    param([string]$Name)
    $Jmx = Join-Path $JmeterDir $Plans[$Name]
    $Jtl = Join-Path $ResultsDir "$Name.jtl"
    $HtmlReport = Join-Path $ResultsDir "html-report-$Name"
    if (Test-Path $HtmlReport) { Remove-Item $HtmlReport -Recurse -Force }

    Write-Host ""
    Write-Host "=== $Name ===" -ForegroundColor Cyan
    & $JmeterBin -n -t $Jmx -l $Jtl -e -o $HtmlReport
    if ($LASTEXITCODE -ne 0) { throw "JMeter failed: $Name" }
    Write-Host "Report: $HtmlReport\index.html" -ForegroundColor Green
}

$AllPlans = @("get-student", "list-grade", "list-grade-name", "list-grade-chart", "mixed-read")
$ToRun = if ($Plan -eq "all") { $AllPlans } else { @($Plan) }
foreach ($p in $ToRun) { Run-Plan $p }

Write-Host ""
Write-Host "Done. Review perf/results/html-report-*" -ForegroundColor Green
