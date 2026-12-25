@echo off
cd /d "%~dp0"
if not exist build\web\index.html (
  call flutter build web --release --no-web-resources-cdn
  if errorlevel 1 (
    pause
    exit /b 1
  )
)
node servidor.mjs --abrir
if errorlevel 1 pause
