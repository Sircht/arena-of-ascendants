# ue_fonte: 28 texturas VFX (lote do Claude, 14/12/2026)

Geradas por código (Python, Pillow e numpy), arte própria. A especificação de cada uma está em
`docs/vfx/texturas_chatgpt.json`, e `manifesto.json` traz o tamanho e o sha256 de cada ficheiro.
O QC de 14/12 confirmou as 28 com o tamanho pedido e o sha256 certo. As costuras dos ficheiros
tileáveis medem: Perlin 2,6, Voronoi 3,7 a 4,5, gelo 0,4 e elo 0,0 (diferença média, 0 a 255).

No jogo (`arena3d/vfx_piloto_3d.gd`) entram como camada extra só nos efeitos genéricos:

- `FB_VFX_Corte_Arco` no slash;
- `FB_VFX_Onda_Choque_Chao` na onda;
- `T_VFX_Mascara_Anel` no Rugido;
- `T_VFX_Faixa_Rastro` na Avalanche;
- `FB_VFX_Impacto_Estouro` e `FB_VFX_Fumaca_Puff` na explosão.

Build-65: as outras 22 entram por skill, por cima do atlas Codex das 30 skills
(`assets/vfx/atlas_codex/`, build-60), que continua a ser a arte principal de cada skill
(`camada_ue` em `arena3d/vfx_piloto_3d.gd`):

- `FB_dk_r_Buraco_Negro` no Eclipse (Nyxar R), dissolvido pelo `T_VFX_Ruido_Perlin_Tile`;
- `T_dk_q_Elo_Corrente` na Corrente de Almas (Nyxar Q) e `T_dk_e_Runa_Portal` no Passo Sombrio (Nyxar E);
- `FB_war_e_Escudo_Runico` na Guarda de Ferro e `T_war_r_Espada_Fogo` no Quebra-Terra (Valeron);
- `T_mag_q_Lanca_Gelo` na Lança de Gelo, `T_mag_Cristal_Gelo` no Zero Absoluto e na Muralha,
  `T_mag_Gelo_Superficie_Tile` na Muralha, com `T_VFX_Ruido_Voronoi_Tile` a dissolver o gelo;
- `T_arc_Flecha` na Chuva de Flechas e `FB_arc_e_Armadilha_Espinhos` na Armadilha (Lyra);
- `FB_ves_e_Marca_Morte` na Marca da Morte (Vesper);
- `FB_VFX_Blink_Vortice` no Blink, no Passo Sombrio da Vesper e no do Nyxar;
- `T_VFX_Linhas_Velocidade` nos 6 dashes; `T_VFX_Lasca_Rocha` (partículas, 4 variações) nos golpes de terra;
- `T_VFX_Mascara_Brilho_Radial` no núcleo dos tiros e da explosão; Perlin também na fumaça da explosão;
- os 5 gradientes como rampa de cor das partículas de cada herói: Fogo (Valeron, Brom), Gelo
  (Thalion), Sombra (Nyxar), Natureza (Lyra), Ciano (Vesper).

Teste: `ferramentas/testes/teste_ue_fonte.gd` dispara as 30 skills e falha se alguma das 28 ficar
sem efeito. Prova visual: `ferramentas/print_ue_fonte.gd`.

Para desligar a camada extra, troca `UE_FONTE_LIGADO` para false.
