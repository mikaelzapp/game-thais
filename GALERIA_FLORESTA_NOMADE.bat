@echo off
setlocal
cd /d "%~dp0"
call "%~dp0tools\SELECIONAR_GODOT.bat" "%~1"
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --path "%CD%" --rendering-method forward_plus --resolution 1920x1080 res://scenes/debug/forest_gallery.tscn
exit /b %errorlevel%
