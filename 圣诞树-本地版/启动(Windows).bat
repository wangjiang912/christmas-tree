@echo off
cd /d "%~dp0"
title Christmas Tree - local server (close this window to stop)

echo Starting local server...
echo.

set PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1"

rem exit code 1 = fatal error from serve.ps1; 0 / other = normal stop
if errorlevel 1 if not errorlevel 2 goto fallback
goto end

:fallback
echo.
echo Local server failed to start.
echo Opening index.html directly instead: the tree, snow, photo upload and
echo save-image all work, but Edge/Chrome block the camera on local files,
echo so hand gestures will be unavailable. Firefox can open local files
echo with camera access if you need gestures without the server.
start "" "%~dp0index.html"

:end
echo.
pause
