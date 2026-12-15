# Água, falésias e céu da Arena dos Anéis

Capturas do mapa modular no Godot 4.7.2 Compatibility, sem público nem personagem. O GIF mostra três cenas de três segundos a 8 quadros por segundo. A faixa luminosa circular pertence à zona de jogo.

![Água, queda e céu em movimento](agua-ceu.gif)

| Antes · b75e2d4 | Depois · 56d12c7 |
| --- | --- |
| ![Planta anterior](antes-mapa.jpg) | ![Planta atual](mapa.jpg) |
| ![Canal anterior](antes-canal.jpg) | ![Espuma nas margens](canal.jpg) |
| ![Jardim anterior](antes-borda.jpg) | ![Falésia do jardim](borda.jpg) |
| ![Sul anterior](antes-sul.jpg) | ![Basalto](sul.jpg) |

## Vistas da borda

![Nebulosa e feixes na névoa](abismo.jpg)
![Queda d’água](queda.jpg)
![Rochas geladas](gelo.jpg)

A barreira de rocha acompanha a última célula de chão e usa uma malha decorativa. O limite de colisão continua na grade original. O nível de brilho da água segue o controle de ambiência do jogo. As três camadas de névoa ficam abaixo do piso e simulam feixes de luz no shader. Altura, densidade e deriva ficam em `data/ceu_arena.json`.
