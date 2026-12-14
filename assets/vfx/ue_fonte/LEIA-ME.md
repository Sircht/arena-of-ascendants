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

O atlas Codex das 30 skills (`assets/vfx/atlas_codex/`, build-60) continua a ser a arte de cada
skill. As 11 específicas (buraco negro, escudo rúnico, lança de gelo e outras) ficam aqui como
fonte do Unreal/Niagara.

Para desligar a camada extra, troca `UE_FONTE_LIGADO` para false.
