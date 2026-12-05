$ErrorActionPreference = 'Stop'
$pidFile = Join-Path $PSScriptRoot '.pics-bed.pid'

try {
    if (-not (Test-Path $pidFile)) {
        Write-Output 'No project PID file found; no process was stopped.'
        exit 0
    }

    $processId = 0
    [void][int]::TryParse((Get-Content $pidFile -ErrorAction SilentlyContinue), [ref]$processId)
    if ($processId -le 0) {
        Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
        Write-Output 'Invalid PID file removed.'
        exit 0
    }

    $processInfo = Get-CimInstance Win32_Process -Filter "ProcessId = $processId" -ErrorAction SilentlyContinue
    if (-not $processInfo) {
        Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
        Write-Output 'The application process is not running; stale PID file removed.'
        exit 0
    }

    if ($processInfo.CommandLine -notmatch 'app\.py') {
        throw "PID $processId does not appear to run app.py. Refusing to stop an unrelated process."
    }

    Stop-Process -Id $processId -ErrorAction Stop
    try {
        Wait-Process -Id $processId -Timeout 5 -ErrorAction Stop
    }
    catch {
        Stop-Process -Id $processId -Force -ErrorAction SilentlyContinue
    }

    Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
    Write-Output "Application stopped. PID=$processId"
    exit 0
}
catch {
    Write-Error $_
    exit 1
}
