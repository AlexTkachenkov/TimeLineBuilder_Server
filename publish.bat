@echo off
REM Double-click shortcut (also for Touch Portal). The real logic is in publish.py.
python "%~dp0publish.py" --pause %*
