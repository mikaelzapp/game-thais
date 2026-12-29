@echo off
setlocal
cd /d "%~dp0"
call "%~dp0tools\SELECIONAR_GODOT.bat" %*
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --headless --editor --import --path "%CD%" > importacao_validacao.log 2>&1
if errorlevel 1 (
  type importacao_validacao.log
  pause
  exit /b 1
)
"%GODOT_EXE%" --headless --path "%CD%" --script res://tests/validate_carpet.gd --quit-after 20000 > validacao_tapete.log 2>&1
set "RESULT=%ERRORLEVEL%"
type validacao_tapete.log
if not "%RESULT%"=="0" goto done
findstr /C:"Falhas tapete: 0" validacao_tapete.log >nul
if errorlevel 1 set "RESULT=1"
findstr /I /C:"ERROR:" validacao_tapete.log >nul
if not errorlevel 1 set "RESULT=1"
:done
echo Codigo de saida: %RESULT%. Confira as amostras e falhas.
pause
exit /b %RESULT%
