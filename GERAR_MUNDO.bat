@echo off
setlocal
cd /d "%~dp0"
if not exist .venv\Scripts\python.exe py -3 -m venv .venv
if errorlevel 1 goto fail
.venv\Scripts\python.exe -m pip install -r tools\requirements.txt
if errorlevel 1 goto fail
.venv\Scripts\python.exe tools\generate.py %*
if errorlevel 1 goto fail
echo Nova versao criada. O snapshot anterior foi preservado.
pause
exit /b 0
:fail
echo Erro. O snapshot ativo anterior nao foi substituido.
pause
exit /b 1
