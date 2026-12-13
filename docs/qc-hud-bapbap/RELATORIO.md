# HUD circular estilo BAPBAP

Referência: `image-74520d0c.png`, HUD inferior com itens à esquerda, habilidades circulares no centro, extras menores à direita e centro da tela livre.

## Entrega

- Item consumível separado à esquerda.
- Básico, Q, E, ultimate e dash em círculos no centro inferior, ultimate maior e com pulso dourado quando pronta.
- Cooldown radial com véu escuro, arco claro de retorno e segundos no centro.
- Tecla solta abaixo de cada círculo, sem caixa.
- Passiva, cartas escolhidas e buffs ativos menores à direita, buff com arco de tempo restante.
- Cartas removidas da esquerda do topo FFA para não duplicar informação.
- Seta do personagem e decals não foram alterados.

## Evidência

Prints em 1280x720 e 1920x1080: combate, cooldown, ult pronta, buff e draft.
Vídeo `hud-bapbap.mp4` gerado da mesma cena controlada.
Render local por software, llvmpipe. Prova composição e sequência, não FPS nem sensação.

## Validação

Suíte completa Godot 4.7 headless: TUDO OK.
