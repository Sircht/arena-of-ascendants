# Chat: comandos, janela ajustável e fade ocioso

Pedidos do Christopher em 13/12/2026.

## Comandos
- `/p mensagem` equipe (aliases `/party`, `/equipe`, `/e`).
- `/g mensagem` guild (aliases `/guild`, `/guilda`). `/g` não é mais geral.
- `/w Nome mensagem` sussurro (aliases `/whisper`, `/sussurro`, `/r` responde).
- `/geral mensagem` geral (alias `/all`, `/a`).
- Ajuda no rodapé do chat e placeholder por aba, PT e EN.
- Canal Guild com aba própria, cor roxa, configurável em abas e cores.
- Anfitrião roteia guild só para a mesma guild (campo `guild` do jogador, sem diferenciar maiúsculas). Sem guild, aviso só para quem mandou. Histórico de quem entra não entrega guild alheia. Ainda não existe sistema de guild no jogo: o campo vem da conta quando existir, até lá `/g` em LAN avisa que não está em uma guild.

## Janela ajustável
- Arrastar borda de cima muda altura, borda de dentro muda largura, canto de cima de dentro muda os dois. Alça dourada no canto, borda acende no hover e no arrasto.
- Limites: largura 300 a 620, altura 120 a 320. Fundo ancorado, esquerda ancora na esquerda, direita ancora na direita.
- Persiste em `chat_largura` e `chat_altura` nas settings ao soltar. Escolher preset de tamanho na config volta ao preset.
- Lobby respeita o tamanho arrastado com teto próprio.

## Quininha visível
- Triângulo dourado de 26 px no canto de cima de dentro, 30 px no hover ou arrasto, com três risquinhos. Esquerda fica no canto de cima da direita, direita fica no canto de cima da esquerda. Engrenagem anda para o lado para não cobrir.
- Cursor vira diagonal no canto, vertical na borda de cima e horizontal na borda de dentro.
- Quininha mantém pelo menos 60% de opacidade mesmo com o chat ocioso sumido, para continuar achável.

## Fade ocioso
- Sliders na config: tempo 0 a 30 s (0 é Nunca, padrão 8 s) e opacidade ociosa 0 a 90% (padrão 25%).
- Depois do tempo, o chat inteiro cai para a opacidade ociosa com transição de 1 s.
- Volta na hora ao passar o mouse sobre o chat, ao chegar mensagem nova e ao apertar Enter. Config aberta e arrasto também seguram visível.
- Persiste em `chat_fade_tempo` e `chat_fade_opacidade`.

## Evidência
- Prints reais do Godot em 720p e 1080p nesta pasta, GIF `chat-comandos-resize-fade.gif`.
- Render por software prova composição, não FPS nem sensação do arrasto.
- Suíte completa headless: TUDO OK, chat ok = true.
