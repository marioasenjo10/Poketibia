@echo off
rem Pone el Salon de Torneos en el mapa. Con el servidor cerrado.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0poner-en-mapa.ps1"
timeout /t 15
