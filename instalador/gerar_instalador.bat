@echo off
chcp 65001 >nul
setlocal
title Arena of Ascendants - Gerar instalador
cd /d "%~dp0\.."

echo === 1/3 Exportando o jogo (Godot - Windows Desktop) ===
where godot >nul 2>nul
if %errorlevel% neq 0 (
  echo [ERRO] Godot nao encontrado no PATH.
  echo Instale o Godot 4.7 e os modelos de exportacao
  echo (no editor: Projeto ^> Gerenciar Modelos de Exportacao)
  echo ou exporte pelo editor e rode este .bat de novo.
  pause
  exit /b 1
)
godot --headless --path . --export-release "Windows Desktop" "build\windows\Arena of Ascendants.exe"
if %errorlevel% neq 0 (
  echo [ERRO] Falha na exportacao do Godot.
  pause
  exit /b 1
)
if not exist "build\windows\Arena of Ascendants.exe" (
  echo [ERRO] O .exe nao foi gerado em build\windows\.
  pause
  exit /b 1
)

echo === 2/3 Exportando o launcher (launcher\app) ===
godot --headless --path launcher\app --export-release "Windows Desktop" "%CD%\build\launcher\Arena of Ascendants Launcher.exe"
if not exist "build\launcher\Arena of Ascendants Launcher.exe" (
  echo [ERRO] O launcher nao foi gerado em build\launcher\.
  pause
  exit /b 1
)

echo === 3/3 Gerando o instalador (Inno Setup) ===
set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" (
  echo [ERRO] Inno Setup 6 nao encontrado.
  echo Baixe em https://jrsoftware.org/isdl.php
  echo O jogo exportado esta em build\windows\ - da pra jogar direto pelo .exe.
  pause
  exit /b 1
)
"%ISCC%" "instalador\ArenaOfAscendants.iss"
if %errorlevel% neq 0 (
  echo [ERRO] Falha ao compilar o instalador.
  pause
  exit /b 1
)

echo.
echo PRONTO! Instalador em: instalador\saida\ArenaOfAscendants-Setup.exe
pause
