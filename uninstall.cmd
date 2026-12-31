@echo off
rem The goto ends this file but not this line, so that the file can delete itself.
(goto) 2>nul & powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" -Remove %* & if not defined PULSE_QUIET pause
