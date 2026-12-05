@echo off
setlocal

rem Always run from the project directory, regardless of how this file is launched.
cd /d "%~dp0"

set "PID_FILE=%~dp0.pics-bed.pid"
set "OUT_LOG=%~dp0pics-bed.log"
set "ERR_LOG=%~dp0pics-bed-error.log"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "$root = '%~dp0';" ^
  "$pidFile = Join-Path $root '.pics-bed.pid';" ^
  "$outLog = Join-Path $root 'pics-bed.log';" ^
  "$errLog = Join-Path $root 'pics-bed-error.log';" ^
  "if (Test-Path $pidFile) {" ^
  "  $oldId = 0; [void][int]::TryParse((Get-Content $pidFile -ErrorAction SilentlyContinue), [ref]$oldId);" ^
  "  $old = Get-CimInstance Win32_Process -Filter ('ProcessId = ' + $oldId) -ErrorAction SilentlyContinue;" ^
  "  if ($old -and $old.CommandLine -match 'app\.py') { Write-Output ('图床似乎已在运行，PID=' + $oldId); exit 0 }" ^
  "  Remove-Item $pidFile -Force -ErrorAction SilentlyContinue;" ^
  "}" ^
  "$python = Get-Command python.exe -ErrorAction SilentlyContinue; $args = @('app.py');" ^
  "if (-not $python) { $python = Get-Command py.exe -ErrorAction SilentlyContinue; $args = @('-3', 'app.py') }" ^
  "if (-not $python) { Write-Error '找不到 Python。请安装 Python 3 并确保 python 或 py 在 PATH 中。'; exit 1 }" ^
  "$proc = Start-Process -FilePath $python.Source -ArgumentList $args -WorkingDirectory $root -PassThru -WindowStyle Hidden -RedirectStandardOutput $outLog -RedirectStandardError $errLog;" ^
  "Set-Content -Path $pidFile -Value $proc.Id -Encoding ascii; Start-Sleep -Seconds 2;" ^
  "if ($proc.HasExited) { Remove-Item $pidFile -Force -ErrorAction SilentlyContinue; Write-Error ('应用启动失败，退出码 ' + $proc.ExitCode + '。请查看 pics-bed-error.log'); exit 1 }" ^
  "Write-Output ('图床已启动，PID=' + $proc.Id); Write-Output ('标准输出：' + $outLog); Write-Output ('错误日志：' + $errLog);"

if errorlevel 1 (
  echo 启动失败。请确认已安装 Python 和 Flask，并检查错误日志。
  pause
  exit /b 1
)

echo 启动命令已执行。首次启动请检查 pics-bed-error.log 确认服务正常。
endlocal
