@echo off
rem Console version / Konsol surumu
set "WC_SCRIPT=%~dp0WinCleaner.ps1"
net session >nul 2>&1
if %errorlevel% neq 0 (
    rem Elevate PowerShell itself. Elevating this .bat again would repeat the security warning.
    powershell -NoProfile -Command "Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -NoExit -File \"{0}\"' -f $env:WC_SCRIPT)"
    exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%WC_SCRIPT%"
echo.
pause
