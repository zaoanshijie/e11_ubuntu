@echo off
setlocal
title AIUniBOX E11 USB Flasher
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0e11-usb-flasher.ps1" %*
if errorlevel 1 (
  echo.
  echo [e11-usb-flasher] exited with error code %errorlevel%.
  pause
)
endlocal
