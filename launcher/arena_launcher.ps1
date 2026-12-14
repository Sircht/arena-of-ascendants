# Launcher do Arena of Ascendants (Windows).
# 1) Lê a versão instalada em versao.txt (ex.: build-65).
# 2) Pergunta ao GitHub qual é a Release mais recente (Sircht/arena-of-ascendants).
# 3) Se houver uma mais nova, baixa o ArenaOfAscendants-windows.zip e troca os ficheiros da pasta.
# 4) Abre "Arena of Ascendants.exe".
# Sem internet, ou se o GitHub não responder, abre direto o jogo instalado.
# Uso: "Iniciar Arena.bat"  (ou: -SoAbrir para não procurar atualização)
param([switch]$SoAbrir)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Repo = "Sircht/arena-of-ascendants"
$Asset = "ArenaOfAscendants-windows.zip"
$Pasta = $PSScriptRoot
$Exe = Join-Path $Pasta "Arena of Ascendants.exe"
$ArqVersao = Join-Path $Pasta "versao.txt"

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

try {
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" `
        -Headers @{ "User-Agent" = "ArenaLauncher"; "Accept" = "application/vnd.github+json" } -TimeoutSec 15
} catch {
    Write-Host "Sem resposta do GitHub ($($_.Exception.Message)). Abrindo a versao instalada."
    Abrir-Jogo
}

$nova = [string]$rel.tag_name
$url = ($rel.assets | Where-Object { $_.name -eq $Asset } | Select-Object -First 1).browser_download_url
if (-not $nova -or -not $url) { Write-Host "Release sem o $Asset. Abrindo a versao instalada."; Abrir-Jogo }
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
} catch {
    Write-Host "Nao consegui atualizar: $($_.Exception.Message). Abrindo a versao instalada." -ForegroundColor Yellow
} finally {
    Remove-Item -Path $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
Abrir-Jogo
