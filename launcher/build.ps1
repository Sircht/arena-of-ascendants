# Windows PowerShell 5.1 ou PowerShell 7, VS Build Tools e NSIS 3.11.
param([string]$Thumbprint = "", [string]$TimestampUrl = "")
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force bin | Out-Null
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$csc = & $vswhere -latest -products '*' -find 'MSBuild\Current\Bin\Roslyn\csc.exe' | Select-Object -First 1
$net = Join-Path ${env:ProgramFiles(x86)} 'Reference Assemblies\Microsoft\Framework\.NETFramework\v4.8'
$nsis = Join-Path ${env:ProgramFiles(x86)} 'NSIS\makensis.exe'
if (!(Test-Path $nsis)) { $nsis = (Get-Command makensis.exe).Source }
if (!$csc -or !(Test-Path "$net\mscorlib.dll")) { throw "Instale VS Build Tools e .NET Framework 4.8 Developer Pack." }
$refs = @('/noconfig','/nostdlib+')
foreach ($name in 'mscorlib','System','System.Core','System.Xml','System.Drawing','System.Windows.Forms','System.Runtime.Serialization','System.IO.Compression','System.IO.Compression.FileSystem') {
    $refs += "/r:$net$name.dll"
}
function Add-ArenaSignature([string]$File) {
    if (!$Thumbprint) { return }
    if (!$TimestampUrl.StartsWith('https://')) { throw "Informe uma URL HTTPS para o carimbo RFC 3161." }
    & signtool.exe sign /sha1 $Thumbprint /fd SHA256 /tr $TimestampUrl /td SHA256 $File
    if ($LASTEXITCODE) { throw "Falha ao assinar $File" }
    & signtool.exe verify /pa /all $File
    if ($LASTEXITCODE) { throw "Assinatura invalida." }
}
& $csc @refs '@launcher.rsp'
if ($LASTEXITCODE) { throw "Falha na compilacao do launcher." }
& $csc @refs '@tests/tests.rsp'
if ($LASTEXITCODE) { throw "Falha na compilacao dos testes." }
& .\bin\Tests.exe
if ($LASTEXITCODE) { throw "Falha nos testes." }
Add-ArenaSignature 'bin\AscendantsLauncher.exe'
& $nsis /INPUTCHARSET UTF8 Setup.nsi
if ($LASTEXITCODE) { throw "Falha no NSIS." }
Add-ArenaSignature 'bin\Arena-Setup-x64.exe'
Compress-Archive -Path 'bin\AscendantsLauncher.exe','README.md' -DestinationPath 'bin\Arena-Portable-x64.zip' -Force
$hashes = foreach ($file in 'Arena-Setup-x64.exe','Arena-Portable-x64.zip','AscendantsLauncher.exe') {
    (Get-FileHash "bin$file" -Algorithm SHA256).Hash.ToLowerInvariant() + '  ' + $file
}
$hashes | Set-Content 'bin\SHA256SUMS.txt' -Encoding ascii
