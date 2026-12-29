@echo off
setlocal
cd /d "%~dp0"
call IMPORTAR_AMBIENTCG.bat --enable
if errorlevel 1 exit /b 1
call "%~dp0tools\SELECIONAR_GODOT.bat" %*
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --headless --editor --import --path "%CD%" > importacao_ambientcg.log 2>&1
if errorlevel 1 exit /b 1
findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"ERROR:" importacao_ambientcg.log >nul
if not errorlevel 1 exit /b 1
call IMPORTAR_AMBIENTCG.bat --disable
if errorlevel 1 exit /b 1
"%GODOT_EXE%" --path "%CD%" --rendering-method forward_plus --resolution 1280x720 --script res://tests/validate_nomade.gd --quit-after 20000 -- --ambientcg-capture > comparacao_base_ambientcg.log 2>&1
set "BASE_RESULT=%ERRORLEVEL%"
call IMPORTAR_AMBIENTCG.bat --enable
if errorlevel 1 exit /b 1
if not "%BASE_RESULT%"=="0" goto fail
findstr /C:"Falhas nomade: 0" comparacao_base_ambientcg.log >nul
if errorlevel 1 goto fail
findstr /I /C:"ERROR:" /C:"Shader compilation failed" comparacao_base_ambientcg.log >nul
if not errorlevel 1 goto fail
"%GODOT_EXE%" --path "%CD%" --rendering-method forward_plus --resolution 1280x720 --script res://tests/validate_nomade.gd --quit-after 20000 -- --ambientcg-required --ambientcg-capture > comparacao_pbr_ambientcg.log 2>&1
if errorlevel 1 goto fail
findstr /C:"Falhas nomade: 0" comparacao_pbr_ambientcg.log >nul
if errorlevel 1 goto fail
findstr /I /C:"ERROR:" /C:"Shader compilation failed" comparacao_pbr_ambientcg.log >nul
if not errorlevel 1 goto fail
echo Capturas reais: docs\screenshots\01_6_ambientcg\
pause
exit /b 0
:fail
echo Comparacao falhou. Confira os logs. Perfil ambientCG permanece habilitado.
pause
exit /b 1
