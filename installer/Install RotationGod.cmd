@echo off
rem Opens the RotationGod installer. Unzip the whole download first.
if exist "%~dp0RotationGod\Updater\RotationGod.ps1" goto go
echo.
echo   Unzip the download first: right-click the zip, choose Extract All,
echo   then run this file again from the new folder.
echo.
pause
exit /b 1
:go
start "" /min "%SystemRoot%\System32\conhost.exe" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0RotationGod\Updater\RotationGod.ps1"
