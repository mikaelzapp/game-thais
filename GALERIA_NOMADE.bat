@echo off
setlocal
cd /d "%~dp0"
call tools\SELECIONAR_GODOT.bat %*
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --headless --editor --import --path "%CD%" > importacao_biblioteca.log 2>&1
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --path "%CD%" res://scenes/debug/nomade_asset_gallery.tscn
