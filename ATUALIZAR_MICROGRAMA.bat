@echo off
setlocal
cd /d "%~dp0"
if not exist project.godot goto fail
if not exist .venv\Scripts\python.exe py -3 -m venv .venv
if errorlevel 1 goto fail
.venv\Scripts\python.exe -m pip install -r tools\requirements.txt
if errorlevel 1 goto fail
.venv\Scripts\python.exe tools\bake_micrograss.py > micrograma_bake.log 2>&1
if errorlevel 1 goto fail
echo Indice atualizado. Nenhum terreno, agua ou snapshot foi sobrescrito.
pause
exit /b 0
:fail
echo Falha no indice. Confira micrograma_bake.log.
pause
exit /b 1
