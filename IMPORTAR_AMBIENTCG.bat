@echo off
setlocal
cd /d "%~dp0"
where py >nul 2>&1
if errorlevel 1 goto python
py -3 -c "import PIL,numpy; import sys; assert sys.version_info >= (3,11)" >nul 2>&1
if errorlevel 1 goto depspy
py -3 tools\import_ambientcg.py %*
goto finish
:depspy
echo Instale as dependencias com: py -3 -m pip install -r tools\requirements.txt
echo Python 3.11 ou superior necessario.
exit /b 1
:python
python -c "import PIL,numpy; import sys; assert sys.version_info >= (3,11)" >nul 2>&1
if errorlevel 1 goto depspython
python tools\import_ambientcg.py %*
goto finish
:depspython
echo Instale Python 3.11+ e execute: python -m pip install -r tools\requirements.txt
exit /b 1
:finish
set "RESULT=%ERRORLEVEL%"
echo Codigo de saida: %RESULT%
if "%~1"=="" pause
exit /b %RESULT%
