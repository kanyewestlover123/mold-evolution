@echo off
rem Double-click this to work on Siege Engine.
rem It opens the game in Roblox Studio and starts Rojo, which pushes code changes into Studio live.
rem Keep this window open while you work. Close it when you're done.

cd /d "%~dp0"
set "ROJO=%USERPROFILE%\Documents\Codex\Roblox-collaboration\TransferTools\rojo.exe"
if not exist "%ROJO%" (
  echo Bundled Rojo is missing. Ask Codex to check the PC setup.
  pause
  exit /b 1
)

if exist "SiegeEngine.rbxl" start "" "SiegeEngine.rbxl"

echo.
echo  In Studio: open the Plugins tab, click Rojo, then click Connect.
echo.
"%ROJO%" serve default.project.json
pause
