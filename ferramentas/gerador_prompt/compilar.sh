#!/bin/sh
# Gera o .exe de Windows em build/ (precisa de Go; funciona em Linux, Mac e Windows com Git Bash).
set -e
cd "$(dirname "$0")"
# ícone do jogo dentro do .exe
go run github.com/akavel/rsrc@v0.10.2 -arch amd64 -ico ../../assets/logo/icone.ico -o rsrc_windows_amd64.syso
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-H windowsgui -s -w" -o build/GeradorDePrompt.exe .
rm rsrc_windows_amd64.syso
echo "pronto: $(pwd)/build/GeradorDePrompt.exe"
