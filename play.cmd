@echo off
rem Запуск «Чёрной Иконы» из исходников на Godot 4.5.1.
if "%GODOT%"=="" set "GODOT=%LOCALAPPDATA%\Temp\gemmine-godot-4.5.1\Godot_v4.5.1-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot 4.5.1 not found: "%GODOT%"
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0."
