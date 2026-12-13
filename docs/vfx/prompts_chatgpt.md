# Prompts para o ChatGPT (flipbooks e texturas de apoio)

> **NÃO EXECUTADO.** Nesta sessão não há acesso ao ChatGPT nem a geração de imagem; nenhum destes prompts foi rodado e nenhuma imagem foi gerada. Gerado por `ferramentas/vfx_skills/gerar_receitas.py` a partir de `assets/vfx/skills/vfx_skills.json`.

> **Para o Unreal/Niagara use `texturas_chatgpt.md`** (28 texturas sem duplicar, com tint). Os prompts abaixo são das 30 folhas JÁ COLORIDAS e pré-achatadas a 50° no estilo do jogo Godot: servem para trocar as folhas procedurais de `assets/vfx/skills/` direto, sem passar pelo Unreal.

## Como usar

1. Cole um prompt por conversa (o ChatGPT erra a grade quando são vários de uma vez).
2. Confira a imagem: tamanho exato em px, grade colunas×linhas, fundo transparente de verdade (abra num editor e veja o canal alpha). Se vier com fundo, use `ferramentas/fatiar_sprites.bat` para apagar o fundo ou peça de novo.
3. Se o tamanho vier errado, redimensione com **vizinho mais próximo** (nearest) para o tamanho exato; nunca bilinear.
4. Salve em `assets/vfx/skills/<heroi>/<id>_sheet.png` (o caminho do JSON).

## Checklist de licença (obrigatório para cada imagem)

- Pelos Termos de Uso da OpenAI, o usuário é dono da saída (output) que gerou, respeitadas as políticas de uso; confira a versão vigente dos termos no dia da geração.
- Registre no manifesto do pacote (o `vfx_skills.json`/manifesto de licenças do projeto, conforme o agente de licenças definir): **data**, **ferramenta/modelo**, **prompt exato** usado, **conta** (só o nome do dono, sem e-mail) e o arquivo resultante.
- Rejeite a imagem se ela lembrar claramente arte, personagem, logo ou efeito de um jogo existente. **BAPBAP é só referência de legibilidade, nunca copiar** (nem forma, nem paleta, nem composição).
- Não envie ao ChatGPT arte de terceiros (`assets/vfx/terceiros/`) como referência: essa arte não pode ser distribuída.
- Sem texto, sem marca d'água. Se aparecer, apague ou gere de novo.

## Texturas de apoio (compartilhadas)

**T_VFX_ruido_tile** (erosão/distorção):

```
Crie uma textura PNG de 128 × 128 px em tons de cinza, ruído orgânico suave (tipo nuvem/Perlin) que seja perfeitamente tileável (as bordas emendam em todas as direções), sem texto, sem padrão repetido óbvio, contraste médio, preto a branco.
```

**T_VFX_gradiente_radial** (brilho/núcleo):

```
Crie uma textura PNG de 64 × 64 px: gradiente radial branco no centro indo a totalmente transparente na borda, em pixel art com 5 degraus de brilho bem marcados (sem suavização), fundo transparente, sem texto.
```

**T_VFX_gradiente_linear** (ribbons):

```
Crie uma textura PNG de 128 × 16 px: faixa horizontal que vai de branco opaco à esquerda até transparente à direita, em 6 degraus de pixel art, bordas de cima e de baixo com 2 px mais escuros, fundo transparente, sem texto.
```

**T_VFX_elo_corrente** (Corrente de Almas, ribbon tileável):

```
Crie uma textura PNG de 32 × 16 px em pixel art: um elo de corrente espectral visto de lado, tileável na horizontal, cores #b866ff, #3a0f6e e #f3e6ff, fundo transparente, sem texto.
```

## Prompts por skill

### war_b — Combo (Valeron)

