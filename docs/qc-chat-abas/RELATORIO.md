# Chat com abas, integração da base nova

Data: 13/12/2026.

## Entrega

- `origin/main` em `ac8760d` integrada na branch local `bapbap-loop-local`, preservando loading, dano da zona, ancoragem no dash, VFX piloto e HUD circular.
- Abas Geral, Equipe, Sussurro, Sistema e Combate no lobby LAN, na cidade e na partida.
- Cores próprias por canal, contador de não lidas, histórico filtrado e rolagem com roda do mouse.
- Enter abre e envia. Esc fecha e devolve o foco ao jogo.
- Com o chat aberto, WASD escreve, setas e controle continuam movendo, mouse continua mirando e atacando. Teclas de skill do teclado não disparam enquanto digita.
- Comandos `/g`, `/e`, `/w nome texto` e `/r texto`. Aliases `/geral`, `/equipe`, `/party`, `/sussurro`, `/whisper` e `/responder`.
- Base autoritativa do host preservada: roteamento por canal, equipe isolada, sussurro só para remetente e alvo, convidado não fala como Sistema ou Combate, antispam, repetição, silêncio progressivo, filtro e histórico seguro para quem entra.
- Eventos de abate, queda, zona e aviso de fechamento entram em Combate ou Sistema pelo host ou no solo.

## Evidência

- 14 prints reais do Godot: cinco abas da partida, lobby em Equipe e lobby em Geral, em 1280 por 720 e 1920 por 1080.
- `chat-abas.mp4`: sequência das sete telas em 1080p, reduzida para 1280 por 720, 9,6 segundos.
- `chat-abas.gif`: mesma sequência em 640 px.
- Ferramenta reproduzível: `ferramentas/print_chat_abas.gd`.
- Suíte completa: `TUDO OK`. Linha do chat: canais, antispam, filtro e histórico aprovados. Cache do chão também aprovado depois da integração, pintar 142 ms e cache 12 ms nesta máquina.

## Limites honestos

- Prints e vídeo foram gerados em render por software nesta máquina. Não provam FPS, input físico nem rede real no PC do Christopher.
- O vídeo é sequência das telas reais capturadas, não gravação contínua de teclado. Enter, Esc, comandos e movimento com chat aberto estão cobertos por código e testes de análise, mas sensação e foco precisam de playtest.
- Sem push e sem merge para `main`, conforme pedido.
