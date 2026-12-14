@echo off
cd /d "%~dp0"
if not exist work mkdir work
start "" "%~dp0runtime\Godot_v4.7.2-stable_win64.exe" --path "%~dp0game" --rendering-method gl_compatibility --log-file "%~dp0work\oyun-dusuk.log"
exit /b
