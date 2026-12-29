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
"%GODOT_EXE%" --headless --path "%CD%" --script res://tests/validate_vegetation.gd --quit-after 12000 > validacao_vegetacao.log 2>&1
set "RESULT=%ERRORLEVEL%"
type validacao_vegetacao.log
echo Codigo de saida: %RESULT%. Confira Raycasts e Falhas de vegetacao.
pause
exit /b %RESULT%
