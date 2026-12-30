@echo off
setlocal
cd /d "%~dp0"
if not exist project.godot (
  echo Copie o validador para a raiz do projeto Godot.
  exit /b 1
)
call "%~dp0tools\SELECIONAR_GODOT.bat" %*
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --headless --editor --import --path "%CD%" > world_editor_import.log 2>&1
if errorlevel 1 goto fail
findstr /I /C:"Parse Error:" /C:"SCRIPT ERROR:" world_editor_import.log >nul
if not errorlevel 1 goto fail
"%GODOT_EXE%" --headless --path "%CD%" --script res://tests/validate_world_editor.gd > world_editor_validation.log 2>&1
if errorlevel 1 goto fail
findstr /C:"THAIS WORLD EDITOR FAILURES: 0" world_editor_validation.log >nul
if errorlevel 1 goto fail
findstr /I /C:"SCRIPT ERROR:" /C:"ERROR:" world_editor_validation.log >nul
if not errorlevel 1 goto fail
type world_editor_validation.log
pause
exit /b 0
:fail
echo Validacao falhou. Confira world_editor_import.log e world_editor_validation.log.
if exist world_editor_validation.log type world_editor_validation.log
pause
exit /b 1
