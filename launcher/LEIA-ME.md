# Launcher do Arena of Ascendants (Windows)

Launcher no estilo LoL/Albion: arte do jogo, notícias, notas de patch, botão JOGAR, download
com barra de progresso, verificar e reparar arquivos, auto-atualização, português e inglês.

## Para jogadores

**Jeito recomendado: instalador.** Baixe o `ArenaOfAscendants-Setup.exe` (link fixo:
`https://github.com/Sircht/arena-of-ascendants/releases/latest/download/ArenaOfAscendants-Setup.exe`).
Ele instala o launcher e o jogo em `C:\Program Files\Sircht Interactive\Arena of Ascendants\`,
cria os atalhos (área de trabalho e menu Iniciar, sempre abrindo o launcher) e o desinstalador.
Detalhes em `instalador/LEIA-ME.md`.

**Quem já usa o launcher portátil** de antes continua usando: ele se atualiza sozinho pelo
canal interno e baixa o jogo na pasta dele. Para jogador novo o caminho é só o instalador
acima, a Release pública não traz mais o zip portátil.

- **Configurações** (engrenagem): idioma (português/inglês), o que fazer quando o jogo abrir,
  baixar atualizações sozinho, **Verificar e reparar arquivos** (confere tamanho e SHA-256 com o
  `manifesto.json` do canal interno de atualização), abrir a pasta do jogo e, se instalado, **Desinstalar**.
  No modo portátil também dá para trocar a pasta.
- Instalado, o launcher atualiza e repara **dentro da pasta instalada** (o instalador dá permissão
  de escrita só nessa pasta). Saves e preferências ficam fora dela, em `%APPDATA%`.
- Quem tinha o jogo solto (zip portátil) e instala: o instalador oferece mover, usar a pasta
  antiga ou manter; o launcher instalado também avisa e oferece apagar os arquivos velhos.
- Sem internet, o botão JOGAR abre a versão instalada.
- O `Iniciar Arena of Ascendants.bat` (launcher simples em PowerShell) continua no zip do jogo.

O que trocar e onde: **`launcher/COMO-TROCAR.md`**.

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
| Todos os textos (PT e EN) | `config/textos.json`. |
| Nome do .exe do jogo, argumentos, repositório, edições e zips | `config/launcher.json` > `jogo`, `github`, `edicoes`. |
| Ligar/desligar auto-atualização do launcher | `config/launcher.json` > `auto_atualizacao_launcher.ativa`. |
| Preferências novas do jogador | `nucleo/preferencias.gd` > `PADRAO`. |

Um `launcher.json` **ao lado do `Arena of Ascendants Launcher.exe`** sobrescreve só as chaves que tiver
(bom para testar sem exportar de novo). Ex.: `{"github": {"api": "http://127.0.0.1:8765"}}`.

### Pastas

- `nucleo/` lógica sem tela: `textos.gd` (PT/EN), `configuracao.gd` (lê o JSON), `rede.gd` (pedidos curtos),
  `baixador.gd` (download com progresso), `delta.gd` (atualização parcial), `instalacao.gd` (extrair, verificar, reparar),
  `auto_atualizacao.gd`, `preferencias.gd`, `versoes.gd` (funções puras).
- `interface/` a tela: `principal.gd` (monta a tela e os estados), `botao_jogar.gd`, `barra_progresso.gd`,
  `cartao_noticia.gd`, `item_menu.gd`, `estilo_chanfrado.gd` (a forma de lâmina), `tema.gd`, `icones.gd`.
- `config/` os JSON (`launcher.json`, `noticias.json`, `textos.json`). `arte/` fundo, logo, imagens das notícias e fontes (OFL).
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
  launcher) e exporta o `Arena of Ascendants Launcher.exe` (com o .pck embutido e o ícone do jogo).
- Gera o `manifesto.json` (tamanho e SHA-256 do .exe e do .pck do jogo), que vai dentro do zip
  do jogo e como asset da Release.
- Etapa `instalador` (Windows): compila `instalador/ArenaOfAscendants.iss` com o Inno Setup.
- Etapa `publicar` (só na `main`): primeiro atualiza a pré-release interna de tag fixa
  `atualizacao` com `ArenaOfAscendants-windows.zip`, `ArenaOfAscendants.pck`, `ArenaLauncher-portatil.zip`,
  `ArenaOfAscendants-Launcher-versao.txt`, `manifesto.json` e `atualizacao.json` (a build que
  ela carrega, sobe por último). É dela que o launcher baixa jogo, manifesto e a si mesmo
  (config em `config/launcher.json` > `github`; sem resposta dela, ele tenta a Release
  pública, como antes). Depois publica a Release pública `build-N` como Latest, só com
  `ArenaOfAscendants-Setup.exe` para o jogador. A primeira build desse desenho ainda trouxe
  os arquivos internos na Release pública, para o launcher antigo se atualizar uma vez.
  Pré-release não vira Latest, mas continua visível na lista de Releases, com o título
  avisando que não é para baixar na mão. O GitHub também mostra o código-fonte automático
  (Source code zip/tar.gz) em toda Release pública e não deixa esconder isso.

### Atualização parcial (baixar só o que mudou)

O `.pck` tem no fim um índice com o MD5 de cada arquivo de dentro dele. Para atualizar, o
launcher (`nucleo/delta.gd`) lê esse índice no `ArenaOfAscendants.pck` do canal interno e no
`.pck` instalado, baixa só os pedaços diferentes, monta o `.pck` novo em `.launcher_tmp`,
confere o SHA-256 com o `manifesto.json` e só então troca o arquivo.

- Serve a partir de qualquer build instalada, não só da anterior. Não há patch por versão.
- Se algo não bater (hash, build, servidor, `.exe` novo, mudança maior que 70% do zip), o jogo
  instalado fica como estava e o launcher baixa o zip completo. Instalação nova e **Verificar e
  reparar** usam sempre o zip.
- Launcher antigo não conhece o `.pck` solto e continua no zip até se atualizar.
- Desligar: `config/launcher.json` > `atualizacao_parcial.ativa`.
- Se um dia o `.exe` passar a ser assinado, ele muda a cada build e a atualização volta a ser
  sempre completa: será preciso publicar o `.exe` à parte.
- `ferramentas/estabilizar_cenas.py` (roda na Release) mantém iguais os modelos 3D que não
  mudaram. O Godot sorteia números internos a cada importação, e sem isso toda atualização
  baixaria todos os modelos.
