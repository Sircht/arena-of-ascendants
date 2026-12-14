# Instalador Windows — Arena of Ascendants

## O que é

Um instalador de verdade (`ArenaOfAscendants-Setup.exe`), feito com
[Inno Setup 6](https://jrsoftware.org/isdl.php) (gratuito). O workflow da Release gera e
publica o instalador sozinho a cada merge na `main` (etapa `instalador`, num Windows do GitHub).

O que ele faz:

- Instala o **launcher e o jogo** em `C:\Program Files\Sircht Interactive\Arena of Ascendants\`
  (dá para trocar a pasta; mostra o espaço necessário e o progresso).
- **Administrador só quando precisa**: a primeira tela pergunta "para todos os usuários"
  (Arquivos de Programas, pede permissão do Windows uma vez) ou "só para mim"
  (`%LOCALAPPDATA%\Programs`, sem permissão). Se a pessoa negar a permissão, o instalador
  não abre elevado; é só rodar de novo e escolher "só para mim".
- Dá permissão de escrita aos usuários na pasta do jogo (`[Dirs] ... users-modify`): o launcher
  **atualiza, verifica e repara sozinho** dentro da pasta instalada, sem pedir administrador de
  novo (é o que a Steam faz). Sem isso, Arquivos de Programas impediria a atualização silenciosa.
- Atalhos na **área de trabalho** e no **menu Iniciar** com o ícone do mascote, todos abrindo o
  **launcher** (nunca o jogo direto): jogar é sempre pelo launcher, que confere atualização.
- Aparece em **Configurações > Aplicativos** do Windows. Desinstalar apaga a pasta inteira
  (inclusive o que o launcher baixou depois) e os atalhos, e **pergunta** antes de apagar saves
  e configurações (que ficam fora da pasta do jogo, em `%APPDATA%`). O padrão é manter.
- **Instalação antiga solta** (zip portátil): o instalador acha a pasta (pelas preferências do
  launcher ou se o setup for aberto de dentro dela) e oferece mover para a pasta nova, usar a
  pasta antiga ou deixar como está. O jogo vem dentro do instalador: nada é baixado de novo.
- Português do Brasil e inglês.

## Arquivos (tudo modular)

| Arquivo | O que tem |
|---|---|
| `config_instalador.iss` | nome, empresa, pasta padrão, nome do atalho, nomes dos .exe, pastas de saves, arquivos antigos |
| `textos_instalador.iss` | textos próprios em PT e EN (pasta antiga, saves...) |
| `ArenaOfAscendants.iss` | o instalador em si (só mexa se for mudar o comportamento) |
| `arte/assistente_lateral*.bmp` | imagem da lateral (164x314 e 2x) |
| `arte/assistente_icone*.bmp` | mascote no canto (55x55 e 2x) |
| `gerar_instalador.bat` | gera na mão: exporta jogo e launcher e compila |

Guia de troca de peças: `launcher/COMO-TROCAR.md`.

## Gerar na mão

Precisa de Godot 4.7 no PATH (com os modelos de exportação) e Inno Setup 6.
Duplo clique em `instalador\gerar_instalador.bat`: exporta o jogo para `build\windows\`,
o launcher para `build\launcher\` e gera `instalador\saida\ArenaOfAscendants-Setup.exe`.

## Fornecedor, versão e o alerta do Windows

### O que já vai no `.exe`

O Godot grava no `.exe` os dados que o Windows mostra em
**Propriedades > Detalhes** (e que antivírus olham): empresa, nome do produto,
descrição, versão, copyright e o ícone do jogo. Ficam em `export_presets.cfg`,
seção `[preset.0.options]`, nas linhas `application/...`:

| Campo | Valor hoje | Onde mudar |
|---|---|---|
| Empresa (fornecedor) | `Sircht Interactive` | `application/company_name` e `Empresa` em `config_instalador.iss` |
| Nome do produto | `Arena of Ascendants` | `application/product_name` |
| Descrição | `Arena of Ascendants - jogo PvP de arena` | `application/file_description` |
| Copyright | `Copyright (C) 2026 Sircht...` | `application/copyright` |
| Versão | a de `project.godot` (`config/version`) | deixe `file_version` vazio para seguir o projeto |
| Ícone | `assets/logo/icone.ico` | `application/icon` |

O `setup.exe` do Inno Setup recebe os mesmos dados (`VersionInfo...` no `.iss`).

### Por que o Windows ainda pode avisar ("O Windows protegeu o computador")

Esse aviso é o **SmartScreen**. Ele não lê o nome da empresa gravado no `.exe`:
ele olha **quem assinou digitalmente** o arquivo e quantas pessoas já baixaram
aquele arquivo sem problema. Sem assinatura, aparece "Editor: desconhecido" e o
jogador precisa clicar em "Mais informações > Executar assim mesmo". Os dados
acima ajudam antivírus e deixam o jogo com cara de programa de verdade, mas só
a **assinatura digital** tira o "Editor desconhecido".

### Como ligar a assinatura digital

1. Consiga um certificado de assinatura de código (code signing) em nome de
   quem publica o jogo. Ele é pago e exige comprovar identidade. Opções comuns:
   Certum "Open Source Code Signing" (o mais barato para pessoa física),
   Sectigo, SSL.com ou DigiCert. Hoje a maioria entrega o certificado num
   token/nuvem; para assinar no GitHub Actions precisa de um que dê para usar
   como arquivo `.pfx` ou por um serviço na nuvem.
2. No GitHub, em **Settings > Secrets and variables > Actions**, crie:
   - `WINDOWS_CERT_PFX`: o arquivo `.pfx` em base64
     (no PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("cert.pfx"))`).
   - `WINDOWS_CERT_PASSWORD`: a senha do `.pfx`.
3. Pronto: a próxima Release já sai com o jogo e o launcher assinados (passo
   "Assinar os .exe" do workflow `release-windows.yml`). Sem os segredos, o
   passo só avisa e segue sem assinar. O `ArenaOfAscendants-Setup.exe` ainda não é
   assinado pelo workflow: com o certificado em mãos, ligue o `SignTool` no `.iss`.

Mesmo assinado, o SmartScreen pode avisar nas primeiras semanas até o
certificado ganhar reputação.

### Se um antivírus acusar o jogo (falso positivo)

Envie o `.exe` para análise como falso positivo; é grátis:
- Microsoft Defender: https://www.microsoft.com/wdsi/filesubmission
  (escolha "Software developer" e "Incorrectly detected").
- Outros antivírus têm formulário parecido no site de cada um.

O jogo já sai com o `.pck` separado do `.exe` (`embed_pck=false`), o que
diminui esse tipo de alarme.
