# Piloto VFX Unreal licenciado

Data: 13/12/2026. Branch local `bapbap-loop-local`, sem push.
Licença: Christopher confirmou em 13/12/2026 que os três pacotes Unreal
estão liberados para uso legal. Só assets convertidos e incorporados
entram no jogo. Pacote bruto, `.uasset`, Niagara e Blueprint ficam fora.

## O que entrou

- Valeron: slash e trilha no ataque básico, maior no terceiro golpe,
  máscaras `T_slash_03` e `T_trail_magic_01` recoloridas em laranja,
  quad com shader de idade e varredura, partículas GPUParticles3D.
- Brom: shockwave e rachadura acesa no Q Terremoto, máscaras
  `T_shockwave_soft` e `T_decal_ground_Cracks_fire_thick`, quad no chão
  expandindo, rachadura por 1,15 s, partículas.
- Explosão: flipbook 4x4 de 1024 a partir de `T_UHD_Explosion_1`,
  16 quadros, vida 0,62 s, recolorida por cor. Ligada na ult do
  Valeron (laranja) e na explosão final do Eclipse do Nyxar (roxo).
- Fila `fx.vfx3d` gravada para rede, cena 3D drena e converte posição.
- Shader `shaders/vfx_mascara_idade.gdshader`: idade 0 a 1 controla
  revelação, erosão e dissipação, núcleo quase branco, cor saturada.
- Teste `ferramentas/testes/teste_vfx_piloto.gd` na suíte.

## Evidência

- Prints 1280x720: `valeron_slash.png`,
  `brom_shockwave_rachadura.png`, `explosao_ult.png`,
  `explosao_eclipse.png`.
- Vídeo `vfx-piloto.mp4`, 9,4 s, Movie Maker 960x600 a 30 FPS,
  render por software llvmpipe. Prova sequência, não FPS.
- Suíte completa Godot 4.7 headless: TUDO OK, exit 0.
- Auditoria PCK com `--export-pack "Windows Desktop"`: entram só os
  6 PNGs de `assets/vfx/unreal_licenciado/`, nenhum arquivo de
  `assets/vfx/terceiros/` e nenhum arquivo de `docs/qc-vfx-piloto/`
  (excluído no preset).

## Julgamento honesto

- Brom lê melhor: rachadura acesa e onda no chão comunicam o Q.
- Slash do Valeron lê, mas ainda pálido contra o mármore claro.
  Precisa cor mais saturada ou contorno no próximo passe.
- Explosão lê como chama grande, mas o quadro do flipbook tem dois
  lóbulos e o centro fica menos denso que o ideal BAPBAP.
- Limitação de origem: texturas vieram das miniaturas embutidas nos
  `.uasset`, ampliadas para 1024. Antes do lançamento, reexportar as
  mesmas texturas em resolução cheia pelo Unreal e substituir
  mantendo os nomes. Ver `assets/vfx/unreal_licenciado/LEIA-ME.md`.

## Próximos passos

1. QC do conselho com prints e vídeo e referências BAPBAP anexadas.
2. Reexportar texturas em resolução cheia.
3. Expandir para os 6 heróis: básico, Q, E, ult, dash, impactos.
