@echo off
setlocal
cd /d "%~dp0"
call "%~dp0tools\SELECIONAR_GODOT.bat" %*
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --headless --editor --import --path "%CD%" > importacao_nomade.log 2>&1
if errorlevel 1 goto failimport
findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" importacao_nomade.log >nul
if not errorlevel 1 goto failimport
rem Real graphics: no --headless for the local asset bank or shader test.
"%GODOT_EXE%" --path "%CD%" --rendering-method forward_plus --resolution 1280x720 --script res://tests/validate_nomade.gd --quit-after 20000 -- --official-required --ambientcg-required > validacao_nomade_0161.log 2>&1
set "RESULT=%ERRORLEVEL%"
type validacao_nomade_0161.log
if not "%RESULT%"=="0" goto done
findstr /C:"Falhas nomade: 0" validacao_nomade_0161.log >nul
if errorlevel 1 set "RESULT=1"
findstr /I /C:"ERROR:" /C:"Shader compilation failed" validacao_nomade_0161.log >nul
if not errorlevel 1 set "RESULT=1"
:done
echo Codigo de saida: %RESULT%
pause
exit /b %RESULT%
:failimport
type importacao_nomade.log
pause
exit /b 1
