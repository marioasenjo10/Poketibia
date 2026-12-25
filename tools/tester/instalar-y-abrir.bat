@echo off
rem Copia al proyecto backups\instalar.zip y abre el servidor original y el cliente. Antes, cerrar los dos.
rem La copia de lo que habia esta en backups\antes-25-12.zip
cd /d "%~dp0..\.."
tar -xvf backups\instalar.zip > tools\tester\instalar.log 2>&1
echo resultado %errorlevel% >> tools\tester\instalar.log
start "" /d "%cd%\bases\pokedashpota1.0" "%cd%\bases\pokedashpota1.0\pokedashpota_win64.exe"
ping -n 26 127.0.0.1 > nul
start "" /d "%cd%\bases\pokedashpota1.0_client" "%cd%\bases\pokedashpota1.0_client\pokedash_OpenGL.exe"
