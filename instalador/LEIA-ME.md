# Instalador Windows — Arena of Ascendants

## O que é

Um instalador de verdade (setup.exe) para distribuir o jogo no Windows, feito com
[Inno Setup 6](https://jrsoftware.org/isdl.php) (gratuito). O jogador baixa um
arquivo só, clica em Avançar algumas vezes e o jogo aparece instalado, com atalho
no Menu Iniciar (e na Área de Trabalho, se ele marcar) e desinstalação no Painel
de Controle. Sem precisar de privilégio de administrador.

## Pré-requisitos (só na máquina que gera o instalador)

1. **Godot 4.7** (mesma versão do projeto) instalado e no PATH como `godot`.
2. **Modelos de exportação do Godot 4.7** instalados (no editor: Projeto >
   Gerenciar Modelos de Exportação > Baixar).
3. **Inno Setup 6** instalado (https://jrsoftware.org/isdl.php).

## Como gerar o setup.exe

Duplo clique em `instalador\gerar_instalador.bat`. Ele faz tudo sozinho:

1. Exporta o jogo com o Godot para `build\windows\` (preset "Windows Desktop",
   definido em `export_presets.cfg` na raiz do repo).
2. Compila o instalador com o Inno Setup a partir de
   `instalador\ArenaOfAscendants.iss`.
3. O resultado sai em `instalador\saida\Arena-of-Ascendants-Setup-v0.50.exe`.

Dá para fazer os passos à mão também: exporte pelo editor (Projeto > Exportar >
Windows Desktop) e depois abra o `.iss` no Inno Setup e compile (F9).

## O que vai dentro do instalador

Tudo que estiver em `build\windows\` depois da exportação: o `.exe` do jogo e o
`.pck` com os dados. Nada de pastas do projeto, nada de código-fonte.

## Quando lançar uma versão nova

1. Suba a versão em `project.godot` (`config/version`).
2. Atualize `MyAppVersion` em `instalador\ArenaOfAscendants.iss` para o mesmo
   número (o nome do setup.exe sai daí).
3. Gere de novo. Quem já tem o jogo instalado recebe a atualização por cima,
   na mesma pasta.

## Detalhes

- O instalador é em português (com inglês como segunda opção) e instala em
  64 bits (`x64compatible`).
- O ícone do setup e do `.exe` é `assets\logo\icone.ico` (gerado a partir do
  `icone.png`, com tamanhos de 16 a 256 px). Se trocar o ícone do jogo, gere o
  `.ico` de novo.
- `build\` e `instalador\saida\` são gerados na hora — não vão para o Git.
  Se quiser, adicione as duas pastas ao `.gitignore`.

## Fornecedor, versão e o alerta do Windows

### O que já vai no `.exe`

O Godot grava no `.exe` os dados que o Windows mostra em
**Propriedades > Detalhes** (e que antivírus olham): empresa, nome do produto,
descrição, versão, copyright e o ícone do jogo. Ficam em `export_presets.cfg`,
seção `[preset.0.options]`, nas linhas `application/...`:

| Campo | Valor hoje | Onde mudar |
|---|---|---|
| Empresa (fornecedor) | `Sircht` | `application/company_name` e `MyAppPublisher` no `.iss` |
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
3. Pronto: a próxima Release já sai com o `.exe` assinado (passo
   "Assinar o .exe" do workflow `release-windows.yml`). Sem os segredos, o
   passo só avisa e segue sem assinar.

Mesmo assinado, o SmartScreen pode avisar nas primeiras semanas até o
certificado ganhar reputação.

### Se um antivírus acusar o jogo (falso positivo)

Envie o `.exe` para análise como falso positivo; é grátis:
- Microsoft Defender: https://www.microsoft.com/wdsi/filesubmission
  (escolha "Software developer" e "Incorrectly detected").
- Outros antivírus têm formulário parecido no site de cada um.

O jogo já sai com o `.pck` separado do `.exe` (`embed_pck=false`), o que
diminui esse tipo de alarme.
