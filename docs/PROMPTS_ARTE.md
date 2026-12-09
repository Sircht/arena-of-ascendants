# Prompts de arte para o ChatGPT

Use estes prompts para gerar a splash art pintada e os frames que faltam. O jogo já tem uma splash animada feita com os sprites atuais (tela VS antes da partida); quando as imagens novas existirem, é só colocar nas pastas indicadas e me avisar.

## Regra de ouro para manter o mesmo personagem
1. Em toda conversa nova, **anexe o `idle.png` do personagem** como referência.
2. Comece o pedido com: *"Same character as the reference image, same outfit, same colors, same pixel art style, same proportions."*
3. Peça **fundo transparente** (PNG) e **personagem virado para a direita**, de corpo inteiro, com os pés na parte de baixo da imagem.
4. Depois de gerar, reduza para o tamanho real e limpe no Aseprite/LibreSprite se os pixels saírem borrados.

## Usando no Leonardo AI
Os mesmos prompts servem no Leonardo. Alguns ajustes ajudam a manter o personagem igual:
- Em **Image Guidance**, envie o `idle.png` do personagem como **Character Reference** (mantém rosto e roupa) e um sprite qualquer do jogo como **Style Reference** (mantém o estilo pixel art). Comece com força média e aumente se o personagem mudar.
- Ative a opção de **fundo transparente** quando ela estiver disponível no modelo escolhido; se não estiver, peça "plain flat background" e remova o fundo depois.
- Use o mesmo **seed** para gerar todos os frames de um personagem, mudando só a pose no prompt.
- **Negative prompt** sugerido: `blurry, painterly, 3d render, realistic, extra limbs, text, watermark, cropped feet, different outfit`.
- Um bom fluxo: splash art e retratos no Leonardo (fica forte em ilustração), frames de animação no que mantiver o personagem mais fiel nos seus testes.

## Splash art pintada (uma por personagem)
Salvar em `assets/<classe>/splash.png` (1920x1080).

> Same character as the reference image. Epic splash art for a 2D pixel art PVP arena game, 16:9, 1920x1080. Dynamic heroic pose, dramatic lighting, strong rim light in **[COR]**, particles and energy effects, dark background with depth, character fills the left 60% of the frame, empty space on the right for the name. Detailed high-resolution pixel art, crisp pixels, no text, no logo.

| Classe | Pasta | [COR] e clima |
|---|---|---|
| Guerreiro (Valeron) | `war` | warm orange and gold, sparks and dust, sword raised |
| Arqueira (Lyra) | `arc` | bright green, wind and leaves, bow fully drawn with a glowing arrow |
| Mago (Thalion) | `mag` | icy blue, snowflakes and frost runes, staff casting a frost circle |
| Feiticeiro (Nyxar) | `dk` | deep purple, black smoke and a small black hole behind him |

## Retrato para o HUD (um por personagem)
Salvar em `assets/<classe>/portrait.png` (256x256).

> Same character as the reference image. Pixel art bust portrait, head and shoulders, facing slightly right, confident expression, transparent background, 256x256, crisp pixels.

## Frames que faltam
Cada frame é um PNG separado, transparente, virado para a direita, com o mesmo enquadramento do `idle.png`.

| Classe | Frames a gerar | Prompt (complete depois de "Same character as the reference image.") |
|---|---|---|
| Guerreiro `war` | `hurt.png`, `hurt2.png` | "Pixel art sprite, getting hit, leaning back in pain, eyes closed, one frame." |
| Guerreiro `war` | `win.png` | "Pixel art sprite, victory pose, sword planted in the ground, cape flowing." |
| Arqueira `arc` | `hurt.png`, `hurt2.png` | "Pixel art sprite, getting hit, stumbling backwards, bow held low." |
| Arqueira `arc` | `win.png` | "Pixel art sprite, victory pose, spinning an arrow between fingers, smiling." |
| Mago `mag` | `hurt.png`, `hurt2.png` | "Pixel art sprite, getting hit, robe whipping back, staff held to the side." |
| Mago `mag` | `stun.png` | "Pixel art sprite, dizzy and stunned, swaying, stars around the head." |
| Mago `mag` | `down.png` | "Pixel art sprite, defeated, kneeling on the ground leaning on the staff." |
| Mago `mag` | `blink.png` | "Pixel art sprite, dissolving into ice shards while teleporting." |
| Feiticeiro `dk` | `win.png` | "Pixel art sprite, victory pose, floating slightly with purple aura, arms open." |

Com os frames de dano (`hurt`), eu ligo a animação de levar golpe em todos os personagens, e com `win` entra uma pose de vitória no K.O.

## Arte pintada da tela de escolha (estilo ilustrado)
A tela de escolha usa o sprite do herói em tamanho grande. Se existir `assets/<classe>/selecao.png`, ela entra no lugar do sprite sozinha (sem mexer no código). Formato: PNG com **fundo transparente**, mais ou menos **900x1000**, herói de corpo inteiro com os pés na borda de baixo, virado levemente para a esquerda (ele fica no lado direito da tela).

Estilo: ilustração pintada à mão, cores fortes, luz de recorte na cor do herói, contorno marcado (combina com o fundo azul-esverdeado das ruínas do Santuário). Não é pixel art.

> Same character as the reference image, same outfit and colors. Hand-painted stylized game illustration, bold saturated colors, clean shapes, strong rim light in **[COR]**, dynamic action pose **[POSE]**, full body, feet touching the bottom edge, three-quarter view facing slightly left, transparent background, no text, no logo, no frame.

Negative prompt: `pixel art, blurry, photo, 3d render, extra limbs, cropped feet, text, watermark, background scenery`.

| Herói | Pasta | [COR] | [POSE] |
|---|---|---|---|
| Valeron | `war` | warm orange and gold | leaping forward with sword raised, scarf flowing |
| Lyra | `arc` | bright green | mid-air, bow fully drawn with a glowing arrow |
| Thalion | `mag` | icy blue | staff raised, frost runes swirling around |
| Nyxar | `dk` | deep purple | floating, dark energy orb in hand, cape spreading |
| Brom | `brom` | lava orange and red | hammer slammed down, cracks and embers |
