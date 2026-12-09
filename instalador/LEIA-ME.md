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
- O ícone do setup ainda não é o do jogo: para usar, converta
  `assets\logo\icone.png` para `.ico`, salve como `assets\logo\icone.ico` e
  descomente a linha `SetupIconFile` no `.iss`.
- `build\` e `instalador\saida\` são gerados na hora — não vão para o Git.
  Se quiser, adicione as duas pastas ao `.gitignore`.