Saída: `res://assets/vfx/skills/war/war_b_sheet.png` (4×2 quadros de 128×128 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um corte de espada em arco visto de cima, rastro de lâmina curvo que nasce, abre e some.
Nome do efeito: "Combo" (habilidade básico (botão esquerdo) do herói Valeron). Descrição da jogabilidade: 3 golpes em arco. O terceiro empurra longe.
Formato EXATO: imagem PNG de 512 × 256 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 128 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 24 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ffc766, secundária #ff6a1f, núcleo/brilho #fff4d6, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### war_q — Golpe Sísmico (Valeron)

Saída: `res://assets/vfx/skills/war/war_q_sheet.png` (4×2 quadros de 192×128 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma onda de choque em leque saindo do chão para a frente, com poeira e lascas de pedra.
Nome do efeito: "Golpe Sísmico" (habilidade Q do herói Valeron). Descrição da jogabilidade: Cone com atraso que atordoa. Super armor durante o golpe.
Formato EXATO: imagem PNG de 768 × 256 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 128 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 16 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ffc766, secundária #ff6a1f, núcleo/brilho #fff4d6, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### war_e — Guarda de Ferro (Valeron)

Saída: `res://assets/vfx/skills/war/war_e_sheet.png` (4×2 quadros de 128×128 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um escudo rúnico de energia na frente do personagem: surge, pulsa em loop, se desfaz.
Nome do efeito: "Guarda de Ferro" (habilidade E do herói Valeron). Descrição da jogabilidade: Segure para bloquear. Nos primeiros 0,25 s vira parry e atordoa.
Formato EXATO: imagem PNG de 512 × 256 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 128 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 14 fps. Os quadros 2 a 5 precisam fechar um loop perfeito (o quadro 5 emenda de volta no 2). Os quadros 0 a 1 são a entrada (aparecendo) e tocam só uma vez antes do loop. Os quadros 6 a 7 são a saída (sumindo).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ffc766, secundária #ff6a1f, núcleo/brilho #fff4d6, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### war_r — Quebra-Terra (Valeron)

Saída: `res://assets/vfx/skills/war/war_r_sheet.png` (4×2 quadros de 192×160 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: o impacto de um herói pousando de um salto: cratera, anel de choque, poeira e lascas.
Nome do efeito: "Quebra-Terra" (habilidade R (ultimate) do herói Valeron). Descrição da jogabilidade: Salta até o cursor e esmaga a área.
Formato EXATO: imagem PNG de 768 × 320 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 160 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 16 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ffc766, secundária #ff6a1f, núcleo/brilho #fff4d6, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### war_s — Investida (Valeron)

Saída: `res://assets/vfx/skills/war/war_s_sheet.png` (4×2 quadros de 192×96 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um rastro horizontal de avanço rápido (dash) com linhas de velocidade e poeira.
Nome do efeito: "Investida" (habilidade SHIFT do herói Valeron). Descrição da jogabilidade: Avanço de ombro que empurra quem estiver na frente.
Formato EXATO: imagem PNG de 768 × 192 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 96 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 24 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ffc766, secundária #ff6a1f, núcleo/brilho #fff4d6, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### arc_b — Tiro (Lyra)

Saída: `res://assets/vfx/skills/arc/arc_b_sheet.png` (4×1 quadros de 128×48 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma flecha de energia em voo, vista de lado/cima, com brilho na ponta (loop).
Nome do efeito: "Tiro" (habilidade básico (botão esquerdo) do herói Lyra). Descrição da jogabilidade: Toque para tiro rápido. Segure para carregar um tiro forte.
Formato EXATO: imagem PNG de 512 × 48 px, grade de 4 colunas × 1 linhas, 4 quadros de 128 × 48 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 20 fps. Os quadros 0 a 3 precisam fechar um loop perfeito (o quadro 3 emenda de volta no 0).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ccff80, secundária #3fbf6a, núcleo/brilho #f4ffe0, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### arc_q — Flecha Perfurante (Lyra)

Saída: `res://assets/vfx/skills/arc/arc_q_sheet.png` (4×1 quadros de 160×48 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma flecha perfurante longa e brilhante em voo com rastro de energia (loop).
Nome do efeito: "Flecha Perfurante" (habilidade Q do herói Lyra). Descrição da jogabilidade: Atravessa todos e causa mais dano de longe.
Formato EXATO: imagem PNG de 640 × 48 px, grade de 4 colunas × 1 linhas, 4 quadros de 160 × 48 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 24 fps. Os quadros 0 a 3 precisam fechar um loop perfeito (o quadro 3 emenda de volta no 0).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ccff80, secundária #3fbf6a, núcleo/brilho #f4ffe0, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### arc_e — Armadilha (Lyra)

Saída: `res://assets/vfx/skills/arc/arc_e_sheet.png` (4×2 quadros de 128×128 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma armadilha de espinhos no chão: abre (armando) e depois fica pulsando armada.
Nome do efeito: "Armadilha" (habilidade E do herói Lyra). Descrição da jogabilidade: Espinhos que prendem por 1 s quem pisar.
Formato EXATO: imagem PNG de 512 × 256 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 128 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 14 fps. Os quadros 4 a 7 precisam fechar um loop perfeito (o quadro 7 emenda de volta no 4). Os quadros 0 a 3 são a entrada (aparecendo) e tocam só uma vez antes do loop.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ccff80, secundária #3fbf6a, núcleo/brilho #f4ffe0, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### arc_r — Chuva de Flechas (Lyra)

Saída: `res://assets/vfx/skills/arc/arc_r_sheet.png` (4×2 quadros de 192×192 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma área circular no chão sendo atingida por uma chuva de flechas de energia.
Nome do efeito: "Chuva de Flechas" (habilidade R (ultimate) do herói Lyra). Descrição da jogabilidade: Área grande que machuca por 3 s.
Formato EXATO: imagem PNG de 768 × 384 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 192 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 14 fps. Os quadros 2 a 7 precisam fechar um loop perfeito (o quadro 7 emenda de volta no 2). Os quadros 0 a 1 são a entrada (aparecendo) e tocam só uma vez antes do loop.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ccff80, secundária #3fbf6a, núcleo/brilho #f4ffe0, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### arc_s — Rolamento (Lyra)

Saída: `res://assets/vfx/skills/arc/arc_s_sheet.png` (4×2 quadros de 192×96 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um rastro horizontal de avanço rápido (dash) com linhas de velocidade e poeira.
Nome do efeito: "Rolamento" (habilidade SHIFT do herói Lyra). Descrição da jogabilidade: Rola para trás e dispara uma flecha.
Formato EXATO: imagem PNG de 768 × 192 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 96 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 24 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ccff80, secundária #3fbf6a, núcleo/brilho #f4ffe0, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### mag_b — Estilhaço (Thalion)

Saída: `res://assets/vfx/skills/mag/mag_b_sheet.png` (4×2 quadros de 96×96 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um orbe de energia girando com faíscas (loop).
Nome do efeito: "Estilhaço" (habilidade básico (botão esquerdo) do herói Thalion). Descrição da jogabilidade: Projétil rápido que aplica 1 Frio.
Formato EXATO: imagem PNG de 384 × 192 px, grade de 4 colunas × 2 linhas, 8 quadros de 96 × 96 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 20 fps. Os quadros 0 a 7 precisam fechar um loop perfeito (o quadro 7 emenda de volta no 0).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #8ce0ff, secundária #2f7dff, núcleo/brilho #f0fbff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### mag_q — Lança de Gelo (Thalion)

Saída: `res://assets/vfx/skills/mag/mag_q_sheet.png` (4×2 quadros de 160×64 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma lança de gelo cristalina em voo com fragmentos e névoa fria (loop).
Nome do efeito: "Lança de Gelo" (habilidade Q do herói Thalion). Descrição da jogabilidade: Lenta e forte, aplica 2 Frio e empurra.
Formato EXATO: imagem PNG de 640 × 128 px, grade de 4 colunas × 2 linhas, 8 quadros de 160 × 64 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 16 fps. Os quadros 0 a 7 precisam fechar um loop perfeito (o quadro 7 emenda de volta no 0).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #8ce0ff, secundária #2f7dff, núcleo/brilho #f0fbff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### mag_e — Muralha de Gelo (Thalion)

Saída: `res://assets/vfx/skills/mag/mag_e_sheet.png` (4×2 quadros de 128×192 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma muralha de blocos de gelo surgindo do chão.
Nome do efeito: "Muralha de Gelo" (habilidade E do herói Thalion). Descrição da jogabilidade: Blocos que barram tiros e passagem. Dá para quebrar.
Formato EXATO: imagem PNG de 512 × 384 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 192 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 14 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #8ce0ff, secundária #2f7dff, núcleo/brilho #f0fbff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### mag_r — Zero Absoluto (Thalion)

Saída: `res://assets/vfx/skills/mag/mag_r_sheet.png` (4×2 quadros de 192×192 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma zona circular congelada no chão com cristais e névoa, pulsando em loop.
Nome do efeito: "Zero Absoluto" (habilidade R (ultimate) do herói Thalion). Descrição da jogabilidade: Zona gigante que causa dano, lentifica e acumula Frio.
Formato EXATO: imagem PNG de 768 × 384 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 192 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 12 fps. Os quadros 3 a 4 precisam fechar um loop perfeito (o quadro 4 emenda de volta no 3). Os quadros 0 a 2 são a entrada (aparecendo) e tocam só uma vez antes do loop. Os quadros 5 a 7 são a saída (sumindo).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #8ce0ff, secundária #2f7dff, núcleo/brilho #f0fbff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### mag_s — Blink (Thalion)

Saída: `res://assets/vfx/skills/mag/mag_s_sheet.png` (4×2 quadros de 128×160 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um teleporte: implosão de energia em espiral e flash.
Nome do efeito: "Blink" (habilidade SHIFT do herói Thalion). Descrição da jogabilidade: Teleporte curto na direção do movimento.
Formato EXATO: imagem PNG de 512 × 320 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 160 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 20 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #8ce0ff, secundária #2f7dff, núcleo/brilho #f0fbff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### dk_b — Orbes (Nyxar)

Saída: `res://assets/vfx/skills/dk/dk_b_sheet.png` (4×2 quadros de 96×96 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um orbe de energia girando com faíscas (loop).
Nome do efeito: "Orbes" (habilidade básico (botão esquerdo) do herói Nyxar). Descrição da jogabilidade: Orbe sombrio teleguiado que atravessa um inimigo.
Formato EXATO: imagem PNG de 384 × 192 px, grade de 4 colunas × 2 linhas, 8 quadros de 96 × 96 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 20 fps. Os quadros 0 a 7 precisam fechar um loop perfeito (o quadro 7 emenda de volta no 0).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #b866ff, secundária #3a0f6e, núcleo/brilho #f3e6ff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### dk_q — Corrente de Almas (Nyxar)

Saída: `res://assets/vfx/skills/dk/dk_q_sheet.png` (4×2 quadros de 192×96 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma corrente espectral com gancho sendo lançada para a frente.
Nome do efeito: "Corrente de Almas" (habilidade Q do herói Nyxar). Descrição da jogabilidade: Puxa o alvo até você e atordoa.
Formato EXATO: imagem PNG de 768 × 192 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 96 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 16 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #b866ff, secundária #3a0f6e, núcleo/brilho #f3e6ff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### dk_e — Passo Sombrio (Nyxar)

Saída: `res://assets/vfx/skills/dk/dk_e_sheet.png` (4×2 quadros de 128×128 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma marca/portal sombrio desenhado no chão, pulsando em loop.
Nome do efeito: "Passo Sombrio" (habilidade E do herói Nyxar). Descrição da jogabilidade: Marca um ponto. Aperte de novo em até 4 s para teleportar e explodir.
Formato EXATO: imagem PNG de 512 × 256 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 128 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 14 fps. Os quadros 2 a 7 precisam fechar um loop perfeito (o quadro 7 emenda de volta no 2). Os quadros 0 a 1 são a entrada (aparecendo) e tocam só uma vez antes do loop.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #b866ff, secundária #3a0f6e, núcleo/brilho #f3e6ff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### dk_r — Eclipse (Nyxar)

Saída: `res://assets/vfx/skills/dk/dk_r_sheet.png` (4×2 quadros de 192×192 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um buraco negro roxo sugando partículas e depois colapsando.
Nome do efeito: "Eclipse" (habilidade R (ultimate) do herói Nyxar). Descrição da jogabilidade: Buraco negro que suga e explode atordoando.
Formato EXATO: imagem PNG de 768 × 384 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 192 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 12 fps. Os quadros 1 a 2 precisam fechar um loop perfeito (o quadro 2 emenda de volta no 1). Os quadros 0 a 0 são a entrada (aparecendo) e tocam só uma vez antes do loop. Os quadros 3 a 7 são a saída (sumindo).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #b866ff, secundária #3a0f6e, núcleo/brilho #f3e6ff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### dk_s — Névoa (Nyxar)

Saída: `res://assets/vfx/skills/dk/dk_s_sheet.png` (4×2 quadros de 192×96 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um rastro horizontal de avanço rápido (dash) com linhas de velocidade e poeira.
Nome do efeito: "Névoa" (habilidade SHIFT do herói Nyxar). Descrição da jogabilidade: Dash com invencibilidade que deixa rastro que lentifica.
Formato EXATO: imagem PNG de 768 × 192 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 96 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 24 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #b866ff, secundária #3a0f6e, núcleo/brilho #f3e6ff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### brom_b — Martelada (Brom)

Saída: `res://assets/vfx/skills/brom/brom_b_sheet.png` (4×2 quadros de 160×128 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: o impacto de uma martelada pesada no chão, com faíscas e pedras.
Nome do efeito: "Martelada" (habilidade básico (botão esquerdo) do herói Brom). Descrição da jogabilidade: Duas marteladas. A segunda é pesada e atordoa rapidinho.
Formato EXATO: imagem PNG de 640 × 256 px, grade de 4 colunas × 2 linhas, 8 quadros de 160 × 128 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 16 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ff8c40, secundária #ff4026, núcleo/brilho #fff0c8, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### brom_q — Terremoto (Brom)

Saída: `res://assets/vfx/skills/brom/brom_q_sheet.png` (4×2 quadros de 192×160 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um terremoto circular: rachaduras e onda de choque em anel saindo do centro.
Nome do efeito: "Terremoto" (habilidade Q do herói Brom). Descrição da jogabilidade: Crava o martelo no chão: dano em volta e deixa lento.
Formato EXATO: imagem PNG de 768 × 320 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 160 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 14 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ff8c40, secundária #ff4026, núcleo/brilho #fff0c8, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### brom_e — Rugido (Brom)

Saída: `res://assets/vfx/skills/brom/brom_e_sheet.png` (4×2 quadros de 160×160 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma aura de fúria em volta do personagem, chamas subindo e ondas de rugido.
Nome do efeito: "Rugido" (habilidade E do herói Brom). Descrição da jogabilidade: Fica imparável, cura um pouco, ganha Fúria e deixa lento quem está perto.
Formato EXATO: imagem PNG de 640 × 320 px, grade de 4 colunas × 2 linhas, 8 quadros de 160 × 160 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 14 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ff8c40, secundária #ff4026, núcleo/brilho #fff0c8, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### brom_r — Colosso de Fúria (Brom)

Saída: `res://assets/vfx/skills/brom/brom_r_sheet.png` (4×2 quadros de 160×224 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma coluna de fogo/fúria subindo do chão na transformação do herói.
Nome do efeito: "Colosso de Fúria" (habilidade R (ultimate) do herói Brom). Descrição da jogabilidade: Com a Fúria no ápice, vira o Colosso: maior, mais dano, menos dano recebido, imparável e marteladas em onda de choque.
Formato EXATO: imagem PNG de 640 × 448 px, grade de 4 colunas × 2 linhas, 8 quadros de 160 × 224 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 12 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ff8c40, secundária #ff4026, núcleo/brilho #fff0c8, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### brom_s — Avalanche (Brom)

Saída: `res://assets/vfx/skills/brom/brom_s_sheet.png` (4×2 quadros de 192×96 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um rastro horizontal de avanço rápido (dash) com linhas de velocidade e poeira.
Nome do efeito: "Avalanche" (habilidade SHIFT do herói Brom). Descrição da jogabilidade: Corrida de ombro curta que empurra quem estiver na frente.
Formato EXATO: imagem PNG de 768 × 192 px, grade de 4 colunas × 2 linhas, 8 quadros de 192 × 96 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 24 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #ff8c40, secundária #ff4026, núcleo/brilho #fff0c8, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### ves_b — Corte Duplo (Vesper)

Saída: `res://assets/vfx/skills/ves/ves_b_sheet.png` (4×2 quadros de 128×128 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um corte de espada em arco visto de cima, rastro de lâmina curvo que nasce, abre e some.
Nome do efeito: "Corte Duplo" (habilidade básico (botão esquerdo) do herói Vesper). Descrição da jogabilidade: 2 cortes rápidos e um giro que empurra. Passiva: pelas costas +50% e pontos de Sombra (3 pontos = explosão).
Formato EXATO: imagem PNG de 512 × 256 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 128 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 24 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #54f0ff, secundária #9a4dff, núcleo/brilho #f0ffff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### ves_q — Corte em X (Vesper)

Saída: `res://assets/vfx/skills/ves/ves_q_sheet.png` (4×2 quadros de 128×128 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: dois cortes cruzados em X, o primeiro ciano e o segundo roxo.
Nome do efeito: "Corte em X" (habilidade Q do herói Vesper). Descrição da jogabilidade: 2 cortes em X. No alvo marcado o 2º corte dobra e deixa lento.
Formato EXATO: imagem PNG de 512 × 256 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 128 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 22 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #54f0ff, secundária #9a4dff, núcleo/brilho #f0ffff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### ves_e — Marca da Morte (Vesper)

Saída: `res://assets/vfx/skills/ves/ves_e_sheet.png` (4×2 quadros de 96×96 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma marca de caçador em espiral flutuando sobre o alvo, girando em loop.
Nome do efeito: "Marca da Morte" (habilidade E do herói Vesper). Descrição da jogabilidade: Marca o inimigo mais perto do mouse por 4 s: +20% de dano nele. Matar o marcado recarrega o SHIFT.
Formato EXATO: imagem PNG de 384 × 192 px, grade de 4 colunas × 2 linhas, 8 quadros de 96 × 96 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 12 fps. Os quadros 0 a 7 precisam fechar um loop perfeito (o quadro 7 emenda de volta no 0).
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #54f0ff, secundária #9a4dff, núcleo/brilho #f0ffff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### ves_r — Dança das Lâminas (Vesper)

Saída: `res://assets/vfx/skills/ves/ves_r_sheet.png` (4×2 quadros de 160×160 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: uma sequência de três cortes giratórios rápidos dentro de uma área circular.
Nome do efeito: "Dança das Lâminas" (habilidade R (ultimate) do herói Vesper). Descrição da jogabilidade: Some 1 s invisível e invencível, aparece na área e dá 3 cortes. O último executa quem ficar abaixo de 25%. Se não matar, volta.
Formato EXATO: imagem PNG de 640 × 320 px, grade de 4 colunas × 2 linhas, 8 quadros de 160 × 160 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 18 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #54f0ff, secundária #9a4dff, núcleo/brilho #f0ffff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

### ves_s — Passo Sombrio (Vesper)

Saída: `res://assets/vfx/skills/ves/ves_s_sheet.png` (4×2 quadros de 128×160 px).

```
Crie uma folha de sprites (sprite sheet) em pixel art para um efeito visual de jogo: um teleporte: implosão de energia em espiral e flash.
Nome do efeito: "Passo Sombrio" (habilidade SHIFT do herói Vesper). Descrição da jogabilidade: Blink curto. Mirando no marcado, aparece nas costas dele. Fica invisível por 1,5 s.
Formato EXATO: imagem PNG de 512 × 320 px, grade de 4 colunas × 2 linhas, 8 quadros de 128 × 160 px cada, lidos da esquerda para a direita e de cima para baixo, sem margem nem espaço entre quadros, cada quadro centralizado na própria célula sem invadir a vizinha. Toca a 20 fps. Animação de uma vez só (não precisa fazer loop): começa pequena, atinge o pico por volta do quadro 2 e termina quase invisível no último.
Fundo 100% transparente (canal alpha real, alpha reto, sem fundo xadrez desenhado, sem sombra projetada de fundo).
Estilo: pixel art nítida, pixels quadrados sem anti-aliasing nem desfoque, contorno legível, poucas cores. Paleta restrita a estes tons e variações de brilho deles: principal #54f0ff, secundária #9a4dff, núcleo/brilho #f0ffff, mais transparência.
Câmera: vista de cima inclinada a 50° (top-down 2.5D, ortográfica); o que está no chão aparece como elipse achatada, o que é vertical aparece em pé.
Proibido: texto, letras, números, logotipos, marcas d'água, personagens, interface, e qualquer imitação de arte, personagem ou efeito de um jogo existente. Crie um visual original.
Legibilidade: o formato do efeito deve ser reconhecível em 1 quadro pequeno; núcleo mais claro, borda bem definida.
```

