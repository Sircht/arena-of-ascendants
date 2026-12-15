# Arena dos Anéis · pintura dos biomas

**[Versão atual · pontes de flanco, vegetação e arquitetura](flancos/)**

**[Ilha sobre a cidade, água animada e novas rotas](ilha/)**

## Histórico

[Ver água em movimento, falésias e céu](ceu/)

[Ver a revisão de caminhos, folhagem e rochas](revisao/)

## Primeira versão
A mesma laje atravessa a praça e os quatro cantos. A luz pintada nas bordas indica onde a pedra termina. Musgo e areia entram primeiro nas frestas, o gelo esfria os planos e a lava ilumina as juntas do basalto. Madeira em tons de mel e telhas de ardósia azul identificam as casas.

![Alternância de sete câmeras antes e depois](comparativo.gif)

## Comparação no Godot 4.7.2

A coluna da esquerda mostra a branch em `bcd14a7`. A direita mostra `7010cd0`. As duas capturas usam o renderizador Compatibility, sem público e sem personagem. A linha luminosa é o limite de jogo. Os tufos enormes da primeira captura decorrem do cálculo da altura antes da entrada em cena, corrigido nesta revisão.

| Vista | Antes | Depois |
| --- | --- | --- |
| Mapa | ![Antes](antes-mapa.jpg) | ![Depois](mapa.jpg) |
| Grama | ![Antes](antes-grama.jpg) | ![Depois](grama.jpg) |
| Gelo | ![Antes](antes-gelo.jpg) | ![Depois](gelo.jpg) |
| Areia | ![Antes](antes-areia.jpg) | ![Depois](areia.jpg) |
| Lava | ![Antes](antes-lava.jpg) | ![Depois](lava.jpg) |
| Telhas | ![Antes](antes-telhas.jpg) | ![Depois](telhas.jpg) |
| Selo | ![Antes](antes-selo.jpg) | ![Depois](selo.jpg) |

## Detalhes em perspectiva

![Madeira e ardósia no bairro vulcânico](fachada.jpg)
![Variações das casas e rachaduras](vila.jpg)
![Anéis chanfrados e juntas baixas](relevo.jpg)

## Ajustes

- Em `shaders/piso_pintado.gdshader`, a frente de transição segue os quatro cantos do layout atual, a 18 m dos eixos. O caminho usa uma máscara de células filtrada. A pedra e as pinceladas têm coordenadas contínuas no mundo.
- Em `arena3d/mapa_modular.gd`, a função `_anel` define perfil e altura do relevo. O selo usa uma única malha. A casca do contorno acompanha madeira e telha e sai durante a transparência da peça.
- As casas jogáveis admitem meia-volta e variação de altura para preservar os retângulos de colisão. No cenário externo, o giro e a largura também variam livremente dentro dos intervalos de `_variar_construcao`.
- As cinco texturas foram geradas proceduralmente para simular pintura manual. Nenhuma imagem de referência foi incorporada.
