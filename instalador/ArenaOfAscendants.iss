; ===================================================================================
;  Arena of Ascendants - instalador Windows (Inno Setup 6)
;  O que mudar sem mexer aqui: config_instalador.iss (nome, pasta, atalhos, arquivos)
;  e textos_instalador.iss (textos PT/EN). Guia: launcher/COMO-TROCAR.md
;
;  O que o instalador faz:
;  - Instala o LAUNCHER e o JOGO em C:\Program Files\Sircht Interactive\Arena of Ascendants\
;    (dá para trocar a pasta; mostra o espaço necessário e o progresso).
;  - Pede administrador só se a pessoa instalar "para todos os usuários" (Program Files).
;    Instalando "só para mim" vai para %LOCALAPPDATA%\Programs, sem administrador.
;  - Dá permissão de escrita aos usuários na pasta do jogo: o launcher atualiza, verifica e
;    repara sozinho depois, sem pedir administrador de novo (como faz a Steam).
;  - Atalhos na área de trabalho e no menu Iniciar apontam para o launcher.
;  - Registra o desinstalador na lista de programas do Windows. Desinstalar apaga a pasta
;    inteira (inclusive o que o launcher baixou depois) e PERGUNTA antes de apagar saves.
;  - Acha o jogo solto de antes (zip portátil) e oferece mover, usar a pasta antiga ou manter.
;
;  Gerar: instalador\gerar_instalador.bat (na mão) ou o workflow da Release (automático).
;  Precisa de build\windows\ (jogo) e build\launcher\ (launcher) exportados antes.
; ===================================================================================

#include "config_instalador.iss"

; Versão e tag chegam do workflow (/DVersaoApp=0.50.72 /DTagBuild=build-72).
#ifndef VersaoApp
  #define VersaoApp "0.50"
#endif
#ifndef TagBuild
  #define TagBuild "local"
#endif
#ifndef PastaBuild
  #define PastaBuild "..\build"
#endif

