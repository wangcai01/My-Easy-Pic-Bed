@echo off
setlocal

cd /d "%~dp0"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "$root = '%~dp0'; $pidFile = Join-Path $root '.pics-bed.pid';" ^
  "if (-not (Test-Path $pidFile)) { Write-Output '未找到本项目的 PID 文件；没有执行全局 Python 进程终止。'; exit 0 }" ^
  "$id = 0; [void][int]::TryParse((Get-Content $pidFile -ErrorAction SilentlyContinue), [ref]$id);" ^
  "$proc = Get-CimInstance Win32_Process -Filter ('ProcessId = ' + $id) -ErrorAction SilentlyContinue;" ^
  "if (-not $proc) { Remove-Item $pidFile -Force -ErrorAction SilentlyContinue; Write-Output '应用进程已不存在，已清理 PID 文件。'; exit 0 }" ^
  "if ($proc.CommandLine -notmatch 'app\.py') { Write-Error ('PID ' + $id + ' 当前不是本项目的 app.py 进程；为避免误杀，未停止它。'); exit 1 }" ^
  "Stop-Process -Id $id -ErrorAction Stop;" ^
  "if (Get-Process -Id $id -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 3 }" ^
  "if (Get-Process -Id $id -ErrorAction SilentlyContinue) { Stop-Process -Id $id -Force -ErrorAction Stop }" ^
  "Remove-Item $pidFile -Force -ErrorAction SilentlyContinue; Write-Output ('图床进程已停止，PID=' + $id);"

if errorlevel 1 (
  echo 停止时遇到问题。请检查当前进程和 PID 文件。
  pause
  exit /b 1
)

endlocal
