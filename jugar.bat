@echo off
rem Abre el juego. Antes comprueba que los sprites son los de esta version y, si no, los baja.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File descargar.ps1 -Auto
if errorlevel 1 pause
cd bases\pokedashpota1.0_client
if not exist data\things\1098\Tibia.spr goto falta
start "" pokedash_OpenGL.exe
exit /b 0
:falta
echo Faltan los sprites (Tibia.spr): ejecuta instalar.bat
pause
exit /b 1
