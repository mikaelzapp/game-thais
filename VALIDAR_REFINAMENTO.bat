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
"%GODOT_EXE%" --headless --path "%CD%" --script res://tests/validate_refinement.gd --quit-after 12000 > validacao_refinamento.log 2>&1
set "RESULT=%ERRORLEVEL%"
type validacao_refinamento.log
echo Codigo de saida: %RESULT%. Confira Raycasts sob agua e Falhas.
pause
exit /b %RESULT%
