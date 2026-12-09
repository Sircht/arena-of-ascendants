# Regras para qualquer IA (Claude, Codex, Cursor, Copilot, ChatGPT...)

Jogo: **Arena of Ascendants**, PvP arena top-down 2.5D em pixel art, Godot 4.7 + GDScript, rede ENet/UDP com anfitrião autoritativo. Dono: Christopher. Responda e comente o código em **português**.

Leia antes de mudar qualquer coisa: `ARCHITECTURE.md` (módulos, interfaces, quem é dono de cada pasta) e `COMO_MODIFICAR.md`.

## Regras
1. **Nunca quebre o teste.** Toda mudança termina com `ferramentas/testar.bat` (ou `godot --headless --path . -s res://ferramentas/testar.gd`) mostrando **TUDO OK**.
2. **Respeite as interfaces** do `ARCHITECTURE.md`. Heróis só falam com o jogo pelas funções listadas lá (`g.sk`, `g.add_area`, `g.shoot`, `g.dmg`, `g.cc`...). Não crie um sistema paralelo para algo que já existe (dano passa sempre por `combate/combate.gd`).
3. **Números vão para `data/*.json`**, não para o código. Se você criou um número novo de balanceamento, ele vai para `data/balance.json` e o nome do campo entra na lista `KNOWN` de `ferramentas/testar.gd`.
4. **Servidor manda.** O convidado só envia intenção (teclas, mira). Dano, recarga, posição validada e resultado da partida são sempre decididos no anfitrião. Toda entrada nova vinda da rede passa por `rede/validacao.gd`.
5. **Uma pasta, um dono.** Não mude arquivos de outro módulo sem dizer no resumo o que mudou e por quê. Mudança de arquitetura (pastas, interfaces, `main.gd` estrutural) precisa do OK do dono do jogo.
6. **Teste junto.** Regra nova de combate, rede ou dados ganha teste em `ferramentas/testes/`.
7. **Não apague, arquive.** Arquivo que sai vai para `_arquivo/` (fora do Git).
8. **Arte de terceiros** (`assets/vfx/terceiros/`) não pode ser publicada nem distribuída.
9. Mantenha o código legível para quem não é programador: nomes claros, comentário curto dizendo *o que* e *onde mudar*.

## Comandos
- Testar: `ferramentas/testar.bat`
- Balancear: `ferramentas/balancear.bat` (relatório em `relatorios/`)
- Cortar sprites: arrastar a folha em `ferramentas/fatiar_sprites.bat`

## Agentes
Os papéis (arquiteto, gameplay, combate, personagens, rede, interface, QA) estão em `.claude/agents/`. Outras IAs podem usar os mesmos arquivos como instrução de papel.
