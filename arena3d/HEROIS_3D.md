# Heróis 3D animados no lugar dos sprites

Spec executável para integrar Valeron e Brom (e depois Lyra, Thalion, Nyxar) como GLB
animados no mapa base 3D. O código já está pronto e testado com um GLB de caixa gerado
na hora; falta só pôr os GLB de verdade e acertar os números do `data/herois_3d.json`.

## Revisão do plano (o que muda em relação a "instanciar GLB, trocar sprite, sincronizar dano, rede")

| Plano | Decisão | Por quê |
|---|---|---|
| Instanciar o GLB | Um modelo por vaga de lutador (`corpos` de `jogo_base.gd`), recriado só se a classe mudar. Escala e pés no chão automáticos (`altura_m`). | Sem custo por quadro; o GLB pode vir do Blender em qualquer escala. |
| Trocar o sprite | Por herói, pelo JSON. Herói sem GLB continua em sprite, sem código. `-- --sprites` força tudo em sprite. | Valeron e Brom entram já; Lyra/Thalion/Nyxar entram quando o rig ficar pronto. |
| Sincronizar ataque/dano | **A animação segue a simulação, nunca o contrário.** Nada de *method track* ou sinal da animação causando dano. O `main.gd` guarda em `m.seq_hit` quando o golpe acerta (o `delay` da área) e o boneco acelera ou freia o clipe para o frame de impacto cair nesse instante. | Dano decidido pela animação quebraria o servidor autoritativo, os testes headless (sem render) e os bots, e daria tempos diferentes no anfitrião e no convidado. Assim, mudar `atraso` no `balance.json` já arrasta a animação junto. |
| Rede | **Nenhuma mensagem nova.** O boneco lê só campos do `Fighter` que já vão no snapshot (`seq`, `seq_t`, `seq_left`, `f`, `vx/vy`, `dash`, `stun`, `hp`...). Campo novo: `seq_hit` (1 float, entra sozinho). O convidado recebe o golpe ~33 ms depois e o boneco adianta o clipe esse tanto. | Convidado anima igual ao anfitrião sem RPC de animação. |
| AnimationTree | Não por enquanto: `AnimationPlayer` com crossfade (0,12 s; golpe 0,05 s). | O estado já vem decidido da simulação; uma máquina de estados no AnimationTree duplicaria a regra. Se o diretor de arte pedir correr + atacar ao mesmo tempo (corpo de cima / de baixo), aí vale um AnimationTree com blend por osso. |

Outros pontos:
- **Hitstop e congelado** param a pose (o boneco avança o relógio à mão, `ANIMATION_CALLBACK_MODE_PROCESS_MANUAL`).
- **Para onde olha**: corre olhando para onde anda; ao atacar, mirar, bloquear ou carregar, vira na hora para a mira (`virar_para` no JSON muda isso).
- **Fog**: o corpo inteiro (sprite ou 3D) já some pelo `seen_by`. O recorte de rastro por trecho do branch local não depende do boneco; se o rastro do dash copiar a textura do sprite, ele vai precisar de outra fonte para heróis 3D (fica para depois).
- **VFX híbridos** (branch local): não dependem disto. O VFX de impacto nasce no `area_impact`, no mesmo instante do frame de impacto, então casa sozinho quando entrar.
- **Câmera**: `altura_m` é a altura real do herói em pé. Ajuste olhando na câmera do jogo (12,5 m / 38°), não no Blender.

## Arquivos

- `arena3d/heroi_visual_3d.gd` — o boneco 3D (só desenha).
- `arena3d/jogo_base.gd` — cada corpo ganhou o filho `Modelo3D`; usa 3D quando a classe tem GLB.
- `data/herois_3d.json` — modelo, clipes, impacto, loops, altura, giro, por herói.
- `nucleo/lutador.gd` — campo `seq_hit`.
- `main.gd` — `set_sp` zera `seq_hit`; `add_area` e `spawn_proj` marcam o 1º golpe da sequência (`_marcar_impacto`). Só informação de desenho, a regra não mudou.
- `ferramentas/testes/teste_visual_3d.gd` — teste (entra no `testar.gd`).
- `ferramentas/print_herois_3d.gd` — partida de 8 com prints e lista das animações que tocaram.

## Passo a passo (Muse)

1. **Exportar do Blender** (glTF 2.0 binário `.glb`):
   - Personagem de frente para −Y do Blender (vira +Z no Godot). Se ficar de costas, `giro_graus: 180`.
   - Animações **no lugar** (sem andar o osso raiz): quem move o herói é a simulação.
   - Uma *action* por animação, com os nomes do JSON: `idle`, `run`, `dash`, `stun`, `hurt`, `die`, `block` e os golpes `atk1`, `atk2`, `atk3`, `q`, `e`, `r`. Nome diferente? Troque no JSON (`clipes` / `golpes`), não no código.
   - Export: *Animation → Actions* (todas), *Always Sample Animations*, 30 fps.
2. **Pôr no projeto**: `assets/war/3d/valeron.glb` e `assets/brom/3d/brom.glb` (caminhos do JSON). Abra o editor uma vez para importar e suba o `.glb.import` junto, como já é feito com os PNG.
3. **Medir o impacto** de cada golpe no Blender: frame em que a arma encosta ÷ fps. Ex.: frame 4 a 30 fps = `0.133`. Escreva em `impacto` (`atk1`, `atk2`, `atk3`, `q`, `r`...). Os valores atuais são chute.
4. **Testar sem jogar**: `godot --headless --path . -s res://ferramentas/testar.gd` → precisa de **TUDO OK** e da linha `visual 3d: ... ok = true`.
5. **Ver em partida**: `godot --path . -s res://ferramentas/print_herois_3d.gd -- prints war` (e `brom`). Saída esperada: `lutadores em 3D agora: N` com N ≥ 1 e a lista de animações com `golpe:atk1`, `run`, `dash`... Para provar um GLB sem mexer no JSON: `... -- prints war C:/caminho/valeron_v07.glb`.
6. **Conferir a sincronia**: grave a tela a 60 fps num combo do Valeron e ande quadro a quadro. O número de dano e a faísca têm que sair no quadro em que a lâmina encosta. Adiantado ou atrasado: corrija o `impacto` daquele clipe (nunca o `atraso` do balance só por causa da arte).
7. **Rede**: LAN com 2 PCs, convidado de Brom. O golpe do Brom visto pelo anfitrião e pelo convidado tem que ter a mesma pose no impacto.
8. **Próximos heróis**: bloco novo no JSON copiando o do Valeron. Os nomes em `golpes` são o 1º quadro de cada `g.set_sp` em `herois/skills_<classe>.gd` (ex.: Lyra usa `shot3`, `pierce3`, `pierce2`, `trap1`, `ult1`, `land`; sem número também vale, então `shot` e `pierce` cobrem as variações).

## Critério de pronto

- `testar.gd` TUDO OK.
- Valeron e Brom em 3D no mapa base; outros heróis em sprite, sem erro.
- Impacto no quadro certo (passo 6) em atk1/atk2/atk3/q/r de cada um.
- Convidado vê as mesmas animações (passo 7).
- Sem queda de FPS com 8 heróis 3D na tela (o print tool mostra a partida cheia).
- Binários: GLB pesa; se o repositório for crescer com muitos modelos, vale ligar Git LFS para `*.glb` e `*.blend` antes do primeiro push deles.
