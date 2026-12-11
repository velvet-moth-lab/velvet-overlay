@echo off
title Log viewer
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1" %*
if errorlevel 1 (
  echo.
  echo The log viewer could not start. Press any key to close this window.
  pause >nul
)
