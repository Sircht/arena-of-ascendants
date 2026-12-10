@echo off
chcp 65001 >nul
title Arena - relatorio das cartas
call "%~dp0_achar_godot.bat"
if not defined GODOT goto :fim
echo.
set "N=40"
set /p N=Quantas partidas de todos contra todos? (ENTER = 40): 
set "J=8"
set /p J=Quantos jogadores por partida, 4 a 10? (ENTER = 8): 
echo.
"%GODOT%" --headless --path "%~dp0.." --script res://ferramentas/balancear_cartas.gd -- --partidas %N% --jogadores %J%
echo.
echo O relatorio tambem foi salvo em relatorios\cartas.txt (e .csv para abrir no Excel).
start "" notepad "%~dp0..\relatorios\cartas.txt"
:fim
pause
