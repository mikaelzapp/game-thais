@echo off
setlocal
cd /d "%~dp0"
set "BLENDER_EXE=%~1"
if not defined BLENDER_EXE for /f "delims=" %%G in ('where blender.exe 2^>nul') do if not defined BLENDER_EXE set "BLENDER_EXE=%%G"
if not defined BLENDER_EXE for /f "delims=" %%G in ('powershell -NoProfile -STA -Command "Add-Type -AssemblyName System.Windows.Forms; $d=New-Object System.Windows.Forms.OpenFileDialog; $d.Title='Selecione Blender.exe'; $d.Filter='Blender (blender.exe)|blender.exe'; if($d.ShowDialog() -eq 'OK'){$d.FileName}"') do set "BLENDER_EXE=%%G"
if not defined BLENDER_EXE exit /b 1
"%BLENDER_EXE%" --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools\process_nomade_assets.py
set "RESULT=%ERRORLEVEL%"
echo Codigo de saida: %RESULT%
pause
exit /b %RESULT%
