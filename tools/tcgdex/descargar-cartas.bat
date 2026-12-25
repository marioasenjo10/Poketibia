@echo off
rem Baja las cartas TCG (datos e imagenes) de TCGdex. Se puede repetir: solo baja lo que falte.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0descargar-cartas.ps1" %*
pause
