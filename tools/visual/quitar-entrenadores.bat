@echo off
rem Vuelve a los entrenadores y bicis de antes; el mapa se queda como esta. Con el cliente cerrado.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0poner-dibujos.ps1" -SinEntrenadores
timeout /t 20
