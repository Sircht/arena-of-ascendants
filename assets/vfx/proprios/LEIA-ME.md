# Efeitos próprios

Esta pasta guarda os efeitos animados com arte do próprio jogo. Cada efeito é um PNG com os quadros lado a lado e o fundo transparente. O tamanho de cada quadro fica em `proprios.json`:

```json
"explosao_gelo": {"frames": 6, "w": 160, "h": 149}
```

Um efeito daqui ganha do efeito de mesmo nome em `assets/vfx/terceiros/`. Para trocar um efeito de terceiros por um próprio:

1. Salve aqui o PNG com o mesmo nome do de terceiros.
2. Adicione o nome ao `proprios.json`.

O código não muda.

Efeitos que já foram trocados: explosao_roxa, explosao_gelo, impacto_fogo, brilho_hit, slash_branco, coluna_fogo e corte_impacto.

Efeitos novos já em uso:

- **Thalion:** rajada_gelo (Estilhaço), flecha_gelo (Lança), muro_gelo_surge (Muralha), anel_gelo (Zero Absoluto) e vortice_gelo (Blink).
- **Nyxar:** correntes (Corrente), espiral_roxa (Passo Sombrio) e buraco_negro (Eclipse).
- **Valeron:** escudo_runico (Guarda).
- **Brom:** martelada_chao (Terremoto), explosao_rocha (Colosso) e cura_dourada (Rugido).

Prontos, mas ainda sem uso no código: bola_fogo, sopro_fogo, raio_eletrico, raio_arcano, estrela_dourada, corte_vento_verde e poeira. A poeira é cinza para poder ser pintada da cor do chão.
