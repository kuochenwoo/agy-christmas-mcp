@echo off
setlocal EnableExtensions

set "PYTHONUTF8=1"
set "PYTHONUNBUFFERED=1"
set "SCRIPT_DIR=%~dp0"

if defined CHRISTMAS_CHAT_PYTHON (
  "%CHRISTMAS_CHAT_PYTHON%" -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>&1
  if not errorlevel 1 (
    "%CHRISTMAS_CHAT_PYTHON%" -X utf8 -u "%SCRIPT_DIR%christmas_server.py" %*
    exit /b %ERRORLEVEL%
  )
)

where py >nul 2>&1
if not errorlevel 1 (
  py -3 -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>&1
  if not errorlevel 1 (
    py -3 -X utf8 -u "%SCRIPT_DIR%christmas_server.py" %*
    exit /b %ERRORLEVEL%
  )
)

for %%P in (
  "python"
  "python3"
  "%USERPROFILE%\anaconda3\python.exe"
  "%USERPROFILE%\miniconda3\python.exe"
  "%USERPROFILE%\miniforge3\python.exe"
  "C:\ProgramData\anaconda3\python.exe"
  "C:\ProgramData\miniconda3\python.exe"
) do (
  "%%~P" -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>&1
  if not errorlevel 1 (
    "%%~P" -X utf8 -u "%SCRIPT_DIR%christmas_server.py" %*
    exit /b %ERRORLEVEL%
  )
)

echo [christmas-chat] Error: Python 3.8+ not found. Please install Python 3 from https://www.python.org/downloads/ >&2
exit /b 1
