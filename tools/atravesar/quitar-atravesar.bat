@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0atravesar.ps1" -Quitar
timeout /t 8
