# Efeitos de skill em camadas (visual + som)

Cada herói tem **um arquivo**: `data/efeitos_skill/<heroi>.json`. Tudo o que aparece e toca numa skill sai dele: camadas, tempos, cores, intensidade e sons. Para ajustar um efeito, mude o JSON, sem mexer no código.

| O quê | Onde |
|---|---|
| Efeitos de um herói | `data/efeitos_skill/<heroi>.json` |
| Peças prontas, paleta padrão e tetos | `data/efeitos_skill/_base.json` |
| Exemplos que funcionam | `data/efeitos_skill/exemplo.json` |
| Relógio e som | `nucleo/efeitos_skill.gd` |
| Desenho | `arena3d/vfx_camadas_3d.gd` e `shaders/vfx_camada_*` |
| Desenhos 2D de três tons | `assets/vfx/pecas_2d/` (regras: `docs/PECAS_2D.md`) |

O efeito **nunca** causa dano nem muda a luta.

## Como chamar

A chave é sempre `"<heroi>/<skill>"`.

**Skill com área** (o caso mais comum). Basta um campo novo no `add_area` que já existe:

```gdscript
g.add_area({"x": x, "y": y, "r": 90.0, "delay": 0.35, "owner": m, ..., "efx": "daiken/q1"})
```

A área passa sozinha o centro, o raio, o instante do golpe e o fim, e dispara `acerto` em cada vítima. O anel, o clarão e o som genéricos dessa área deixam de aparecer. `"efx_variante": "beta"` troca a variante. Se a receita não existir, o jogo avisa no console e usa o efeito antigo.

**Sem área** (dash, projétil, passo pesado, evento avulso):

```gdscript
g.fx.skill("atlas/passo", m, {"x": x, "y": y})                          # evento solto numa posição
g.fx.skill("daiken/basico1", m, {"impacto": 0.18, "raio_px": 60.0})     # impacto em segundos a partir de agora
g.fx.skill_acerto("daiken/basico1", m, alvo)                            # na vítima, quando o dano entra
g.fx.skill_nivel("atlas/shift", m, 0.7)                                 # camada contínua: chamar a cada quadro, 0 a 1
g.fx.skill_cancelar(m, "daiken/r")                                      # canalização interrompida
```

Opções do dicionário: `impacto`, `saida` (segundos), `x`, `y`, `angulo`, `raio_px`, `variante`.

Chame no lugar onde a skill é simulada (anfitrião). O convidado recebe a chamada pela rede e roda a mesma receita no PC dele. Não chame de novo no convidado.

## Fases

| Fase | Conta a partir de |
|---|---|
| `preparo` | começo da skill |
| `impacto` | instante do golpe. `atraso` negativo começa antes (o corte abre 0,05 s antes do dano) |
| `saida` | fim da área, ou impacto + `saida_apos` (0,12 s) |
| `acerto` | na hora, em cada inimigo atingido |
| `continuo` | enquanto `skill_nivel` manda intensidade |

## Exemplo

```json
{
  "paleta": {"principal": "5fc4ff", "nucleo": "ffffff"},
  "variantes": {"beta": {"paleta": {"principal": "ff5a4a"}, "escala": 1.1, "a_mais": {"q1": {"acerto": [{"usa": "faiscas"}]}}}},
  "skills": {
    "q1": {
      "preparo": [
        {"usa": "carga_no_osso", "osso": "Palma.R"},
        {"tipo": "som", "som": "swing", "vol_db": -5}
      ],
      "impacto": [
        {"usa": "corte_2d", "atraso": -0.05},
        {"tipo": "som", "som": "war_corte", "atraso": -0.02, "vol_db": -3},
        {"tipo": "tremor", "forca": 3}
      ],
      "acerto": [{"usa": "estouro_2d"}, {"tipo": "som", "som": "hit", "vol_db": -4}],
      "saida": [{"usa": "poeira_2d", "tamanho_raios": 0.6}]
    }
  }
}
```

