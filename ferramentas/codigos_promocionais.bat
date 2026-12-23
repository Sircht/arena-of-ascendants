@echo off
chcp 65001 >nul
title Arena - codigos promocionais
call "%~dp0_achar_godot.bat"
if not defined GODOT goto :fim
"%GODOT%" --path "%~dp0.." --script res://ferramentas/codigos_admin/abrir.gd
:fim
