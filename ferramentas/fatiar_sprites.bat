@echo off
chcp 65001 >nul
title Arena - fatiar sprite sheet
rem Arraste a imagem da folha de sprites em cima deste arquivo.
call "%~dp0_achar_godot.bat"
if not defined GODOT goto :fim
set "IMG=%~1"
if "%IMG%"=="" set /p IMG=Arraste a imagem da folha de sprites aqui e aperte ENTER: 
set "IMG=%IMG:"=%"
set "COLS=4"
set /p COLS=Quantas colunas tem a folha? (ENTER = 4): 
set "ROWS=1"
set /p ROWS=Quantas linhas? (ENTER = 1): 
set "CLS=novo"
set /p CLS=Pasta do personagem em assets (ex.: war, arc, mag, dk ou um nome novo): 
set "NOMES="
set /p NOMES=Nomes dos quadros separados por virgula, na ordem (ex.: idle,run1,run2,run3,run4) ou ENTER para frame1, frame2...: 
set "FUNDO=auto"
set /p FUNDO=Fundo: auto (pega a cor do canto), nenhum (ja e transparente) ou cor tipo #ffffff (ENTER = auto): 
"%GODOT%" --headless --path "%~dp0.." --script res://ferramentas/fatiar_sprites.gd -- --img "%IMG%" --colunas %COLS% --linhas %ROWS% --classe %CLS% --nomes "%NOMES%" --fundo %FUNDO%
:fim
echo.
pause
