@echo off
rem Vuelve a los dibujos de antes. Con el cliente cerrado.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0poner-dibujos.ps1" -Quitar
timeout /t 20
