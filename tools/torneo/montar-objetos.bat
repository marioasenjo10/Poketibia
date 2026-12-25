@echo off
rem Pone los objetos del salon de torneos en el juego. Con el cliente y el servidor cerrados.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0montar-objetos.ps1"
timeout /t 20
