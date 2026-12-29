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
"%GODOT_EXE%" --headless --path "%CD%" --script res://tests/validate_micrograss.gd --quit-after 12000 > validacao_micrograma.log 2>&1
set "RESULT=%ERRORLEVEL%"
type validacao_micrograma.log
if not "%RESULT%"=="0" goto done
findstr /C:"Falhas micrograma: 0" validacao_micrograma.log >nul
if errorlevel 1 set "RESULT=1"
:done
echo Codigo de saida: %RESULT%. Confira as amostras e falhas.
pause
exit /b %RESULT%
