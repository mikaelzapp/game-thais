@echo off
set "GODOT_EXE=%~1"
if not defined GODOT_EXE for /f "delims=" %%G in ('where godot.exe 2^>nul') do if not defined GODOT_EXE set "GODOT_EXE=%%G"
if not defined GODOT_EXE for /f "delims=" %%G in ('powershell -NoProfile -STA -Command "Add-Type -AssemblyName System.Windows.Forms; $d=New-Object System.Windows.Forms.OpenFileDialog; $d.Title='Selecione Godot 4.8 (console.exe para testes)'; $d.Filter='Godot (*.exe)|*.exe'; if($d.ShowDialog() -eq 'OK'){$d.FileName}"') do set "GODOT_EXE=%%G"
if not defined GODOT_EXE exit /b 1
if not exist "%GODOT_EXE%" exit /b 1
exit /b 0
