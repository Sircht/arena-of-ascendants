# Ancoragem de nome, título e vida

Cena controlada na Ilha, câmera a 50°, quatro heróis 3D e dois sprites. Nos quadros de visibilidade, o teste força o retorno de linha de visão para falso e torna Brom adversário. Ele continua na partida, mas desaparece do mundo com a identificação. O placar é independente. Não é uma partida pela rede.

| Estado | 720p | 1080p |
|---|---|---|
| Base da build-48 | — | [Antes](antes-1080.png) |
| 26 m | [Padrão](padrao-720.png) | [Padrão](padrao-1080.png) |
| 28,89 m | [Distante](distante-720.png) | [Distante](distante-1080.png) |
| 23,64 m | [Perto](perto-720.png) | [Perto](perto-1080.png) |
| Brom oculto | [Fog](oculto-720.png) | [Fog](oculto-1080.png) |

## Prévia com o PR #59

[Seis heróis e três relíquias em 1080p](previa-com-59.png). Os pontos foram reunidos para inspeção em uma cópia temporária. Esta branch não inclui a implementação dos buffs nem a zona circular.

O teste de projeção da suíte usa Camera3D ortográfica e mede o centro horizontal contra o pivô dos pés em cinco formatos, três níveis de zoom, seis classes e oito direções. Os casos alternam chão e salto. A medida antecede a rasterização. Os prints foram renderizados no Godot 4.7.2 com Mesa por software.
