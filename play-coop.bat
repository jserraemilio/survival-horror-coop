@echo off
setlocal
call "%~dp0play.bat" --log-file .godot/coop-host.log -- --local-host
if errorlevel 1 exit /b 1
call "%~dp0play.bat" --log-file .godot/coop-client.log -- --local-client
