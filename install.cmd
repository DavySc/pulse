@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set PULSE_CODE=%errorlevel%
if not defined PULSE_QUIET pause
exit /b %PULSE_CODE%
