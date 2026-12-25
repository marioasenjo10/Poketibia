@echo off
rem Saca a monturas.txt que Pokemon se montan y con que dibujo (solo lee)
cd /d "%~dp0..\..\bases\pokedashpota1.0\data\monster\Pokes1"
findstr /i "monster.name look.type flyable rideable surfable" *.xml > "%~dp0monturas.txt"
