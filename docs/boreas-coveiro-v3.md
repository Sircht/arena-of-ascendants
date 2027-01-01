# Coveiro Espectral V3
Estudo aprovado pelo Christopher: B/Q/E híbridos da V2, capa com dissipação ampliada, rastro curto e anéis trocados por filamentos da V3. Mudança exclusivamente visual, sem alteração no GLB, animações, mecânica, balanceamento, rede, hitbox, duração de conjuração ou sons.

- **Corpo:** `arena3d/boreas_coveiro_visual.gd` só é criado para `mag/espectral`. Máscara de UV para a barra traseira da capa (coordenadas de repouso: `clamp((.75-y)/.47,0,1)`, peso dos ossos de capa e casaco posteriores, laterais só na parte traseira). A ilha dos dois anéis em Boreas_cajado/Boreas_gelo está isolada: x .7283–.8426, y .9563–.9666. Pintura, miolo cristalino e ponta do cajado preservados. Contorno e sinais de status respeitam o mesmo recorte. Filamentos em um quad procedural preso ao osso staff, no ponto de repouso [0.578, 0.873, 1.02].
- **Rastro:** fita de 0,19 s, sem colisão e sem partículas persistentes, amostrada após atualizar a pose; limpa quando o herói é ocultado, morre ou teleporta.
- **B (AA final):** a variante espectral usa `boreas_aa_queda.tscn` e `boreas_aa_impacto.tscn`. A queda reaproveita a malha procedural da alma, com erosão por ruído e rastro de filamentos; no impacto, o shader de chão reúne clarão, onda e respingos ectoplasmáticos, mais partículas em MultiMesh. O raio vem da área real e a fase de queda termina no impacto, inclusive com Ritmo Glacial. A receita normal, sons, dano e hitbox permanecem intactos.
- **Q:** usa os dois atlas existentes (1536×72, oito células de 192×72 e pivô .72), agora pré-renderizados com a fórmula em `ferramentas/vfx_skills/boreas_lanca_hibrida.glsl.txt`. Fonte original no commit ed19a81, quatro quadros de voo e quatro de erosão. Contorno vermelho inimigo preservado. Não cria outro projétil nem muda o renderizador geral.
- **E:** material híbrido exclusivo de `muralha_lapides.gd` preserva dados por instância de dano/clarão, mesma malha e sincronização. O contorno opaco é retirado só do E; o R mantém o material original. Shift e R mantêm suas respectivas receitas/cenas.

## Validação
GLB real de hash Git `178393796aec48ac46324df901b01e8fa06f95a7`, conferido na main ed19a81 e novamente na base b90042c (mesmos blobs de todos os arquivos alterados). Teste isolado Godot 4.8 headless: recursos e sintaxe dos shaders, fechamento do recorte por superfície, rastro/expiração/teleporte/neblina, cenas do B, isolamento da receita normal, muralha/clarão, atlas por equipe. A suíte de regressão existente `ferramentas/testes/teste_boreas_espectral.gd` recebe verificações adicionais.

Antes de promover: executar suíte completa e Release Windows com Godot 4.7; validar visual em partida/Dojo, aliado e inimigo. A prévia anterior não era captura do jogo. Renderização de GPU no Godot não foi validada no ambiente headless local.

## Regressão do AA final
`ferramentas/testes/teste_boreas_aa_vfx.gd` é chamado pelo teste existente da skin. Confere preparação/impacto, cores de equipe, fim da queda no tempo de cast normal e acelerado, limites e limpeza das partículas; o gate de PR roda a suíte no Godot 4.7. A verificação gráfica em partida/Dojo ainda é necessária.
