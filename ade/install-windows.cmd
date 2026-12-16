@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set "install_exit=%errorlevel%"
if not "%install_exit%"=="0" echo Falha na instalacao. Codigo: %install_exit%
pause
exit /b %install_exit%
