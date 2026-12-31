# Launcher simples (PowerShell) do Arena of Ascendants. O principal agora é o instalador
# (ArenaOfAscendants-Setup.exe) com o launcher gráfico; este fica para quem já usa o .bat.
# 1) Lê a versão instalada em versao.txt (ex.: build-65).
# 2) Pergunta ao GitHub qual é a build mais recente no canal interno do launcher
#    (pré-release de tag fixa "atualizacao" em Sircht/arena-of-ascendants; a Release
#    pública mais nova só traz o instalador para o jogador e serve de reserva).
# 3) Se houver uma mais nova, baixa o ArenaOfAscendants-windows.zip e troca os ficheiros da pasta.
# 4) Abre "Arena of Ascendants.exe".
# Sem internet, ou se o GitHub não responder, abre direto o jogo instalado.
# Uso: "Iniciar Arena of Ascendants.bat"  (ou: -SoAbrir para não procurar atualização)
param([switch]$SoAbrir)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Repo = "Sircht/arena-of-ascendants"
$Asset = "ArenaOfAscendants-windows.zip"
$Pasta = $PSScriptRoot
$Exe = Join-Path $Pasta "Arena of Ascendants.exe"
$ArqVersao = Join-Path $Pasta "versao.txt"
# Build completa (com os packs licenciados, docs/BUILD_COMPLETA.md) traz edicao.txt = completo:
# atualiza pelo zip completo da Release quando ele existir, para não perder os packs.
$ArqEdicao = Join-Path $Pasta "edicao.txt"
$AssetCompleto = "ArenaOfAscendants-windows-completo.zip"

function Abrir-Jogo {
    if (-not (Test-Path $Exe)) {
        Write-Host "Nao encontrei '$Exe'. Baixe a Release em https://github.com/$Repo/releases/latest" -ForegroundColor Red
        exit 1
    }
    Start-Process -FilePath $Exe -WorkingDirectory $Pasta
    exit 0
}

$local = ""
if (Test-Path $ArqVersao) { $local = (Get-Content $ArqVersao -Raw).Trim() }
Write-Host "Arena of Ascendants - versao instalada: $(if ($local) { $local } else { 'desconhecida' })"
if ($SoAbrir) { Abrir-Jogo }

$Cabecalhos = @{ "User-Agent" = "ArenaLauncher" }
$nova = ""
# Link direto, sem API do GitHub (limite de 60 consultas/hora sem login).
$BaseCanal = "https://github.com/$Repo/releases/download/atualizacao"
try {
    $dados = Invoke-RestMethod -Uri "$BaseCanal/atualizacao.json" -Headers $Cabecalhos -TimeoutSec 15
    $nova = [string]$dados.build
} catch {
    Write-Host "Sem resposta do GitHub ($($_.Exception.Message)). Abrindo a versao instalada."
    Abrir-Jogo
}
if ((Test-Path $ArqEdicao) -and ((Get-Content $ArqEdicao -Raw).Trim() -eq "completo")) {
    Write-Host "A $nova ainda nao tem a versao completa. Abrindo a versao instalada."
    Abrir-Jogo
}
$url = "$BaseCanal/$Asset"
if (-not $nova) { Write-Host "Canal sem build. Abrindo a versao instalada."; Abrir-Jogo }
if ($nova -eq $local -and (Test-Path $Exe)) { Write-Host "Ja esta na versao mais nova ($nova)."; Abrir-Jogo }

Write-Host "Atualizando de '$local' para '$nova'..."
$tmp = Join-Path $env:TEMP ("arena_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $zip = Join-Path $tmp $Asset
    Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing -Headers @{ "User-Agent" = "ArenaLauncher" }
    $dest = Join-Path $tmp "novo"
    Expand-Archive -Path $zip -DestinationPath $dest -Force
    if (-not (Test-Path (Join-Path $dest "Arena of Ascendants.exe"))) { throw "o zip nao tem o executavel" }
    # o jogo aberto trava o .exe/.pck: pede para fechar antes de trocar
    while (Get-Process -Name "Arena of Ascendants" -ErrorAction SilentlyContinue) {
        Write-Host "Feche o jogo para atualizar (tento de novo em 3 s)..."
        Start-Sleep -Seconds 3
    }
    Copy-Item -Path (Join-Path $dest "*") -Destination $Pasta -Recurse -Force
    # a tag da Release manda (zips antigos não traziam versao.txt)
    Set-Content -Path $ArqVersao -Value $nova
    Write-Host "Atualizado para $nova." -ForegroundColor Green
    if (-not (Test-Path (Join-Path $Pasta "Arena of Ascendants Launcher.exe"))) {
        Write-Host "Novo: instalador do Arena of Ascendants com launcher, atalhos e desinstalador. Baixe em https://github.com/$Repo/releases/latest/download/ArenaOfAscendants-Setup.exe" -ForegroundColor Cyan
    }
} catch {
    Write-Host "Nao consegui atualizar: $($_.Exception.Message). Abrindo a versao instalada." -ForegroundColor Yellow
} finally {
    Remove-Item -Path $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
Abrir-Jogo
