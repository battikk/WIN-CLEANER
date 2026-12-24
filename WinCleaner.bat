@echo off
rem Opens the WinCleaner window as administrator / WinCleaner penceresini yonetici olarak acar
set "WC_SCRIPT=%~dp0app\WinCleaner.GUI.ps1"
net session >nul 2>&1
if %errorlevel% neq 0 (
    rem Elevate PowerShell itself. Elevating this .bat again would repeat the security warning.
    powershell -NoProfile -Command "Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"{0}\"' -f $env:WC_SCRIPT)"
    exit /b
)
start "" powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%WC_SCRIPT%"
