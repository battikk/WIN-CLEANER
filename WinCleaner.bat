@echo off
rem Opens the WinCleaner window as administrator / WinCleaner penceresini yonetici olarak acar
rem PowerShell is started hidden, so no console flashes before the window opens.
rem It is elevated directly: elevating this .bat again would repeat the security warning.
set "WC_SCRIPT=%~dp0app\WinCleaner.GUI.ps1"
powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -WindowStyle Hidden -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"{0}\"' -f $env:WC_SCRIPT)"
