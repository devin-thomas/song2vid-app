@echo off
rem Removes Song2Vid and its Start menu shortcut. Your videos and settings stay.
cd /d "%TEMP%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0resources\setup\uninstall.ps1" & pause & exit /b
