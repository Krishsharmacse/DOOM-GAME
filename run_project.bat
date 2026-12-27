@echo off
setlocal
set GODOT_EXE=%GODOT_EXE%
if "%GODOT_EXE%"=="" set GODOT_EXE=godot
where "%GODOT_EXE%" >nul 2>nul
if errorlevel 1 (
  echo Godot 4.8 was not found. Add godot.exe to PATH or set GODOT_EXE.
  pause
  exit /b 2
)
"%GODOT_EXE%" --path "%~dp0"
