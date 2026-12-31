# Como contribuir

Projeto privado em desenvolvimento ativo. Antes de mexer no código, leia
este arquivo inteiro, `ARCHITECTURE.md` (módulos, interfaces e quem é dono de cada pasta) e
`COMO_MODIFICAR.md`.

## Fluxo de trabalho

1. Crie uma branch a partir da `main` com nome curto e descritivo
   (ex.: `fix-zona-dano`, `feat-heroi-novo`).
2. Faça mudanças pequenas e focadas; um assunto por PR.
3. Rode os testes antes de abrir o PR:
   - `ferramentas\testar.bat` (testes automatizados)
   - `ferramentas\balancear.bat` (simulações de balanceamento, quando mexer
     em números de heróis/cartas)
4. Abra o PR para a `main` descrevendo o que muda, por quê e como testou.
5. O merge é feito pelo mantenedor (Christopher).

## Convenções

- GDScript no estilo já usado no projeto; comentários e textos do jogo em
  português, com tradução para inglês em `data/idioma_en.json`.
- Números de balanceamento ficam em `data/` (JSON), não espalhados no código.
- Assets novos seguem a direção de arte do projeto: pixel art limpa,
  contorno escuro, sem efeitos embutidos nos sprites de personagem.
- Não adicione assets de terceiros sem licença compatível e registrada em
  créditos.
- Nunca commite segredos, builds (`.exe`/`.pck`) ou dados de jogador.

## Regras do projeto

Jogo: **Arena of Ascendants**, PvP arena top-down 2.5D, Godot 4.7 + GDScript, rede ENet/UDP com
anfitrião autoritativo. Dono: Christopher. Conversa e comentários de código em **português**.

1. **Nunca quebre o teste.** Toda mudança termina com `ferramentas/testar.bat` (ou
   `godot --headless --path . -s res://ferramentas/testar.gd`) mostrando **TUDO OK**.
2. **Respeite as interfaces** do `ARCHITECTURE.md`. Heróis só falam com o jogo pelas funções listadas
   lá (`g.sk`, `g.add_area`, `g.shoot`, `g.dmg`, `g.cc`...). Não crie um sistema paralelo para algo que
   já existe (dano passa sempre por `combate/combate.gd`).
3. **Números vão para `data/*.json`**, não para o código. Número novo de balanceamento vai para
   `data/balance.json` e o nome do campo entra na lista `KNOWN` de `ferramentas/testar.gd`.
4. **Servidor manda.** O convidado só envia intenção (teclas, mira). Dano, recarga, posição validada e
   resultado da partida são sempre decididos no anfitrião. Toda entrada nova vinda da rede passa por
   `rede/validacao.gd`.
5. **Uma pasta, um dono.** Não mude arquivos de outro módulo sem dizer no resumo o que mudou e por quê.
   Mudança de arquitetura (pastas, interfaces, `main.gd` estrutural) precisa do OK do dono do jogo.
6. **Teste junto.** Regra nova de combate, rede ou dados ganha teste em `ferramentas/testes/`.
7. **Não apague, arquive.** Arquivo que sai vai para `_arquivo/` (fora do Git).
8. **Arte de terceiros** (`assets/vfx/terceiros/`) não pode ser publicada nem distribuída.
9. Código legível para quem não é programador: nomes claros, comentário curto dizendo *o que* e
   *onde mudar*.
10. **Só o nosso jogo.** Código, documentos, nomes de arquivo e de branch, commits e PRs não citam
    outros jogos nem ferramentas usadas na produção. Descreva o efeito com palavras nossas.

## Regras por módulo

**Movimento, câmera e bots** (`main.gd`, `nucleo/`)
- A simulação roda em passos fixos (`DT`, 30/s). Não use `delta` variável dentro da regra, senão a rede e
  os testes divergem.
- Entrada só liga intenções (`m.mx`, `m.my`, `m.fire`, `m.pq`...). Quem decide é a simulação.
- Mexeu em movimento ou colisão: ninguém pode ficar fora do chão no teste de mapas.

**Combate** (`combate/`)
- `combate.gd` é a regra, `impacto.gd` é o efeito (números, faíscas, som, tremor). A regra não chama
  `fx`/`sfx` direto, para o servidor e os testes rodarem sem efeito.
- Nada tira `hp` fora de `combate.dano(...)`. Mantenha as assinaturas `g.dmg(alvo, n, atacante, opcoes)` e
  `g.cc(alvo, tipo, duracao)`.
- Regra nova = caso novo em `ferramentas/testes/teste_combate.gd`.

**Heróis** (`herois/`, `assets/<classe>/`)
- Todo número da skill vem de `g.sk(m, "<tecla>")`. Herói novo segue o passo a passo de
  `herois/_modelo_heroi.gd`, que deve ficar atualizado.
- Campo novo no lutador vai para o snapshot de rede sozinho: use tipo simples (número, texto, bool, lista
  pequena).

**Rede** (`rede/`)
- Todo RPC `any_peer` novo valida o que recebe com `validacao.gd` e ignora quem não está na sala.
- Não mude assinaturas ou canais de RPC sem subir a versão do jogo. Não quebre a telemetria (`TEL`).
- Regra nova = caso novo em `ferramentas/testes/teste_rede.gd`.

**Interface** (`interface/`)
- Tela só desenha e chama funções dos módulos, sem regra de jogo dentro. Hub: mapa em `docs/ABAS.md`.
- Textos curtos. Janela base 960x600 com `canvas_items`; confira em tela larga e tire um print.

**Testes** (`ferramentas/`)
- Cada teste é `static func rodar(...) -> Array` de problemas em português; vazio = ok. Ele cria os
  próprios lutadores e restaura o estado global que mexer.
- Nunca desligue nem pule um teste para ficar verde.

## Comandos

- Testar: `ferramentas/testar.bat`
- Balancear: `ferramentas/balancear.bat` (relatório em `relatorios/`)
- Cortar sprites: arrastar a folha em `ferramentas/fatiar_sprites.bat`

## Balance rápido

Mudança só de número em `data/balance.json` e em arquivo de dados de número em `data/` vai direto na main, sem PR e sem gate pesado. Validação leve por papel continua no workflow `gate-simples`, que classifica o diff com `ferramentas/gate_simples.py`. Campo novo, regra nova ou código continua por PR e gate completo. Regra completa em `docs/gate-simples.md` e `docs/balance-rapido.md`.
