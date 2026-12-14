# Como trocar as peças do launcher e do instalador

Tudo do launcher e do instalador do **Arena of Ascendants** muda trocando arquivo ou número,
sem programar. Salve por cima com o **mesmo nome**. Depois faça o merge na `main`: a Release
seguinte já sai com a mudança (notícias nem precisam de Release, veja abaixo).

## Launcher (`launcher/app/`)

| Quero trocar... | Arquivo | Como |
|---|---|---|
| Arte de fundo | `launcher/app/arte/fundo.jpg` | imagem 16:9 (1920x1080 é ótimo) |
| Logo de cima | `launcher/app/arte/logo.png` | PNG transparente |
| Ícone do canto e da janela | `launcher/app/arte/icone.png` | PNG quadrado transparente |
| Ícone do `.exe` do launcher e dos atalhos | `launcher/app/arte/icone.ico` | `.ico` com 16, 32, 48, 64 e 256 px (copie de `assets/logo/icone.ico`) |
| Imagens das notícias | `launcher/app/arte/noticia_*.jpg` | qualquer nome; aponte em `noticias.json` |
| Fontes | `launcher/app/arte/fontes/` | mesmo nome do arquivo |
| Notícias (título, texto, imagem, link) | `launcher/app/config/noticias.json` | lido direto da `main`: o merge já muda para todos, **sem Release**. Inglês: `titulo_en`, `texto_en`, `etiqueta_en` |
| Qualquer texto da tela (PT e EN) | `launcher/app/config/textos.json` | mesma chave em `pt` e `en`; `%s` é trocado por um valor |
| Cores | `launcher/app/config/launcher.json` > `visual.cores` | código hex, ex. `#f2b33d` |
| Itens do menu lateral | `launcher/app/config/launcher.json` > `menu_lateral` | `texto` é uma chave do `textos.json`; `acao`: `painel:inicio`, `painel:notas`, `painel:config`, `url:https://...`, `pasta_jogo` |
| Ícones do menu lateral | `launcher/app/interface/icones.gd` | desenho 16x16 em texto (`#` aceso, `+` meio-tom) |
| Edições (normal/completa) | `launcher/app/config/launcher.json` > `edicoes` | `nome` aceita `{"pt": "...", "en": "..."}` |
| Repositório, nome do .exe do jogo, argumentos | `launcher/app/config/launcher.json` > `jogo`, `github` | |
| Ligar/desligar auto-atualização do launcher | `launcher/app/config/launcher.json` > `auto_atualizacao_launcher.ativa` | `true`/`false` |
| Arquivos antigos que o launcher apaga ao migrar do zip | `launcher/app/config/launcher.json` > `instalacao.arquivos_antigos` | saves nunca entram aqui |
| Preferências novas do jogador | `launcher/app/nucleo/preferencias.gd` > `PADRAO` | |
| Nome e versão do launcher | `launcher/app/project.godot` (`config/name`, `config/version`) e `launcher/app/export_presets.cfg` (`application/...`) | |

Um `launcher.json` ao lado do `Arena of Ascendants Launcher.exe` sobrescreve só as chaves que
tiver: bom para testar sem gerar Release.

## Instalador (`instalador/`)

| Quero trocar... | Arquivo | Como |
|---|---|---|
| Nome do jogo, empresa | `instalador/config_instalador.iss` > `NomeJogo`, `Empresa` | sempre o nome completo |
| Pasta padrão | `instalador/config_instalador.iss` > `PastaEmpresa`, `PastaJogo` | vira `C:\Program Files\<PastaEmpresa>\<PastaJogo>\` |
| Nome dos atalhos | `instalador/config_instalador.iss` > `NomeAtalho` | |
| Atalho na área de trabalho marcado ou não | `instalador/config_instalador.iss` > `AtalhoAreaMarcado` | `1` marcado, `0` desmarcado |
| Pastas de saves e configurações (pergunta ao desinstalar) | `instalador/config_instalador.iss` > `PastaSaves`, `PastaConfigLauncher` | |
| Arquivos antigos apagados ao mover do zip | `instalador/config_instalador.iss` > `ArquivosAntigos` | separados por `\|` |
| Nome do arquivo do instalador | `instalador/config_instalador.iss` > `NomeSetup` | mude também no workflow e no README |
| Textos próprios (PT e EN) | `instalador/textos_instalador.iss` | `pt.Chave=` e `en.Chave=`; `%n` quebra linha, `%1` é o valor |
| Imagem lateral do assistente | `instalador/arte/assistente_lateral.bmp` (164x314) e `assistente_lateral_2x.bmp` (328x628) | BMP 24 bits |
| Mascote do canto do assistente | `instalador/arte/assistente_icone.bmp` (55x55) e `assistente_icone_2x.bmp` (110x110) | BMP 24 bits |
| Ícone do instalador | `assets/logo/icone.ico` | o mesmo do jogo |

Não mude o `AppId` de `config_instalador.iss` depois de publicado: é ele que faz a atualização
cair por cima da instalação existente e o desinstalador achar o jogo.

## Onde fica cada coisa no PC do jogador

| O quê | Onde |
|---|---|
| Launcher e jogo | `C:\Program Files\Sircht Interactive\Arena of Ascendants\` (ou a pasta escolhida) |
| Marca de "instalado" (lida pelo launcher) | `instalacao.ini` nessa pasta |
| Saves do jogo | `%APPDATA%\Godot\app_userdata\Arena of Ascendants\` |
| Preferências do launcher | `%APPDATA%\ArenaLauncher\` (nome antigo mantido para não perder as escolhas) |
| Atalhos | área de trabalho e menu Iniciar > Arena of Ascendants |
| Desinstalar | Configurações do Windows > Aplicativos > Arena of Ascendants, ou o botão Desinstalar nas Configurações do launcher |
