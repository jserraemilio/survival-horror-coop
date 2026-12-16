@echo off
setlocal
set "file=%~dp0.preview-mode"
set "mode=HEADLESS"
if exist "%file%" (
  findstr /x /c:"PREVIEW" "%file%" >nul && set "mode=PREVIEW"
)
if /i "%~1"=="--status" goto show
if "%mode%"=="PREVIEW" (set "mode=HEADLESS") else (set "mode=PREVIEW")
>"%file%" echo %mode%|| exit /b 1
:show
echo Modo de desarrollo: %mode%
if "%~1"=="" pause
exit /b 0
