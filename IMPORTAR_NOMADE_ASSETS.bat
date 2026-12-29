@echo off
setlocal
cd /d "%~dp0"
echo Powered by Poly Haven - https://polyhaven.com
py -3 tools\import_nomade_assets.py %*
set "RESULT=%ERRORLEVEL%"
echo Codigo de saida: %RESULT%
pause
exit /b %RESULT%
