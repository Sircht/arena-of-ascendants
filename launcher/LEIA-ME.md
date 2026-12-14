# Arena Launcher (Windows)

Launcher do Arena of Ascendants no estilo LoL/Albion: arte do jogo, notícias, notas de patch,
botão JOGAR, download com barra de progresso, verificar e reparar arquivos e auto-atualização.

## Para jogadores

1. Baixe o `ArenaLauncher-portatil.zip` (link fixo:
   `https://github.com/Sircht/arena-of-ascendants/releases/latest/download/ArenaLauncher-portatil.zip`).
2. Descompacte numa pasta (vazia, ou a pasta onde o jogo já está) e abra o `Arena Launcher.exe`.
3. Sem jogo na pasta, clique em INSTALAR. Com jogo, ele baixa sozinho a build nova e o botão vira JOGAR.

- **Configurações** (engrenagem): trocar a pasta do jogo, o que fazer quando o jogo abrir
  (minimizar, deixar aberto ou fechar o launcher), baixar atualizações sozinho, **Verificar e reparar
  arquivos** (confere tamanho e SHA-256 de cada arquivo com o `manifesto.json` da Release e baixa de
  novo se algo estiver estragado) e abrir a pasta do jogo.
- **Edição**: "Edição completa" aparece quando a Release tiver o `ArenaOfAscendants-windows-completo.zip`
  (`docs/BUILD_COMPLETA.md`).
- Sem internet, o botão JOGAR abre a versão instalada.
- O launcher se atualiza sozinho quando há launcher novo (troca o próprio .exe e reabre).
- O `Iniciar Arena.bat` (launcher simples em PowerShell, `arena_launcher.ps1`) continua dentro do zip
  do jogo para quem já usa.

## Para o dev (configurar sem mexer no código)

O launcher é um projeto Godot separado em `launcher/app` (abra essa pasta no Godot 4.7).
O jogo ignora a pasta por causa do `launcher/.gdignore`.

| Quero mudar... | Onde |
| --- | --- |
| Notícias da tela inicial (título, texto, imagem, link) | `launcher/app/config/noticias.json`. O launcher baixa este arquivo da `main`, então um merge já muda o que os jogadores veem, sem build nova. Imagem: `res://arte/...` ou um link `https://....png/.jpg`. |
| Notas de patch | Saem do `CHANGELOG.md` da `main` (seções `## ...` com itens `- ...`). |
| Itens do menu lateral | `config/launcher.json` > `menu_lateral`. `acao`: `painel:inicio`, `painel:notas`, `painel:config`, `url:https://...`, `pasta_jogo`. `embaixo: true` joga o item para o pé da barra. |
| Ícones do menu | `interface/icones.gd`: cada ícone é um desenho 16x16 em texto (`#` aceso, `+` meio-tom). |
| Cores, fundo, logo, faíscas, zoom do fundo | `config/launcher.json` > `visual`. |
| Textos dos botões (JOGAR, INSTALAR...) | `config/launcher.json` > `textos`. |
| Nome do .exe do jogo, argumentos, repositório, edições e zips | `config/launcher.json` > `jogo`, `github`, `edicoes`. |
| Ligar/desligar auto-atualização do launcher | `config/launcher.json` > `auto_atualizacao_launcher.ativa`. |
| Preferências novas do jogador | `nucleo/preferencias.gd` > `PADRAO`. |

Um `launcher.json` **ao lado do `Arena Launcher.exe`** sobrescreve só as chaves que tiver
(bom para testar sem exportar de novo). Ex.: `{"github": {"api": "http://127.0.0.1:8765"}}`.

### Pastas

- `nucleo/` lógica sem tela: `configuracao.gd` (lê o JSON), `rede.gd` (pedidos curtos),
  `baixador.gd` (download com progresso), `instalacao.gd` (extrair, verificar, reparar),
  `auto_atualizacao.gd`, `preferencias.gd`, `versoes.gd` (funções puras).
- `interface/` a tela: `principal.gd` (monta a tela e os estados), `botao_jogar.gd`, `barra_progresso.gd`,
  `cartao_noticia.gd`, `item_menu.gd`, `estilo_chanfrado.gd` (a forma de lâmina), `tema.gd`, `icones.gd`.
- `config/` os JSON. `arte/` fundo, logo, imagens das notícias e fontes (OFL).
- `testes/testar_launcher.gd` teste sem tela: `godot --headless --path launcher/app -s res://testes/testar_launcher.gd` → **LAUNCHER OK**.

### Testar a tela sem internet

```
godot --path launcher/app -- --demo=baixando      # ou pronto, instalar, atualizar, erro
godot --path launcher/app -- --painel=notas       # ou config
godot --path launcher/app -- --demo=pronto --captura=print.png   # salva um print e fecha
godot --path launcher/app -- --pasta=C:/Jogos/Arena              # outra pasta de instalação
```

### Como a Release é montada (`.github/workflows/release-windows.yml`)

- Testa o launcher, escreve `config/build.json` com o hash da pasta `launcher/app` (a versão do
  launcher) e exporta o `Arena Launcher.exe` (com o .pck embutido e o ícone do jogo).
- Gera o `manifesto.json` (tamanho e SHA-256 do .exe e do .pck do jogo), que vai dentro do zip
  do jogo e como asset da Release.
- Assets da Release: `ArenaOfAscendants-windows.zip`, `ArenaLauncher-portatil.zip`,
  `ArenaLauncher-versao.txt` e `manifesto.json`.
