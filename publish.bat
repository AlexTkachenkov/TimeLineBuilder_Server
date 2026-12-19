@echo off
REM Double-click to rebuild cards, commit and push. Pass a message: publish.bat "Add page"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0publish.ps1" %*
pause
