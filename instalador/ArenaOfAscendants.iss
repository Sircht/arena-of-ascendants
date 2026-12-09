; Arena of Ascendants — instalador Windows (Inno Setup 6)
; Criado em 09/12/2026. Não edite os caminhos à mão sem ler o LEIA-ME.md.
;
; Como gerar o setup.exe:
;   1. Exporte o jogo pelo Godot (preset "Windows Desktop") para build\windows\
;      ou rode instalador\gerar_instalador.bat, que faz a exportação e a
;      compilação do instalador em um passo só.
;   2. O instalador sai em instalador\saida\Arena-of-Ascendants-Setup-v0.50.exe
;
; O que o instalador faz: copia o jogo para Arquivos de Programas
; (ou pasta escolhida pelo jogador), cria atalho no Menu Iniciar
; (e na Área de Trabalho, se marcado) e registra a desinstalação
; no Painel de Controle. Não precisa de privilégio de administrador.

#define MyAppName "Arena of Ascendants"
#define MyAppVersion "0.50"
#define MyAppPublisher "Sircht"
#define MyAppExeName "Arena of Ascendants.exe"

[Setup]
AppId={{86B42449-A767-4181-A0F7-2A84087823EF}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
OutputDir=saida
OutputBaseFilename=Arena-of-Ascendants-Setup-v{#MyAppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\{#MyAppExeName}
; Para usar o ícone do jogo no instalador: converta assets\logo\icone.png
; para .ico, salve como assets\logo\icone.ico e descomente a linha abaixo.
;SetupIconFile=..\assets\logo\icone.ico

[Languages]
Name: "portuguese"; MessagesFile: "compiler:Languages\Portuguese.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\build\windows\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
