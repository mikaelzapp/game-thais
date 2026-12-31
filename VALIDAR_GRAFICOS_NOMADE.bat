@echo off
setlocal
cd /d "%~dp0"
set "PYTHONUTF8=1"
set "PYTHONDONTWRITEBYTECODE=1"
set "PYTHON_EXE=python"
if exist "%~dp0..\nomade_tools_0161\py\Scripts\python.exe" set "PYTHON_EXE=%~dp0..\nomade_tools_0161\py\Scripts\python.exe"
if /I "%~1"=="--verify-only" goto verify
set "ENGINE=%~1"
if not defined ENGINE if exist "%~dp0..\..\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" set "ENGINE=%~dp0..\..\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
call "%~dp0tools\SELECIONAR_GODOT.bat" "%ENGINE%"
if errorlevel 1 exit /b 1
"%PYTHON_EXE%" -B "tools\validate_graphics_018.py" --godot "%GODOT_EXE%" %2 %3
exit /b %errorlevel%
:verify
"%PYTHON_EXE%" -B "tools\validate_graphics_018.py" --verify-only
exit /b %errorlevel%
