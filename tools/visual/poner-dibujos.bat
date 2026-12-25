@echo off
rem Pone los dibujos nuevos del mapa. Con el cliente cerrado.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0poner-dibujos.ps1"
timeout /t 20
