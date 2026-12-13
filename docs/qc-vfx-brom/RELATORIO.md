# Brom Berserker e Colosso, VFX completo

Sequência capturada no Godot 4.7 em 1280x720, render por software, câmera aproximada só para leitura da evidência.

Entraram usando máscaras convertidas dos pacotes Unreal do Drive, já liberados por Christopher:

- Básico 1: arco de martelo com trilha e partículas.
- Básico 2: arco pesado, shockwave, rachadura acesa e partículas.
- Q Terremoto: shockwave e rachadura existentes.
- E Rugido: onda de área, aura vertical e partículas, sem fingir barreira.
- R Colosso de Fúria: flipbook de explosão, shockwave, rachadura, coluna de fogo e partículas no impacto.
- Básico transformado: martelada pesada vermelha com onda e rachadura.
- Shift Avalanche: três rastros de fogo atrás do ombro e partículas.

Atrasos seguem o dano existente: básico em 0,10 s e 0,14 s, Q em 0,35 s, R em 0,45 s. Regra, dano, rede e balanceamento não mudaram. Pedidos passam pela fila `fx.vfx3d`, gravada para rede como os outros efeitos.

Evidências: `brom-berserker-completo.gif`, `brom-berserker-completo.mp4`, `contato-brom.jpg` e prints `01` a `07`.

Limite honesto: render por software prova composição e sequência, não FPS nem sensação. Texturas do piloto ainda vêm das miniaturas embutidas nos `.uasset`; reexportar em resolução cheia pelo Unreal antes do lançamento.
