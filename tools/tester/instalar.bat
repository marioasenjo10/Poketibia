@echo off
rem Copia al proyecto los archivos de backups\instalar.zip (la copia de lo que habia esta en backups\antes-25-12.zip)
cd /d "%~dp0..\.."
tar -xvf backups\instalar.zip > tools\tester\instalar.log 2>&1
echo resultado %errorlevel% >> tools\tester\instalar.log
