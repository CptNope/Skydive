@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT_EXE set "GODOT_EXE=%USERPROFILE%\OneDrive\Desktop\Godot_v4.4.1-stable_win64.exe\Godot_v4.4.1-stable_win64.exe"
if not exist "%GODOT_EXE%" (
 echo Open project.godot in Godot 4.4.1 and press F5 to play.
 pause
 exit /b 1
)
if not exist ".godot\imported\15.png-*.ctex" (
 "%GODOT_EXE%" --headless --path "%~dp0." --import
 if errorlevel 1 exit /b 1
)
if /i "%~1"=="--armed-infected" (
 start "Skydive" "%GODOT_EXE%" --path "%~dp0." -- --armed-infected
) else (
 start "Skydive" "%GODOT_EXE%" --path "%~dp0."
)
