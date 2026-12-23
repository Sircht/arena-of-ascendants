# Nocthar: modelo, rig, animação e efeitos

Pacote separado do Nocthar (classe `dk` no código). Tudo aqui é visual: nenhum dano, recarga, alcance ou regra mudou, e o `teste_nocthar.gd` trava os números das skills.

## Skills reais encontradas no repositório

| Tecla | Nome | O que faz de verdade (`herois/skills_dk.gd`, `data/balance.json`) | Animação |
|---|---|---|---|
| Básico | Orbes | Solta um orbe teleguiado na hora do clique, alternando a mão de saída. | `attack` |
| Q | Corrente de Almas | Projétil a 500 px/s, alcance 270. Se acerta, puxa e atordoa por 1,2 s. | `q_corrente` ao lançar, `q_puxao` só se acertar |
| E | Passo Sombrio | 1º toque marca um ponto. 2º toque, em até 4 s, teleporta para lá e explode em raio 65. | `e_marca` e `e_chegada` |
| R | Eclipse | Aviso de 0,78 s, depois 1,4 s sugando em raio 101 (4,2 m), e explode atordoando. | `ult_eclipse` |
| Shift | Névoa | Dash muito curto que deixa rastro de lentidão. | `dash` |

## Onde o repositório é diferente do pedido

1. **E não é zona de eclipse.** É marca mais teleporte com explosão na chegada. Animei a skill real.
2. **Shift existe** e não estava no resumo. Tem animação própria.
3. **O Q antigo mostrava corrente durante o voo** (estava pintada no projétil) e nada ligava ao alvo no acerto. Agora é o contrário: voa sem corrente, e ela só aparece quando acerta.
4. Dano e morte usavam clipes do KayKit. Agora são clipes próprios. Os do KayKit continuam disponíveis no código.
5. Não há caminhada: a locomoção é só `run`.

## O corpo

- 2,06 m, proporção normal dos heróis, 27.180 triângulos, um atlas de 2048, dois materiais.
- A lua dourada da sheet virou a armação do orbe. A mão fecha no arco de baixo e o orbe fica logo acima da palma, então nada flutua. `medir_pegada.py` mede a sobreposição: 1,5 mm no pior ponto, em todos os clipes com ele vivo.
- Na morte a mão abre e a lua cai deitada no chão com o orbe apagado.
- Passada medida em 86 px/s, gravada em `vel_ref`, então o pé não escorrega na velocidade normal do herói.
- Ossos seguem o padrão do repositório (`hips`, `spine`, `hand.L`, `foot.R`, `capeC_1`, `coatFR_1`), com uma raiz `root` acima do quadril.

## Arquivos

Só do Nocthar:

- `assets/dk/3d/nocthar.glb` e `.import`: modelo, rig e 12 clipes.
- `assets/vfx/projeteis/dk_q_aliado.png` e `dk_q_inimigo.png`: Q sem corrente, mesmo formato de antes.
- `arena3d/nocthar_visual.gd` e `data/nocthar_visual.json`: corrente do Q e eclipse 3D do R.
- `herois/skills_dk.gd`: só três enfeites do R saíram (`vfx_loop`, `decal`, `fx`), porque cobriam o eclipse novo.
- `ferramentas/nocthar/`: scripts que geram tudo. `ferramentas/prova_nocthar.gd` e `nocthar_partida.gd` geram as provas.
- `ferramentas/testes/teste_nocthar.gd`.
- `docs/provas/nocthar/`: GIFs e prints.

Compartilhados, com edição mínima:

- `data/herois_3d.json`: só o bloco `dk`.
- `arena3d/jogo_base.gd`: seis linhas que declaram, criam e atualizam `nocthar_visual`.
- `arena3d/heroi_visual_3d.gd`: duas linhas, `terminar_golpe`. Só vale para o herói que liga isso no JSON.
- `ferramentas/testes/teste_kaykit_herois.gd`: aceita `die` próprio além de `kaykit/die`.
- `ferramentas/testar.gd`: uma linha chamando o teste novo.

## Como integrar

1. Este pacote não depende do Boreas nem do Brom e pode entrar em qualquer ordem. Sugestão: Nocthar, Boreas, Brom.
2. As edições em `heroi_visual_3d.gd` e `teste_kaykit_herois.gd` foram combinadas com o pacote do Boreas com texto idêntico. Quem entrar em segundo fica com uma cópia só do trecho.
3. Depois de juntar, abrir o projeto uma vez no Godot 4.7 para importar o GLB. Ele extrai `nocthar_pintura.png` sozinho.
4. Rodar `ferramentas/testar.bat` e esperar TUDO OK.
5. O modelo antigo, `assets/dk/3d/nyxar.glb`, ficou no lugar. Para voltar a ele, basta reverter o bloco `dk` do JSON.

## Limites

- A pintura do atlas é gerada por script (volumes, luz de cima, filetes e emblemas), não pintada à mão por um artista. Um passe manual por cima do `nocthar_pintura.png` melhora rosto e tecidos sem mexer no resto.
- A corrente foi testada com a partida local e por teste automático. Ela lê só dados que já vão pela rede, mas não rodei uma partida com dois computadores.
- O ícone e o retrato do herói na interface continuam os antigos.

## Refazer

```
python ferramentas/nocthar/gerar.py
python ferramentas/nocthar/projetil.py
python ferramentas/nocthar/medir_pegada.py
```

Precisa de Python com `bpy` 5.x, `numpy`, `scipy` e `Pillow`.