`{"usa": "peca"}` traz uma peça de `_base.json` (ou de `"modelos"` do próprio herói). Os campos ao lado escrevem por cima, e os atrasos somam. Cor `"@principal:0.5"` é a cor da paleta com 50% de opacidade.

**Efeito só com 2D:** use `corte_2d`, `estouro_2d`, `riscos_2d`, `poeira_2d`, `chama_2d`, ou qualquer folha de sprites com `"tipo": "sprite"`. Nenhuma camada 3D é obrigatória. Com `"desenho": true` a folha é lida em três tons (escuro contorno, médio cor do herói, claro núcleo) e serve para qualquer paleta.

## Tipos de camada

Campos comuns: `atraso` (s), `vida` (s), `cor`, `nucleo`, `cor_fim`, `intensidade`, `cobre` (0 só luz, 1 tinta cheia), `altura_m`, `frente_m`, `frente_raios`, `lado_m`, `ordem`, `segue`, `importancia` (`enfeite`, `normal`, `essencial`), `ate_impacto` ou `ate_saida` (dura até aquele instante), `sobra_s` (com `ate_impacto`, segura a camada mais um pouco para emendar com a receita seguinte).

`ancora`: `dono` (padrão), `osso` (com `"osso": "nome"`), `alvo` (padrão no `acerto`), `ponto` (centro da área).

| Tipo | Serve para | Campos próprios |
|---|---|---|
| `sprite` | arte 2D, disco de luz | `textura`, `grade`, `desenho`, `colorido`, `forma` (`disco`, `chama`, `arco_chama`), `plano` (`camera`, `chao`, `em_pe`), `tamanho_m` ou `tamanho_raios`, `escala` [começo, fim], `giro`, `giro_sorteado`, `gira_graus_s`, `pela_mira`, `inverte`, `entra`, `sai`, `erosao`, `mistura`, `perto_m` |
| `anel` | onda e aviso no chão, com a beira roída (não desenha círculo) | `terra` (1 pedra rachada em brasa, 0 energia rasteira), `abre` (fração da vida até chegar na beira), `aviso` (1 = a área inteira já aparece fraca), `vida_mult`, `tamanho_raios`, `entra`, `sai` |
| `muro` | parede de fogo em volta de um ponto | `muro_m` (altura), `tamanho_raios`, `escala`, `entra`, `sai` |
| `corte` | fita em arco 3D | `raio_raios` ou `raio_m`, `raio_interno`, `arco_graus`, `alturas_m`, `inclina_graus`, `inverte`, `varre`, `cauda` |
| `rastro` | fita que segue a arma ou a mão | `osso`, `base`, `ponta` (metros no osso), `cauda_s`. Com `alcance_raios` vira um corte em lua que gira junto com a arma e vai até essa fração do raio da área (`raio_interno`: até onde a lua engorda para dentro). Use no `preparo`, no lugar de `corte_2d`, quando o golpe varre de lado |
| `particulas` | faísca, fumaça, pedra, cristal | `forma`, `quantidade` ou `por_segundo`, `velocidade`, `direcao`, `abertura_graus`, `gravidade`, `freio`, `tamanhos_m`, `cresce`, `espalha_m`, `puxa` |
| `luz` | clarão no cenário | `energia`, `alcance_m` |
| `cena` | uma cena `.tscn` ou `.glb` própria. Se o script dela tiver `andar(t, vida, ativa)`, é chamado a cada quadro no tempo da luta (exemplo: `assets/mag/efeitos/zero_absoluto.gd`) | `cena` |
| `som` | arquivo de `assets/sfx` | `som`, `vol_db`, `tom`, `tom_varia`, `so_dono`, `cansa`, `intervalo_s` (só no `continuo`) |
| `tremor` | câmera e pausa curta | `forca`, `alcance_m`, `pausa_s` |

O eixo da lâmina muda de modelo para modelo. No osso `Espada` do Valeron ela vai no Z: `"base": [0, 0, 0.7], "ponta": [0, 0, 1.8]`. Na Vesper, as adagas são os ossos `Adaga_D_2` (na mão esquerda do esqueleto) e `Adaga_E_2`. Teste o eixo com a prova.

