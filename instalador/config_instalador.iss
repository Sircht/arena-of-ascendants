; ===================================================================================
;  CONFIGURAÇÃO DO INSTALADOR - Arena of Ascendants
;  Mude aqui nome, pasta, atalhos e arquivos sem mexer no ArenaOfAscendants.iss.
;  Textos em português e inglês: instalador/textos_instalador.iss
;  Guia: launcher/COMO-TROCAR.md
; ===================================================================================

; Nome do produto: aparece no instalador, nos atalhos, na lista de programas do Windows.
; Sempre o nome completo (nunca só "Arena").
#define NomeJogo "Arena of Ascendants"
#define Empresa "Sircht Interactive"

; Pasta padrão: {autopf} vira C:\Program Files quando a pessoa instala "para todos"
; (pede administrador uma vez) ou %LOCALAPPDATA%\Programs quando instala "só para mim".
; Resultado padrão: C:\Program Files\Sircht Interactive\Arena of Ascendants\
#define PastaEmpresa "Sircht Interactive"
#define PastaJogo "Arena of Ascendants"

; Atalhos (área de trabalho e menu Iniciar). Todos abrem o LAUNCHER, nunca o jogo direto:
; o launcher confere atualização antes de jogar.
#define NomeAtalho "Arena of Ascendants"
; 1 = atalho na área de trabalho já vem marcado; 0 = desmarcado
#define AtalhoAreaMarcado 1
; Ícone do mascote usado nos atalhos, copiado para a pasta instalada.
#define IconeAtalho "icone.ico"

; Arquivos (nomes dentro de build\ depois do export do Godot)
#define ExeLauncher "Arena of Ascendants Launcher.exe"
#define ExeJogo "Arena of Ascendants.exe"
#define PckJogo "Arena of Ascendants.pck"

; Nome do arquivo do instalador que sai em instalador\saida\
#define NomeSetup "ArenaOfAscendants-Setup"

; Saves e configurações (fora da pasta do jogo). Ao desinstalar, o desinstalador PERGUNTA
; antes de apagar estas pastas. {userappdata} = C:\Users\<pessoa>\AppData\Roaming
#define PastaSaves "{userappdata}\Godot\app_userdata\Arena of Ascendants"
#define PastaConfigLauncher "{userappdata}\ArenaLauncher"

; Arquivos de uma instalação antiga solta (zip portátil) que podem ser apagados ao migrar.
; Saves nunca estão nesta lista.
#define ArquivosAntigos "Arena of Ascendants.exe|Arena of Ascendants.pck|versao.txt|edicao.txt|manifesto.json|arena_launcher.ps1|Iniciar Arena.bat|Iniciar Arena of Ascendants.bat|Arena Launcher.exe|Arena of Ascendants Launcher.exe|LEIA-ME.txt"

; Identidade do programa para o Windows. NÃO mude depois de publicado: é o que liga a
; atualização por cima e o desinstalador à instalação existente.
#define AppId "{{86B42449-A767-4181-A0F7-2A84087823EF}"

; Links mostrados no Painel de Controle
#define Site "https://github.com/Sircht/arena-of-ascendants"
