@echo off
setlocal
cd /d "%~dp0"
set "PYTHONUTF8=1"
set "PYTHONDONTWRITEBYTECODE=1"
set "PYTHON_EXE=python"
if exist "%~dp0..\nomade_tools_0161\py\Scripts\python.exe" set "PYTHON_EXE=%~dp0..\nomade_tools_0161\py\Scripts\python.exe"
if /I "%~1"=="--verify-only" goto verify
call "%~dp0tools\SELECIONAR_GODOT.bat" "%~1"
if errorlevel 1 exit /b 1
"%PYTHON_EXE%" -B "tools\validate_forest_017a.py" --godot "%GODOT_EXE%"
exit /b %errorlevel%
:verify
"%PYTHON_EXE%" -B "tools\validate_forest_017a.py" --verify-only
exit /b %errorlevel%
