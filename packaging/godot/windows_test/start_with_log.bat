@echo off
rem Starts Tet4D and writes tet4d-log.txt beside it.
cd /d "%~dp0"
echo Tet4D is running. This window closes when you quit the game.
"%~dp0Tet4D.exe" --log-file "%~dp0tet4d-log.txt"
rem Windows reports a crash as a negative code, which "if errorlevel 1" misses.
if not "%errorlevel%"=="0" (
  echo.
  echo Tet4D stopped with error %errorlevel%. See tet4d-log.txt in this folder.
  pause
)