No `continuo`, `tamanho_nivel` e `opacidade_nivel` são pares [em 0, em 1]. `corte`, `luz` e `tremor` não funcionam nessa fase.

## Fogo e chão

Todo fogo de skill usa o mesmo desenho: três tons com corte seco, feito na placa, sem folha de sprites. A conta fica em `shaders/chama_viva.gdshaderinc`. Só `cor` e `nucleo` mudam de herói para herói; o contorno escuro sai da própria `cor`.

- `chama_2d`: tufo em pé, virado para a câmera.
- `muro_fogo`: explosão ou coroa de fogo em volta de um ponto.
- `corte_chama`: fogo deitado seguindo o golpe. Campos: `arco_graus` (360 = volta inteira), `r0` e `r1` (raio no começo e no fim, de 0 a 1), `largura_faixa`, `bracos`, `varre`.

No chão não há círculo em volta. `aviso_chao` e `onda_chao` racham a pedra quando o arquivo do herói tem `"terra": 1`; sem o campo, correm como energia pelo chão. `fx.ring()` também vira onda no chão na partida 3D.

Área que dura (`dur` maior que zero) ganha o chão sozinha em `arena3d/chao_vivo_3d.gd`: beira na cor do herói, vermelha se for do inimigo. Com receita (`efx`) ela desenha só a beira. Rastro de dash: dê às áreas o mesmo texto em `"trilha"` e a posição em `"ordem"`, e elas viram uma faixa única com labaredas (`"trilha_alto"` muda a altura do fogo). O aviso vermelho do golpe inimigo continua em `interface/indicadores.gd`.

`confete` solta papel picado e estrelas de ouro, para toda skin da linha Grand Circus (`arena3d/confete_3d.gd`): `quantidade`, `estrelas` (fração que vira estrela), `espalha_m`, `forca`, `altura_m`. Todos os papéis da tela são uma chamada de desenho só.

Uma variante também troca peças inteiras: `cenas` (`{"de": cena do herói, "cena": a da skin}`) e `texturas` (`{"de": desenho do herói, "textura": o da skin}`). Exemplo: `circo` em `data/efeitos_skill/mori.json`.

O tiro 2D de uma skin vem de `tiro_folha`, em `data/skins_<heroi>.json`: um nome vale para todos os tiros, e `{"q": "vorana_circo_q"}` troca só o daquela skill. A largura fica em `larguras_px` de `data/projeteis.json`. Figura que tem pé e cabeça entra também em `de_pe`, para não voar de ponta-cabeça quando o tiro vai para a esquerda.

`penas` (campo `quantidade`) solta as penas em chamas da skin Arauto da Fênix, desenhadas em `arena3d/solenne_fenix_3d.gd`. `a_mais`, dentro da variante, acrescenta camadas a uma skill só naquela skin de herói.

## Juicy sem poluir

Os tetos ficam em `limites`, no `_base.json`. Quando a tela enche, as notas menores perdem espaço primeiro dentro de cada categoria. Avisos e essenciais mantêm o teto completo. Em `data/notas_skill.json`, ajuste a tecla de cada receita, as notas e a opacidade. Efeitos próprios ou que acertam você ficam em 100%. O som dos demais continua 3 dB mais baixo, e som repetido perde volume.

## Conferir

```
godot --headless --path . -s res://ferramentas/testar_um.gd -- teste_efeitos_skill
xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 -s res://ferramentas/prova_efeitos.gd -- <pasta> daiken basico,q,daiken/q1 dojo
python3 ferramentas/montar_prova_efeitos.py <pasta>
```

O teste valida todos os arquivos da pasta (peça, som, textura e tipo que não existem). A prova grava os quadros na câmera do jogo e anota cada som; o segundo comando monta GIF, MP4 com áudio e a tabela de sincronia. Use `n=60` no lugar de `dojo` para a luta cheia.
