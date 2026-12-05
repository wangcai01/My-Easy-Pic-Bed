$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$pidFile = Join-Path $root '.pics-bed.pid'
$outLog = Join-Path $root 'pics-bed.log'
$errLog = Join-Path $root 'pics-bed-error.log'

try {
    if (Test-Path $pidFile) {
        $oldId = 0
        [void][int]::TryParse((Get-Content $pidFile -ErrorAction SilentlyContinue), [ref]$oldId)
        if ($oldId -gt 0) {
            $oldProcess = Get-CimInstance Win32_Process -Filter "ProcessId = $oldId" -ErrorAction SilentlyContinue
            if ($oldProcess -and $oldProcess.CommandLine -match 'app\.py') {
                Write-Output "Pic bed appears to be running. PID=$oldId"
                exit 0
            }
        }
        Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
    }

    $python = Get-Command python.exe -ErrorAction SilentlyContinue
    $pythonArgs = @('app.py')
    if (-not $python) {
        $python = Get-Command py.exe -ErrorAction SilentlyContinue
        $pythonArgs = @('-3', 'app.py')
    }
    if (-not $python) {
        throw 'Python was not found. Install Python 3 and add python.exe or py.exe to PATH.'
    }

    $process = Start-Process -FilePath $python.Source -ArgumentList $pythonArgs `
        -WorkingDirectory $root -PassThru -WindowStyle Hidden `
        -RedirectStandardOutput $outLog -RedirectStandardError $errLog
    Set-Content -Path $pidFile -Value $process.Id -Encoding ascii
    Start-Sleep -Seconds 3

    $process.Refresh()
    if ($process.HasExited) {
        Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
        $errorText = if (Test-Path $errLog) { Get-Content $errLog -Raw -ErrorAction SilentlyContinue } else { '(no error log)' }
        throw "Application exited during startup. Exit code $($process.ExitCode).`n$errorText"
    }

    Write-Output "Application started. PID=$($process.Id)"
    Write-Output "Logs: $outLog ; errors: $errLog"
    exit 0
}
catch {
    $_ | Out-String | Add-Content -Path $errLog -Encoding UTF8 -ErrorAction SilentlyContinue
    Write-Error $_
    exit 1
}