[Setup]
AppId={#AppId}
AppName={#NomeJogo}
AppVersion={#VersaoApp}
AppVerName={#NomeJogo} ({#TagBuild})
AppPublisher={#Empresa}
AppPublisherURL={#Site}
AppSupportURL={#Site}/issues
AppUpdatesURL={#Site}/releases
AppCopyright=Copyright (C) 2026 {#Empresa}
DefaultDirName={autopf}\{#PastaEmpresa}\{#PastaJogo}
DefaultGroupName={#NomeJogo}
DisableProgramGroupPage=yes
DisableDirPage=no
DisableWelcomePage=no
UsePreviousAppDir=yes
; Atualização por cima: a tarefa do atalho volta ao padrão marcado, não herda
; um desmarque antigo. Assim o atalho que faltou é criado de novo.
UsePreviousTasks=no
OutputDir=saida
OutputBaseFilename={#NomeSetup}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
WizardImageFile=arte\assistente_lateral.bmp,arte\assistente_lateral_2x.bmp
WizardSmallImageFile=arte\assistente_icone.bmp,arte\assistente_icone_2x.bmp
SetupIconFile=..\assets\logo\icone.ico
UninstallDisplayIcon={app}\{#ExeLauncher}
UninstallDisplayName={#NomeJogo}
; Administrador só quando precisa: a pessoa escolhe "todos os usuários" (Program Files,
; pede UAC) ou "só para mim" (sem UAC). Se negar o UAC, o Windows não abre o instalador
; elevado e ela pode rodar de novo escolhendo "só para mim".
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog
; 64 bits ("x64compatible" existe a partir do Inno Setup 6.3; antes era "x64")
#if Ver >= EncodeVer(6,3,0)
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#else
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
#endif
CloseApplications=yes
RestartApplications=no
ShowLanguageDialog=auto
LanguageDetectionMethod=uilanguage
VersionInfoVersion={#VersaoApp}
VersionInfoCompany={#Empresa}
VersionInfoProductName={#NomeJogo}
VersionInfoDescription={#NomeJogo} - instalador
VersionInfoCopyright=Copyright (C) 2026 {#Empresa}
; Assinatura digital (só com certificado de assinatura de código, decisão futura):
; no Inno Setup, Tools > Configure Sign Tools, crie "assinar" e descomente.
;SignTool=assinar

[Languages]
Name: "pt"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

#include "textos_instalador.iss"

[Tasks]
#if AtalhoAreaMarcado == 1
Name: "atalho_area"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
#else
Name: "atalho_area"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
#endif

[Dirs]
; usuários comuns podem gravar aqui: o launcher atualiza sem pedir administrador
Name: "{app}"; Permissions: users-modify

[Files]
Source: "{#PastaBuild}\launcher\{#ExeLauncher}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PastaBuild}\windows\{#ExeJogo}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PastaBuild}\windows\{#PckJogo}"; DestDir: "{app}"; Flags: ignoreversion
; contas em C++ (nativo/LEIA-ME.md)
Source: "{#PastaBuild}\windows\contas.windows.x86_64.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PastaBuild}\windows\versao.txt"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "..\assets\logo\icone.ico"; DestDir: "{app}"; DestName: "{#IconeAtalho}"; Flags: ignoreversion
Source: "{#PastaBuild}\windows\manifesto.json"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist

[INI]
; o launcher lê este arquivo para saber que está instalado (e onde está o desinstalador)
Filename: "{app}\instalacao.ini"; Section: "instalacao"; Key: "pasta"; String: "{app}"
Filename: "{app}\instalacao.ini"; Section: "instalacao"; Key: "desinstalador"; String: "{uninstallexe}"
Filename: "{app}\instalacao.ini"; Section: "instalacao"; Key: "instalador"; String: "{#TagBuild}"

[Icons]
Name: "{group}\{#NomeAtalho}"; Filename: "{app}\{#ExeLauncher}"; WorkingDir: "{app}"; IconFilename: "{app}\{#IconeAtalho}"; Comment: "{#NomeJogo}"
Name: "{group}\{cm:UninstallProgram,{#NomeJogo}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#NomeAtalho}"; Filename: "{app}\{#ExeLauncher}"; WorkingDir: "{app}"; IconFilename: "{app}\{#IconeAtalho}"; Comment: "{#NomeJogo}"; Tasks: atalho_area

[Run]
; abre o launcher como a pessoa (não como administrador)
Filename: "{app}\{#ExeLauncher}"; WorkingDir: "{app}"; Description: "{cm:AbrirLauncher}"; Flags: nowait postinstall skipifsilent runasoriginaluser

[UninstallDelete]
; tudo que o launcher baixou depois (atualizações, .launcher_tmp) também sai
Type: filesandordirs; Name: "{app}"

[Code]
var
  PastaAntiga: String;
  PaginaAntiga: TInputOptionWizardPage;

// Lê "chave=valor" do preferencias.cfg do launcher (formato do Godot: chave="C:/...").
function LerPreferencia(Chave: String): String;
var
  Linhas: TArrayOfString;
  I: Integer;
  L: String;
begin
  Result := '';
  if not LoadStringsFromFile(ExpandConstant('{#PastaConfigLauncher}\preferencias.cfg'), Linhas) then
    exit;
  for I := 0 to GetArrayLength(Linhas) - 1 do
  begin
    L := Trim(Linhas[I]);
    if Pos(Chave + '=', L) = 1 then
    begin
      L := Copy(L, Length(Chave) + 2, Length(L));
      StringChangeEx(L, '"', '', True);
      StringChangeEx(L, '/', '\', True);
      Result := Trim(L);
      exit;
    end;
  end;
end;

// Pasta com o jogo solto (sem instalacao.ini) = instalação antiga do zip portátil.
function PastaAntigaValida(P: String): Boolean;
begin
  Result := (P <> '') and FileExists(AddBackslash(P) + '{#ExeJogo}')
    and not FileExists(AddBackslash(P) + 'instalacao.ini');
end;

function AcharPastaAntiga(): String;
begin
  Result := LerPreferencia('pasta_portatil');
  if PastaAntigaValida(Result) then exit;
  Result := LerPreferencia('pasta_instalacao');
  if PastaAntigaValida(Result) then exit;
  // o instalador rodando de dentro da pasta antiga (baixou o setup e salvou lá)
  Result := ExpandConstant('{src}');
  if PastaAntigaValida(Result) then exit;
  Result := '';
end;

procedure InitializeWizard();
begin
  PastaAntiga := AcharPastaAntiga();
  if PastaAntiga <> '' then
  begin
    PaginaAntiga := CreateInputOptionPage(wpWelcome, CustomMessage('AntigaTitulo'),
      CustomMessage('AntigaSubtitulo'), FmtMessage(CustomMessage('AntigaTexto'), [PastaAntiga]), True, False);
    PaginaAntiga.Add(CustomMessage('AntigaMover'));
    PaginaAntiga.Add(CustomMessage('AntigaUsar'));
    PaginaAntiga.Add(CustomMessage('AntigaManter'));
    PaginaAntiga.SelectedValueIndex := 0;
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  // "Usar a pasta antiga": a página de pasta já vem com ela preenchida
  if PastaAntiga <> '' then
    if (CurPageID = PaginaAntiga.ID) and (PaginaAntiga.SelectedValueIndex = 1) then
      WizardForm.DirEdit.Text := PastaAntiga;
end;

// Apaga só os arquivos do jogo da pasta antiga (lista em config_instalador.iss).
procedure ApagarArquivosAntigos(P: String);
var
  Lista, Nome: String;
  I: Integer;
begin
  Lista := '{#ArquivosAntigos}' + '|';
  while Lista <> '' do
  begin
    I := Pos('|', Lista);
    Nome := Copy(Lista, 1, I - 1);
    Lista := Copy(Lista, I + 1, Length(Lista));
    if Nome <> '' then
      DeleteFile(AddBackslash(P) + Nome);
  end;
  DelTree(AddBackslash(P) + '.launcher_tmp', True, True, True);
end;

// Atualização por cima de instalação existente: se o atalho da área de
// trabalho ou do menu Iniciar sumiu, recria apontando para o launcher,
// com o ícone do mascote. Instalação nova já cria pela seção [Icons].
procedure GarantirAtalhos();
var
  AtalhoArea, AtalhoMenu: String;
begin
  AtalhoArea := ExpandConstant('{autodesktop}\{#NomeAtalho}.lnk');
  if not FileExists(AtalhoArea) then
    CreateShellLink(AtalhoArea, '{#NomeJogo}',
      ExpandConstant('{app}\{#ExeLauncher}'), '', ExpandConstant('{app}'),
      ExpandConstant('{app}\{#IconeAtalho}'), 0, SW_SHOWNORMAL);
  AtalhoMenu := ExpandConstant('{group}\{#NomeAtalho}.lnk');
  if not FileExists(AtalhoMenu) then
    CreateShellLink(AtalhoMenu, '{#NomeJogo}',
      ExpandConstant('{app}\{#ExeLauncher}'), '', ExpandConstant('{app}'),
      ExpandConstant('{app}\{#IconeAtalho}'), 0, SW_SHOWNORMAL);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep <> ssPostInstall then exit;
  GarantirAtalhos();
  if PastaAntiga = '' then exit;
  if (PaginaAntiga.SelectedValueIndex = 0)
    and (CompareText(RemoveBackslash(PastaAntiga), RemoveBackslash(ExpandConstant('{app}'))) <> 0) then
    ApagarArquivosAntigos(PastaAntiga);
end;

// Desinstalar: pergunta antes de apagar saves e configurações (ficam fora da pasta do jogo).
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Saves, Config: String;
begin
  if CurUninstallStep <> usPostUninstall then exit;
  Saves := ExpandConstant('{#PastaSaves}');
  Config := ExpandConstant('{#PastaConfigLauncher}');
  if not DirExists(Saves) and not DirExists(Config) then exit;
  if UninstallSilent() then exit;   // desinstalação silenciosa nunca apaga saves
  if MsgBox(FmtMessage(CustomMessage('ApagarSaves'), [Saves, Config]), mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES then
  begin
    DelTree(Saves, True, True, True);
    DelTree(Config, True, True, True);
  end;
end;
