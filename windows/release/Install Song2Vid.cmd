@echo off
rem Installs Song2Vid for this Windows user. No administrator rights; PATH is not changed.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Song2Vid\resources\setup\install.ps1"
pause
