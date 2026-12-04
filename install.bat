@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set "EXIT_CODE=%ERRORLEVEL%"
if %EXIT_CODE% neq 0 (
  echo.
  echo Installation failed with exit code %EXIT_CODE%.
)
echo.
pause
exit /b %EXIT_CODE%
