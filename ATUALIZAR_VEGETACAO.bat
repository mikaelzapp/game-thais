@echo off
setlocal
cd /d "%~dp0"
if not exist project.godot goto fail
if not exist .venv\Scripts\python.exe py -3 -m venv .venv
if errorlevel 1 goto fail
.venv\Scripts\python.exe -m pip install -r tools\requirements.txt
if errorlevel 1 goto fail
.venv\Scripts\python.exe tools\bake_vegetation.py > vegetacao.log 2>&1
if errorlevel 1 goto fail
echo Vegetacao atualizada. Terreno e agua preservados. Confira vegetacao.log.
pause
exit /b 0
:fail
echo Falha na vegetacao. Confira vegetacao.log. Nenhum terreno foi regenerado.
pause
exit /b 1
