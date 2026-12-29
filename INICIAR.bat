@echo off
setlocal
cd /d "%~dp0"
call "%~dp0tools\SELECIONAR_GODOT.bat" %*
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --editor --path "%CD%"
