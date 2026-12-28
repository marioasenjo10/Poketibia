@echo off
rem Solo hace falta una vez, despues de git clone: baja los sprites y hace que cada git pull los actualice solo.
cd /d "%~dp0"
git config core.hooksPath .githooks
if errorlevel 1 goto mal
powershell -NoProfile -ExecutionPolicy Bypass -File descargar.ps1
if errorlevel 1 goto mal
echo.
echo Listo. A partir de ahora basta con git pull. Para abrir el juego: jugar.bat
echo Si es la primera vez, sigue con la base de datos y el servidor: SETUP.md
pause
exit /b 0
:mal
echo.
echo No se ha podido terminar. Mira el mensaje de arriba y vuelve a ejecutar instalar.bat
pause
exit /b 1
