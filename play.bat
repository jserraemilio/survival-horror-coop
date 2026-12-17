@echo off
setlocal
cd /d "%~dp0" || exit /b 1
set "godot=%LOCALAPPDATA%\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64"
if not exist "%godot%.exe" (
  echo No se encuentra "%godot%.exe"
  exit /b 1
)
if not exist ".godot\imported\survivor_fall.png-*.ctex" (
  "%godot%_console.exe" --path . --headless --import
  if errorlevel 1 exit /b 1
)
start "" "%godot%.exe" --path . %*
