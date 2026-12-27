@echo off
rem Igual que poner-dibujos.bat, pero deja Tibia.spr entero. Usalo antes de otra herramienta que anada o cambie dibujos. Con el cliente cerrado.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0poner-dibujos.ps1" -Completo
timeout /t 20
