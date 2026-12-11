@echo off
rem Keep this file as small as it is: cmd re-reads a batch file while it runs. Future changes go in serve.ps1, not here.
title Log viewer
set RESTARTED=
:again
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1" %RESTARTED%
if errorlevel 9 goto failed
if errorlevel 3 (
  set /a PORT=47798+%errorlevel%
  set RESTARTED=-Restarted -PreferPort %PORT%
  goto again
)
if errorlevel 1 goto failed
goto :eof
:failed
echo.
echo The log viewer could not start. Press any key to close this window.
pause >nul
