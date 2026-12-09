@echo off
chcp 65001 >nul
title Arena - relatorio de balanceamento
call "%~dp0_achar_godot.bat"
if not defined GODOT goto :fim
echo.
set "N=20"
set /p N=Quantas partidas por confronto? (ENTER = 20): 
set "MODO=ambos"
set /p MODO=Modo: 1x1, 3x3 ou ambos? (ENTER = ambos): 
set "DIF=2"
set /p DIF=Dificuldade dos bots 0, 1 ou 2? (ENTER = 2): 
echo.
"%GODOT%" --headless --path "%~dp0.." --script res://ferramentas/balancear.gd -- --partidas %N% --modo %MODO% --dificuldade %DIF%
echo.
echo O relatorio tambem foi salvo em relatorios\balanceamento.txt (e .csv para abrir no Excel).
start "" notepad "%~dp0..\relatorios\balanceamento.txt"
:fim
pause
