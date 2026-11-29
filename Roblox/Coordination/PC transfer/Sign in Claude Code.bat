@echo off
echo Sign in to Claude Code using your usual Claude account.
echo Complete the sign-in in your browser. This does not start game work.
echo.
"%USERPROFILE%\.local\bin\claude.exe" auth login
echo.
pause
