@echo off
chcp 65001 >nul
title Arena - teste automatico
call "%~dp0_achar_godot.bat"
if not defined GODOT goto :fim
echo.
echo Rodando teste: scripts, balance.json e partidas bot x bot...
"%GODOT%" --headless --path "%~dp0.." --script res://ferramentas/testar.gd
:fim
echo.
pause
