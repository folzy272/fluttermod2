@echo off
setlocal
cd /d "%~dp0"
where flutter >nul 2>&1
if errorlevel 1 (
  echo Install Flutter SDK and add its bin folder to PATH.
  pause
  exit /b 1
)
call flutter pub get
if errorlevel 1 goto failed
call flutter run -d windows
if errorlevel 1 goto failed
exit /b 0
:failed
echo Check the messages above and run flutter doctor.
pause
exit /b 1
