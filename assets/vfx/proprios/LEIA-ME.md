# Efeitos próprios

Esta pasta guarda os efeitos animados com arte do próprio jogo. Cada efeito é um PNG com os quadros lado a lado e o fundo transparente. O tamanho de cada quadro fica em `proprios.json`:

```json
"explosao_gelo": {"frames": 6, "w": 160, "h": 149}
```

Um efeito daqui ganha do efeito de mesmo nome em `assets/vfx/terceiros/`. Para trocar um efeito de terceiros por um próprio:

1. Salve aqui o PNG com o mesmo nome do de terceiros.
2. Adicione o nome ao `proprios.json`.

O código não muda.

Todos os efeitos de terceiros já têm versão própria aqui: explosao_roxa, explosao_gelo, impacto_fogo, brilho_hit, slash_branco, coluna_fogo, corte_impacto, bola_fogo, arco_fogo_azul, corte_fogo, domo_roxo, espada_fogo, espada_gelo, flecha_fogo, lanca_gelo, orbe_roxo, portal_roxo, projetil_sombrio, raio_slash, respingo, slash_ciano, slash_vento e vento_chao. Por isso `USE_THIRD_PARTY` está desligado em `mundo/fx.gd`.

Arte nova com fundo preto: o fundo vira transparente pelo brilho de cada pixel (quanto mais escuro, mais transparente), igual aos outros efeitos desta pasta.

Efeitos novos já em uso:

- **Thalion:** rajada_gelo (Estilhaço), flecha_gelo (Lança), muro_gelo_surge (Muralha), anel_gelo (Zero Absoluto) e vortice_gelo (Blink).
- **Nyxar:** correntes (Corrente), espiral_roxa (Passo Sombrio) e buraco_negro (Eclipse).
- **Valeron:** escudo_runico (Guarda).
- **Brom:** martelada_chao (Terremoto), explosao_rocha (Colosso) e cura_dourada (Rugido).

Prontos, mas ainda sem uso no código: bola_fogo, sopro_fogo, raio_eletrico, raio_arcano, estrela_dourada, corte_vento_verde e poeira. A poeira é cinza para poder ser pintada da cor do chão.
