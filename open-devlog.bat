@echo off
setlocal
set "page=%~dp0devlog\index.html"
if not exist "%page%" (
  echo Falta el diario. Ejecuta node tools/devlog.mjs en la raiz del proyecto.
  exit /b 1
)
if /i "%~1"=="--check" (
  echo "%page%"
  exit /b 0
)
start "" "%page%"
