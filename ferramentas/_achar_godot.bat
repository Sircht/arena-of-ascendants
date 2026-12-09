@echo off
rem Acha o executavel do Godot e guarda o caminho em godot_path.txt (so pergunta uma vez).
set "GODOT="
if exist "%~dp0godot_path.txt" set /p GODOT=<"%~dp0godot_path.txt"
if defined GODOT set "GODOT=%GODOT:"=%"
if defined GODOT if exist "%GODOT%" goto :fim
set "GODOT="
for %%D in ("%~dp0..\.." "%USERPROFILE%\Downloads" "%USERPROFILE%\Desktop" "%OneDrive%\Desktop" "C:\Godot" "%ProgramFiles%\Godot" "%LOCALAPPDATA%\Programs") do (
  if not defined GODOT for /f "delims=" %%G in ('dir /b /s "%%~D\Godot*console*.exe" 2^>nul') do if not defined GODOT set "GODOT=%%G"
)
if not defined GODOT for /f "delims=" %%G in ('where godot 2^>nul') do if not defined GODOT set "GODOT=%%G"
if not defined GODOT (
  echo.
  echo Nao achei o Godot automaticamente.
  echo Arraste o arquivo Godot_v4.7-stable_win64_console.exe para esta janela e aperte ENTER:
  set /p GODOT=
)
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
  echo Caminho invalido: %GODOT%
  set "GODOT="
  goto :eof
)
> "%~dp0godot_path.txt" echo %GODOT%
:fim
echo Usando Godot: %GODOT%
