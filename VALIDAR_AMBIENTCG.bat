@echo off
setlocal
cd /d "%~dp0"
call IMPORTAR_AMBIENTCG.bat --verify
if errorlevel 1 exit /b 1
call "%~dp0tools\SELECIONAR_GODOT.bat" %*
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --headless --editor --import --path "%CD%" > importacao_ambientcg.log 2>&1
if errorlevel 1 goto fail
findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"ERROR:" importacao_ambientcg.log >nul
if not errorlevel 1 goto fail
"%GODOT_EXE%" --path "%CD%" --rendering-method forward_plus --resolution 1280x720 --script res://tests/validate_nomade.gd --quit-after 20000 -- --ambientcg-required --ambientcg-capture > validacao_ambientcg.log 2>&1
set "RESULT=%ERRORLEVEL%"
type validacao_ambientcg.log
if not "%RESULT%"=="0" goto done
findstr /C:"Falhas nomade: 0" validacao_ambientcg.log >nul
if errorlevel 1 set "RESULT=1"
findstr /I /C:"ERROR:" /C:"Shader compilation failed" validacao_ambientcg.log >nul
if not errorlevel 1 set "RESULT=1"
:done
echo Codigo de saida: %RESULT%
pause
exit /b %RESULT%
:fail
type importacao_ambientcg.log
pause
exit /b 1
