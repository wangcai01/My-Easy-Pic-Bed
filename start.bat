@echo off
setlocal
cd /d "%~dp0"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0start.ps1"
set "EXIT_CODE=%ERRORLEVEL%"
if not "%EXIT_CODE%"=="0" (
    echo.
    echo 启动失败，错误码：%EXIT_CODE%
    echo 请检查 pics-bed-error.log，或从命令提示符运行此脚本查看错误。
    pause
)
exit /b %EXIT_CODE%
