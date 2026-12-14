@echo off
rem Launcher do Arena of Ascendants: procura a build mais nova no GitHub, atualiza e abre o jogo.
rem Sem internet ele abre o jogo que já está na pasta.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0arena_launcher.ps1" %*
if errorlevel 1 pause
