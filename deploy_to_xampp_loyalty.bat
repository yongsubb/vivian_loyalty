@echo off
setlocal

echo ============================================
echo   Deploy Vivian Loyalty App to XAMPP
echo ============================================
echo.

cd /d "%~dp0"

echo [1/3] Building Flutter web (base-href: /loyalty/)...
flutter build web --release --base-href "/loyalty/"
if errorlevel 1 (
  echo.
  echo Build failed.
  pause
  exit /b 1
)

echo.
echo [2/3] Ensuring deploy folder exists: C:\xampp\htdocs\loyalty
if not exist "C:\xampp\htdocs\loyalty" mkdir "C:\xampp\htdocs\loyalty"

echo.
echo [3/3] Copying build output to XAMPP (mirror)...
robocopy "build\web" "C:\xampp\htdocs\loyalty" /MIR /R:2 /W:1
set RC=%ERRORLEVEL%
REM Robocopy uses bitmask exit codes. 0-7 are success; 8+ indicates failure.
if %RC% GEQ 8 (
  echo.
  echo Copy failed (robocopy exit code: %RC%).
  pause
  exit /b %RC%
)

echo.
echo Done.
echo Open: http://localhost/loyalty/
echo.
pause
