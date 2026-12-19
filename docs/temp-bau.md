# temp bau
## arquivos bau/selo
./arena3d/COMO-TROCAR-BAU.md
./arena3d/bau_3d.gd
./arena3d/selo_arcano.gd
./assets/arena3d/kit/altar_selo.glb
./assets/arena3d/kit/altar_selo.glb.import
./assets/arena3d/piso_selo.png
./assets/interface/fim_partida/selo-mvp.png
./assets/interface/fim_partida/selo-mvp.png.import
./assets/interface/selecao/selo-bot.png
./assets/interface/selecao/selo-bot.png.import
./assets/interface/selecao/selo-confirmado.png
./assets/interface/selecao/selo-confirmado.png.import
./assets/interface/selecao/selo-escolhendo.png
./assets/interface/selecao/selo-escolhendo.png.import
./assets/props/selo_dourado.png
./assets/props/selo_dourado.png.import
./assets/sfx/bau_abre.ogg
./assets/sfx/bau_abre.ogg.import
./assets/sfx/bau_cai.ogg
./assets/sfx/bau_cai.ogg.import
./assets/sfx/bau_loop.ogg
./assets/sfx/bau_loop.ogg.import
./assets/sfx/voz_helmy_bau_1.mp3
./assets/sfx/voz_helmy_bau_2.mp3
./assets/sfx/voz_helmy_bau_3.mp3
./assets/ui/hud/selo_1.png
./assets/ui/hud/selo_1.png.import
./assets/ui/hud/selo_2.png
./assets/ui/hud/selo_2.png.import
./assets/ui/hud/selo_3.png
./assets/ui/hud/selo_3.png.import
./data/bau_3d.json
./data/selo_arcano.json
./docs/arte-biomas/acabamento/selo-antes.jpg
./docs/arte-biomas/acabamento/selo-depois.jpg
./docs/arte-biomas/antes-selo.jpg
./docs/arte-biomas/revisao/selo.jpg
./docs/arte-biomas/selo.jpg
./docs/temp-bau.md
./ferramentas/print_bau_3d.gd
./ferramentas/print_selo_arcano.gd
./ferramentas/testes/teste_bau_3d.gd
./ferramentas/testes/teste_selo_arcano.gd
./shaders/selo_arcano.gdshader
./shaders/selo_pintado.gdshader
## grep bau selo
./interface/ui_lan.gd:485:	var rotulos := [["meteoro", "METEOROS"], ["bau", "BAÚ DE CARTAS"], ["buffs", "BUFFS DO MAPA"]]
./interface/ui_lan.gd:690:	# selo líder ou pronto sobre a arte
./interface/ui_lan.gd:691:	var selo := "LÍDER" if peer == 1 else ("PRONTO" if bool(jog.get("pronto", false)) else "")
./interface/ui_lan.gd:692:	if selo != "":
./interface/ui_lan.gd:695:		UI.text(g, selo, Vector2(sr2.position.x, sr2.position.y + 14), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sr2.size.x, true)
./interface/ui_lan.gd:790:				var chave: String = ["meteoro", "bau", "buffs"][i]
./interface/ui_board.gd:151:		# último golpe do round: linha dourada e selo "ÚLTIMO GOLPE" do lado de fora
./interface/ui_pos_partida.gd:320:	var campos := [["Recebido",r.recebido],["Cura",r.cura],["Escudo",r.oferta],["Absorvido",r.abs],["Controle",r.cc],["Baús",r.baus] if fim.caos else ["Sequência",r.recorde],["Tempo morto","%.1fs" % r.morto if r.morto < 60 else relogio(r.morto)],["Sequência",r.recorde] if fim.caos else ["Ouro",valor(r.ouro)]]
./interface/tela_selecao.gd:53:	# o meu herói confirmado não é "bloqueado" para mim, é o meu selo
./interface/tela_selecao.gd:324:		# selo: ESCOLHENDO (dourado), CONFIRMADO (verde) ou BOT
./interface/tela_selecao.gd:325:		var sd := peca("selo_aliado")
./interface/tela_selecao.gd:332:		texto(rot, rs.get_center(), float(sd.get("tamanho_texto", 17)), cor("texto_selo_confirmado") if conf else cor("texto_selo"), "negrito", "centro", false)
./interface/status_personagem.gd:120:# fundo, sem borda, sem faixa e sem selo circular: so icone, palavra e
./interface/ui_cards.gd:363:# Regra em nucleo/cartas.gd (bau_passo). Cai do céu, brilha, e o anel enche enquanto alguém abre.
./interface/ui_cards.gd:364:static func draw_bau(g) -> void:
./interface/ui_cards.gd:365:	if g.bau.is_empty():
./interface/ui_cards.gd:367:	var b: Dictionary = g.bau
./interface/ui_cards.gd:377:	var raio: float = g.ccfg("bau_raio", 34.0)
./interface/ui_cards.gd:381:	var abre: float = clampf(float(b["abre"]) / g.ccfg("bau_segundos_para_abrir", 2.5), 0.0, 1.0)
./interface/ui_cards.gd:394:	_bau_icone(g, p, 1.6, abre)
./interface/ui_cards.gd:409:		_bau_icone(g, at - Vector2(16, 0).rotated(ang) + Vector2(0, 6), 0.7, 0.0)
./interface/ui_cards.gd:447:static func _bau_icone(g, p: Vector2, s: float, abre: float) -> void:
./interface/ui_hub_adm.gd:2:# Painel de ADM do lobby (F1 no hub ou clique no selo ADM). Só para contas de data/adm.json.
./interface/ui.gd:478:## selo BETA na direita. O nome vai desenhado depois, centralizado no miolo vazio da placa.
./interface/tela_fim_partida.gd:6:# MVP com selo: "MVP" se o melhor da partida é da sua equipe; senão o melhor da sua equipe ganha
./interface/tela_fim_partida.gd:78:## id da linha com selo e qual selo ("mvp" ou "mvp_equipe")
./interface/tela_fim_partida.gd:79:func selo() -> Array:
./interface/tela_fim_partida.gd:161:	var sl := selo()
./interface/tela_fim_partida.gd:199:	var tem_selo := int(r.get("id", -2)) == int(sl[0])
./interface/tela_fim_partida.gd:200:	var arq := "arquivo_mvp" if tem_selo else ("arquivo_derrota" if res == "derrota" else "arquivo")
./interface/tela_fim_partida.gd:222:	var c_nome := cor("ouro") if tem_selo else cor("texto_claro")
./interface/tela_fim_partida.gd:234:	texto(tx("pontuacao") % pontuacao(r), at.call("pontos_cartao"), float(peca("pontos_cartao").get("tamanho", 28)), Color(cor("ouro") if tem_selo else cor("texto_claro"), a), "negrito", "centro")
./interface/tela_fim_partida.gd:237:	# selo MVP em cima do cartão
./interface/tela_fim_partida.gd:238:	if tem_selo:
./interface/tela_fim_partida.gd:239:		var sd := peca("selo_mvp")
./interface/tela_fim_partida.gd:248:			texto(tx(str(sl[1])), rs.get_center(), float(sd.get("tamanho_texto", 34)), Color(cor("texto_selo"), a), "titulo", "centro", false)
./interface/ui_hub.gd:545:		# selo: gema acesa quando completa
./CHANGELOG.md:314:  equipe com pontuação e K/D/A do boletim e selo MVP (ou MVP DA EQUIPE). CONTINUAR abre as estatísticas.
./addons/godot_mcp_toolkit/plugin.gd:3:## EditorPlugin entry point — thin orchestrator that delegates to PluginComposer.
./addons/godot_mcp_toolkit/plugin.gd:20:# PluginComposer.compose() builds it; the orchestrator drives it and calls
./addons/godot_mcp_toolkit/paths/lsp_publisher.gd:25:## only mcp_server.gd (the editor server) preloads it. The orchestrator owns the
./addons/godot_mcp_toolkit/paths/lsp_publisher.gd:29:## on the orchestrator (the dock binds it there) — this child reports a change via the
./addons/godot_mcp_toolkit/paths/lsp_publisher.gd:30:## injected status-changed handler so the orchestrator re-emits.
./addons/godot_mcp_toolkit/paths/lsp_publisher.gd:57:# lsp_status_changed signal + the transport on the orchestrator — this child does not
./addons/godot_mcp_toolkit/paths/lsp_publisher.gd:59:# _on_status_changed: func() -> void — the orchestrator re-emits lsp_status_changed
./addons/godot_mcp_toolkit/paths/lsp_publisher.gd:91:## Wire the orchestrator's lsp_status_changed re-emit. Call once at construction,
./addons/godot_mcp_toolkit/paths/lsp_publisher.gd:113:## port, detail. Empty until an MCP server connects. Notifies the orchestrator so it
./addons/godot_mcp_toolkit/transport/mcp_server.gd:3:## The editor-side MCP server — the transport orchestration facade.
./addons/godot_mcp_toolkit/transport/mcp_server.gd:529:# root-resolver). The orchestrator keeps the trigger points (boost on first authed,
./addons/godot_mcp_toolkit/transport/mcp_server.gd:584:# Build the LSP publisher and inject the two seams it needs from this orchestrator: the
./addons/godot_mcp_toolkit/transport/mcp_server.gd:775:# frame to _router.route_request. The framing helper below stays — the orchestrator
./addons/godot_mcp_toolkit/transport/ws_transport.gd:40:#   The server's orchestrator: parses the frame and routes auth-vs-dispatch
./addons/godot_mcp_toolkit/ui/dock/status/dock_status_panel.gd:14:## The DOCK keeps the orchestration: it routes server signals here for the label
./addons/godot_mcp_toolkit/ui/dock/dock.gd:133:	# the footer (placement = orchestrator) but is driven by this panel (meaning).
./addons/godot_mcp_toolkit/ui/dock/dock.gd:319:# Status refresh — thin fan-out (the orchestrator decides what refreshes when)
./addons/godot_mcp_toolkit/commands/node_commands.gd:216:## reads as a top-down orchestrator.
./addons/godot_mcp_toolkit/commands/playtest/playtest_commands.gd:3:## game.* / debugger.get_log command registration orchestrator — wires the play
./addons/godot_mcp_toolkit/commands/editor/editor_commands.gd:3:## editor.* / execute.* command registration orchestrator — wires every editor.*
./addons/godot_mcp_toolkit/commands/tileset/tileset_commands.gd:3:## tileset.* command registration orchestrator — wires every tileset.* tool onto
./addons/godot_mcp_toolkit/core/plugin_composer.gd:10:## The orchestrator (plugin.gd) calls compose() once from _enter_tree, holds the
./addons/godot_mcp_toolkit/core/plugin_composer.gd:13:## ordering, version-warn, and onboarding stay in the orchestrator. The
./addons/godot_mcp_toolkit/core/plugin_composer.gd:44:## register with. [param on_user_path_changed] is the orchestrator's own handler for
./addons/godot_mcp_toolkit/core/plugin_composer.gd:45:## the user-path monitor's signal, injected so the handler stays on the orchestrator
./addons/godot_mcp_toolkit/core/plugin_composer.gd:47:## the orchestrator's handler for the dock footer's Setup Wizard button, handed to the
./addons/godot_mcp_toolkit/core/plugin_composer.gd:48:## dock because the orchestrator owns the wizard. Returns the Handle that owns the
./addons/godot_mcp_toolkit/core/plugin_composer.gd:199:## The orchestrator reaches the collaborators it still needs post-compose via
./addons/godot_mcp_toolkit/core/plugin_composer.gd:234:	## The MCP server node (orchestrator passes it to the tool menu).
./addons/godot_mcp_toolkit/core/plugin_composer.gd:238:	## The toolkit dock control (orchestrator passes it to the tool menu, whose
./addons/godot_mcp_toolkit/core/plugin_composer.gd:243:	## The shared .mcp.json confirm-then-write flow (orchestrator passes it to the
./addons/godot_mcp_toolkit/core/plugin_composer.gd:248:	## The editor-global dialog presenter (orchestrator passes it to the tool menu
./addons/godot_mcp_toolkit/core/plugin_composer.gd:258:	## Edge-detect the playtest end. Called by the orchestrator's _process.
./addons/godot_mcp_toolkit/core/plugin_composer.gd:264:	## the orchestrator's _build, which the editor runs before a playtest or a one-click
./addons/godot_mcp_toolkit/core/unfocused_sleep_controller.gd:28:## preloads it. The orchestrator owns the cross-subsystem TRIGGER points (first
./addons/godot_mcp_toolkit/core/unfocused_sleep_controller.gd:32:## Seam the orchestrator injects (so this child is testable and the EditorInterface
./addons/godot_mcp_toolkit/core/unfocused_sleep_controller.gd:53:# so the EditorInterface reach lives in the editor orchestrator (mirrors scene_lease).
./addons/godot_mcp_toolkit/core/unfocused_sleep_controller.gd:96:## orchestrator pass the live count (this child does not own the transport).
./addons/godot_mcp_toolkit/core/unfocused_sleep_controller.gd:231:# unwired). Keeps the EditorInterface reach in the editor orchestrator.
./addons/godot_mcp_toolkit/core/tool_menu.gd:10:## settings (open Project Settings). Constructed by the orchestrator (plugin.gd)
./addons/godot_mcp_toolkit/registry/registry_client.gd:3:## Thin lifecycle orchestrator + stable façade for the multi-instance registry.
./COMO_MODIFICAR.md:50:- **Baú de cartas** (`config`: `chance_bau`, `bau_aparece_em`, `bau_segundos_para_abrir`, `bau_raio`, `bots_buscam_bau`): cai no meio do round; quem fica sozinho no anel ganha 1 carta surpresa.
./COMO_MODIFICAR.md:51:- **Eventos especiais**: `"bau": true` (Febre do Ouro: baú garantido e mais cedo) e `"meteoros": true` (Chuva de Meteoros, números `meteoro_*` no `config`).
./assets/interface/selecao/COMO-TROCAR.md:5:habilidades, inimigos na ponta direita (só nome e selo, o herói deles nunca aparece) e CONFIRMAR
./assets/interface/selecao/COMO-TROCAR.md:32:| `selo-escolhendo.png` / `selo-confirmado.png` / `selo-bot.png` | selinhos ESCOLHENDO, CONFIRMADO e BOT | `selo_aliado` |
./assets/interface/fim_partida/COMO-TROCAR.md:19:| `cartao-jogador-mvp.png` | cartão com borda dourada forte de quem tem o selo | `cartao` -> `arquivo_mvp` |
./assets/interface/fim_partida/COMO-TROCAR.md:20:| `selo-mvp.png` | fita dourada do selo (o jogo escreve MVP ou MVP DA EQUIPE) | `selo_mvp` |
./assets/interface/fim_partida/COMO-TROCAR.md:36:- selo: **MVP** se o melhor da partida é da sua equipe; senão o melhor da sua equipe ganha **MVP DA EQUIPE**
./assets/arena3d/kit/relatorio_kit.json:27: "altar_selo": {
./assets/colecao/beta/COMO-TROCAR.md:29:  gema ciano pequena na ponta esquerda e selo BETA legível na ponta
./arena3d/heroi_visual_3d.gd:331:	for item in [["head", 0.45], ["chest", 0.35], ["hips", 0.20]]:
./arena3d/kaykit_retarget.gd:4:# esqueleto dos heróis (hips/spine/chest/head/upper_arm/forearm/hand/thigh/shin/foot).
./arena3d/kaykit_retarget.gd:20:	"hips": "hips", "spine": "spine", "chest": "chest", "head": "head",
./arena3d/TEXTURAS.md:23:| 1 | `assets/arena3d/pedra_mural.png` | já existe no main; gerar só para substituir | `pedra_mural`, `pedra_mural_escura`, `arenito`, `basalto` → alavanca, altar_selo, arco_portao, casa_grande, casa_pequena, comporta, lanterna, muro_alto_2, muro_alto_2_b, muro_alto_4, muro_alto_4_b, muro_baixo_2, muro_baixo_2_b, muro_baixo_4, muro_baixo_4_b, pedestal, pilar, torre_mirante (18 peças) | 512 × 512 | sim, X e Y | albedo | PNG RGB(A opaco), sRGB |
./arena3d/TEXTURAS.md:24:| 2 | `assets/arena3d/marmore_chao.png` | já existe no main; gerar só para substituir | `marmore_ilha`, `arenito_topo` → altar_selo, arco_portao, casa_grande, casa_pequena, comporta, degraus, muro_alto_2, muro_alto_2_b, muro_alto_4, muro_alto_4_b, pedestal, pilar, placa_mirante, torre_mirante (14 peças) e o piso | 512 × 512 | sim, X e Y | albedo | PNG RGB(A opaco), sRGB |
./arena3d/TEXTURAS.md:33:`barril` (pontas vermelhas da alavanca e faixas dos barris, áreas pequenas), `runa` (emissivo do altar_selo),
./arena3d/TEXTURAS.md:123:| `piso_selo.png` (1024 × 1024, não tileável) | praça do Selo Solar | `TEX_SELO`; sem o arquivo, o selo procedural |
./arena3d/bau_3d.gd:3:# Só desenho: lê sim.bau (x, y, cai, abre, quem). A regra de cair, disputar e
./arena3d/bau_3d.gd:5:# Aparência (cores, tamanhos, ângulo da tampa, brilho) em data/bau_3d.json.
./arena3d/bau_3d.gd:19:const DADOS := "res://data/bau_3d.json"
./arena3d/bau_3d.gd:272:	var b: Dictionary = sim.bau if sim != null else {}
./arena3d/aura_corpo_ult.gd:309:			if nome.contains("shoulder") or nome.contains("hand") or nome.contains("chest") or nome.contains("spine"):
./arena3d/mapa_modular.gd:46:	"altar_selo": ["cristal", 0.6, Color(1, 1, 1), 0.0, 0.25],     # cristal do Selo Solar
./arena3d/mapa_modular.gd:380:	_selo_solar()
./arena3d/mapa_modular.gd:498:func _selo_solar() -> void:
./arena3d/mapa_modular.gd:510:	var selo := MeshInstance3D.new()
./arena3d/mapa_modular.gd:511:	selo.mesh = malha.commit()
./arena3d/mapa_modular.gd:513:	material.shader = load("res://shaders/selo_pintado.gdshader")
./arena3d/mapa_modular.gd:517:	selo.material_override = material
./arena3d/mapa_modular.gd:518:	selo.position = Vector3(zona_centro_m.x, 0, zona_centro_m.y)
./arena3d/mapa_modular.gd:519:	add_child(selo)
./arena3d/mapa_modular.gd:627:	if inst["id"] == "altar_selo":
./arena3d/selo_arcano.gd:3:# procedural em shaders/selo_arcano.gdshader, números em data/selo_arcano.json.
./arena3d/selo_arcano.gd:10:const SHADER := preload("res://shaders/selo_arcano.gdshader")
./arena3d/selo_arcano.gd:19:	var f := FileAccess.open("res://data/selo_arcano.json", FileAccess.READ)
./arena3d/selo_arcano.gd:42:		if not a.has("_selo_id"):
./arena3d/selo_arcano.gd:43:			a["_selo_id"] = _proximo_id
./arena3d/selo_arcano.gd:45:		var id: int = a["_selo_id"]
./arena3d/selo_arcano.gd:47:			continue   # selo inimigo fora da fog do espectado não vaza
./arena3d/selo_arcano.gd:109:		# canalização do Fim das Eras: o selo se desenha varrendo o círculo
./arena3d/MAPA_DEFINITIVO.md:94:| `altar_selo` | objetivo | 2.0×1.0×2.0 | 1 ret. | 1.0 | não | 432 | Altar do Selo Solar no centro: quebra as linhas retas que cruzam o mapa pelo meio. |
./arena3d/MAPA_DEFINITIVO.md:110:| Zona | `muro_alto_2` | `muro_alto_4` | `muro_baixo_2` | `muro_baixo_4` | `pilar` | `arco_portao` | `pedestal` | `altar_selo` | `caixote` | `barris` | `casa_pequena` | `torre_mirante` | `comporta` | `alavanca` | `arvore` | `moita` | `lanterna` | `placa_mirante` | `degraus` | Total |
./arena3d/LEIA-ME.md:131:  dá para filtrar em `draw_buffs`/`draw_bau` usando o mesmo gancho de visão.
./arena3d/COMO-TROCAR-BAU.md:3:O baú da partida 3D é modelado peça por peça em `arena3d/bau_3d.gd`
./arena3d/COMO-TROCAR-BAU.md:12:Edite `data/bau_3d.json`:
./arena3d/COMO-TROCAR-BAU.md:29:As peças são caixas montadas em `_montar()` de `arena3d/bau_3d.gd`, cada uma
./arena3d/COMO-TROCAR-BAU.md:33:`atualizar()`, lendo `sim.bau` sem tocar na regra.
./data/cartas.json:2:  "_LEIA": "Cartas do modo TODOS CONTRA TODOS. No começo de cada rodada todo mundo escolhe 1 de 3 cartas (o último colocado vê 4); elas se somam e viram a build da partida. CARTA: id, nome, raridade (comum, rara, lendaria ou maldita = muito forte com um preço), icone (veja icones em interface/ui_cards.gd), familia (chave de 'familias'), efeitos, lore (frase curta de sabor) e herois (opcional: lista de heróis que podem receber a carta). O texto da carta é montado sozinho a partir dos efeitos usando 'efeitos_info' (rótulo, tipo: % = porcentagem, n = número, s = segundos, x = sem número; ruim: true = é um preço, aparece em vermelho). Cartas de especialista usam trava_q / trava_e (a skill para de sair) com recarga_b/q/e e dano_b/q/e/r. Coringa puxa N cartas surpresa da pilha. FAMÍLIAS: juntar cartas da mesma família ativa bônus de conjunto (chave = quantas cartas precisa). COMBOS SECRETOS: as 'cartas' de um combo juntas na build ligam os 'efeitos' dele (a tela só avisa que a carta completa um combo; o nome aparece quando liga). EVENTOS: a partir de 'evento_a_partir_da_rodada', cada rodada tem 'chance_evento' de vir com um evento que dá os efeitos dele a TODOS (não use 'vida' em evento; 'bau': true = o baú de cartas cai com certeza e mais cedo; 'meteoros': true = cai um meteoro a cada meteoro_intervalo segundos perto de alguém, com aviso de meteoro_aviso segundos, raio meteoro_raio e dano meteoro_dano da vida máxima). COROA: quem lidera no começo da rodada usa a coroa; derrubar quem usa dá 'pontos_por_derrubar_coroa'. config: rodadas, segundos_por_rodada, zona_comeca_em, zona_final, zona_dano_por_segundo, zona_dano_aumento_por_minuto (quanto o dano da zona cresce a cada minuto de partida: 0.4 = +40% por minuto), segundos_entre_rounds, pontos_por_abate, pontos_por_vencer_round, tempo_renascer, segundos_para_escolher, rerolls_por_round (quantas vezes cada jogador pode sortear as cartas de novo em cada rodada; renova toda rodada), peso_raridade, maldita_a_partir_da_rodada, cartas_para_o_ultimo, bots_cacam_coroa (bots preferem atacar quem usa a coroa: menor = mais), bots_cacam_rancor (bot com a carta Rancor prefere quem o derrubou: menor = mais), chance_bau (chance de cair um BAÚ DE CARTAS na rodada), bau_aparece_em (segundos da rodada até o baú cair), bau_segundos_para_abrir (tempo em cima dele, dentro de bau_raio e sozinho, para abrir e ganhar 1 carta surpresa; dá para se mexer e desviar sem sair do anel), bau_raio, bots_buscam_bau (distância em que os bots largam a briga e correm para o baú), max_nivel_carta (comuns e raras podem voltar e subir de nível até aqui), peso_carta_repetida (chance de uma carta que você já tem voltar), segunda_chance_vida (vida ao voltar), segunda_chance_invulneravel (segundos invulnerável ao voltar), atordoar_duracao, queimar_duracao, explosao_raio, furia_abaixo_de, escudo_duracao, segundos_no_podio (tela de fim de partida). Salve e aperte F5 para recarregar.",
./data/cartas.json:32:      "chance_bau": 0.6,
./data/cartas.json:33:      "bau_aparece_em": 22,
./data/cartas.json:34:      "bau_segundos_para_abrir": 2.5,
./data/cartas.json:35:      "bau_raio": 34,
./data/cartas.json:36:      "bots_buscam_bau": 420,
./data/cartas.json:94:    "bau_rapido": {"rotulo": "Abre o baú mais rápido", "tipo": "%"},
./data/cartas.json:142:    {"id": "febre_do_ouro", "nome": "Febre do Ouro", "icone": "trevo", "cor": [1.0, 0.78, 0.3], "desc": "O baú de cartas cai com certeza e mais cedo. +10% de velocidade para correr até ele.", "efeitos": {"velocidade": 0.1}, "bau": true},
./data/cartas.json:214:    {"id": "ima_de_ouro", "nome": "Ímã de Ouro", "raridade": "rara", "icone": "trevo", "familia": "vento", "efeitos": {"bau_rapido": 1.0, "velocidade": 0.06}, "lore": "Todo baú tem um dono. É você."},
./data/conquistas.json:3:  "_stats": "partidas, vitorias, abates, assistencias, parries, esquivas, por_um_fio (vencer a partida com menos de 15% de vida), impecavel (vencer uma rodada sem tomar dano), viradas (vencer melhor de 3 depois de perder o 1ª rodada), abates_ult, abates_triplos, maior_combo, melhor_sequencia, dano_total, primeiro_sangue, vingancas (abater quem te derrubou), abates_sangue_frio (abater com menos de 10% de vida), contra_ataques (abate até 2,5s depois de um parry), abates_ricochete, abates_espinhos, abates_zona, mortes_zona, ult_multipla, abates_duplos, massacres (4 seguidos), ffa_vitorias, ffa_top3, ffa_rounds (rodadas em que você foi o último de pé), ffa_imortal, ffa_fenix (vencer depois de estar em último), ffa_20_abates, cartas, cartas_lendarias, build_divina, combos (combos secretos de cartas ligados), baus (baús de cartas abertos), 3x3_sem_morrer, ascensao_partidas e ascensao_vitorias (modo Ascensão 3D), missoes (missões do dia completas), e heroi:<herói>:<g|w|k|a|mxp> (por herói: war, arc, mag, dk, brom, ves)",
./data/conquistas.json:433:      "id": "baus_10",
./data/conquistas.json:436:      "stat": "baus",
./data/selo_arcano.json:2: "_nota": "Selo arcano procedural no chão do Aion, estilo Arena of Ascendants: estandarte azul royal, dourado pintado em blocos com chanfro escuro, gema ciano em losango, agulha espada ponteiro e véu azul violeta. Quad do tamanho exato do raio da skill, desenho por shader em UV polar, sem textura. Ult Fim das Eras rica (anéis duplos grossos, 12 marcas em lâmina com gema, arcos internos contra rotação, medalhão central, revelação e colapso) e Bolha de Duração simples (1 anel grosso, 8 gemas). Inimigo lê vinho e carmesim com marcas para dentro. Shader: shaders/selo_arcano.gdshader. Montagem: arena3d/selo_arcano.gd. Trocar número aqui muda o visual sem código.",
./data/atlas_peito.json:1:{"barra_espessura":0.032,"barra_x_direita":0.385,"barra_x_esquerda":-0.3,"barra_y":0.31,"broche_altura":0.16,"broche_centro_x":-0.19,"broche_centro_y":0.63,"broche_largura":0.19,"cor_barra":[176,184,192],"cor_bronze_sombra":[116,66,16],"cor_ciano":[64,224,255],"cor_ciano_nucleo":[225,255,255],"cor_disco":[36,52,68],"cor_ouro":[214,154,38],"cor_ouro_luz":[255,216,104],"cor_sulco":[52,44,40],"descricao":"Peito do Atlas da arte padronizada que Christopher aprovou em 16/12/2026: selo dourado concentrico extrudado, estrela ciano no centro, barra horizontal atravessando o selo e broche dourado com gema ciano prendendo a toga no ombro. Ajuste os numeros e rode ferramentas/aplicar_peito_atlas.py sobre o pacote pintado para regenerar geometria, pintura, glow, mapa metalico e GLB. Ilhas UV proprias e nomeadas: selo do peito, barra do selo e broche da toga, pintaveis por cima em assets/atlas/3d/pintura_atlas.png.","estrela_altura":0.164,"estrela_largura":0.124,"intensidade_glow_estrela":1.0,"selo_centro_x":0.09,"selo_centro_y":0.31,"selo_raio":0.218,"selo_relevo_z":0.4}
./data/sala_personalizada.json:2:    "_LEIA": "Sala personalizada (interface/ui_lan.gd e rede/sala_personalizada.gd). Formato livre por cor: cada vaga tem uma cor de cores_equipe, mesma cor e mesma equipe, qualquer combinacao vale (3x3, 2x2x2, 3x3x3, 2x1x3, cada um com cor unica e o todos contra todos). capacidade e o total de vagas da sala, de capacidade_minima a capacidade_maxima. Placar, meta de pontos, spawn e vitoria sao por cor. meta_pontos ajustavel com slider na sala, limites em data/pontos_partida.json; sem override, o padrao tambem vem de data/pontos_partida.json. Eventos ligaveis (meteoro, bau, buffs) nos presets e no padrao. Setinhas nas pontas do cabecalho do cartao giram a cor da vaga e o nome escrito no meio, de nomes_cores, diz o time, sem bolinhas de cor. Nas configuracoes, setinhas giram a cor de cada equipe com nome escrito do time. Tamanho da setinha em seta_cor.",
./data/sala_personalizada.json:32:            "bau": true,
./data/sala_personalizada.json:54:                "bau": true,
./data/sala_personalizada.json:70:                "bau": false,
./data/sala_personalizada.json:86:                "bau": true,
./data/sala_personalizada.json:102:                "bau": false,
./data/sala_personalizada.json:222:        "bau",
./data/colecao.json:184:        "descricao": "Placa fina azul royal com gema ciano e selo BETA atrás do seu nome.",
./data/fim_partida_layout.json:18:    "texto_selo": "#3a2408",
./data/fim_partida_layout.json:39:  "selo_mvp": { "arquivo": "selo-mvp.png", "y": 636, "largura": 320, "tamanho_texto": 34 },
./data/idioma_en.json:175:    "Abra 10 baús de cartas": "Open 10 card chests",
./data/idioma_en.json:176:    "Abre o baú mais rápido": "Opens chests faster",
./data/idioma_en.json:1047:    "O baú de cartas cai com certeza e mais cedo. +10% de velocidade para correr até ele.": "The card chest always drops, and earlier. +10% speed to run to it.",
./data/idioma_en.json:1394:    "Todo baú tem um dono. É você.": "Every chest has an owner. It's you.",
./data/idioma_en.json:1707:    "Placa fina azul royal com gema ciano e selo BETA atrás do seu nome.": "Slim royal blue plate with a cyan gem and BETA seal behind your name.",
./data/idioma_en.json:1894:    "Abriu mais baús no Caos.": "Opened the most chests in Chaos.",
./data/idioma_en.json:2065:    "O baú caiu. Comecem a corrida.": "The chest dropped. Start the race.",
./data/idioma_en.json:2098:    "Quando a parede emerge, aliados perto do selo ganham escudo.": "When the wall rises, allies near the seal gain a shield.",
./data/idioma_en.json:2168:    "baús": "chests",
./data/personagens_lore.json:34:   "resumo": "Atlas carrega a esfera do céu nas costas desde que o firmamento rachou. O corpo dele é pedra cinza maciça em tons facetados, placa sobre placa, sem cor nenhuma: a única cor que ele carrega é o céu azul da esfera, os anéis e o selo dourados. Ele não persegue ninguém. Ele decide onde a luta acontece, puxa todo mundo para a órbita e, quando a esfera cai, o céu cai junto."
./data/bau_3d.json:1:{"_LEIA":"Visual 3D do baú de cartas (arena3d/bau_3d.gd). Só aparência: quando cai, tempo para abrir e carta surpresa continuam em data/cartas.json e nucleo/cartas.gd. Medidas em metros, ângulos em graus. Troque cor e tamanho aqui, sem mexer no código. Passo a passo em arena3d/COMO-TROCAR-BAU.md.","altura_corpo_m":0.72,"altura_tampa_m":0.42,"anel_forca":0.9,"coluna_luz_forca":0.16,"cor_azul_profundo":"#12266e","cor_azul_royal":"#1d3fae","cor_brilho_interior":"#ffe9a3","cor_dourado":"#e8a91c","cor_dourado_claro":"#ffd35c","cor_gema":"#22d3ee","cor_madeira":"#6b3a1e","cor_madeira_clara":"#8a5228","faiscas_quantidade":36,"largura_m":1.5,"luz_alcance_m":5.0,"luz_energia":2.2,"profundidade_m":1.0,"queda_altura_m":7.0,"rotulo":"BAÚ DE CARTAS","rotulo_abrindo":"ABRINDO...","tampa_abre_graus":58.0,"tampa_abre_total_graus":102.0}
## arena3d ls
arena3d:
COMO-TROCAR-BAU.md
COMO-TROCAR-BUFFS.md
COMO-TROCAR-METEORO.md
HEROIS_3D.md
LEIA-ME.md
MAPA_DEFINITIVO.md
TEXTURAS.md
ambiente_arena.gd
ambiente_arena.gd.uid
atlas_orbitais.gd
aura_corpo_ult.gd
bau_3d.gd
buffs_3d.gd
buffs_3d.gd.uid
cenario_vivo.gd
chao_rachado_atlas.gd
debug_alinhamento.gd
debug_alinhamento.gd.uid
efeitos_juice.gd
efeitos_juice.gd.uid
esqueleto_debug_3d.gd
esqueleto_debug_3d.gd.uid
heroi_visual_3d.gd
heroi_visual_3d.gd.uid
jogo_base.gd
jogo_base.gd.uid
jogo_base.tscn
kaykit_retarget.gd
kaykit_retarget.gd.uid
mapa_base.gd
mapa_base.gd.uid
mapa_dojo.gd
mapa_ilha.gd
mapa_ilha.gd.uid
mapa_kit.gd
mapa_kit.gd.uid
mapa_modular.gd
mapa_modular.gd.uid
meteoro_3d.gd
meteoro_3d.gd.uid
selo_arcano.gd
synty_fx.gd
synty_fx.gd.uid
vfx_piloto_3d.gd
vfx_piloto_3d.gd.uid
## meteoro padrao
./interface/ui_lan.gd:485:	var rotulos := [["meteoro", "METEOROS"], ["bau", "BAÚ DE CARTAS"], ["buffs", "BUFFS DO MAPA"]]
./interface/ui_lan.gd:790:				var chave: String = ["meteoro", "bau", "buffs"][i]
./interface/ui_board.gd:186:		elif src in ["espinhos", "queimar", "explosao", "meteoro"]:
./interface/ui_board.gd:187:			# abates das cartas: espinhos, queimadura, explosão ao cair e meteoro (evento)
./interface/ui_board.gd:188:			var ic: String = {"espinhos": "espinho", "queimar": "chama", "explosao": "bomba", "meteoro": "sol"}[src]
./interface/ui_board.gd:189:			var cc: Color = {"espinhos": Color(0.55, 0.95, 0.55), "queimar": Color(1.0, 0.6, 0.25), "explosao": Color(1.0, 0.75, 0.35), "meteoro": Color(1.0, 0.5, 0.2)}[src]
./interface/ui_board.gd:209:	if src == "meteoro":
./interface/ui_cards.gd:414:static func draw_meteoros(g, chao: bool) -> void:
./interface/ui_cards.gd:415:	var aviso: float = g.ccfg("meteoro_aviso", 1.3)
./interface/ui_cards.gd:416:	var raio: float = g.ccfg("meteoro_raio", 70.0)
./interface/ui_cards.gd:418:	for mt in g.meteoros:
./herois/skills_atlas.gd:184:# A marca firmamento desenha o meteoro de céu em arena3d/jogo_base.gd.
./arena3d/mapa_dojo.gd:7:# Sem parede de mapa de partida, sem pilar, baú, meteoro, zona, carta ou evento.
./arena3d/meteoro_3d.gd:3:# Só desenho: lê sim.meteoros ({x, y, t}) e os números de regra em data/cartas.json
./arena3d/meteoro_3d.gd:4:# (meteoro_aviso, meteoro_raio). Dano e tempo continuam em nucleo/cartas.gd.
./arena3d/meteoro_3d.gd:5:# Aparência em data/meteoro_3d.json. Passo a passo: arena3d/COMO-TROCAR-METEORO.md.
./arena3d/meteoro_3d.gd:7:# Peças de cada meteoro (nomes iguais aos nós):
./arena3d/meteoro_3d.gd:17:const DADOS := "res://data/meteoro_3d.json"
./arena3d/meteoro_3d.gd:389:# Chamado a cada frame pela partida 3D. Só lê sim.meteoros.
./arena3d/meteoro_3d.gd:392:	var aviso_t: float = sim.ccfg("meteoro_aviso", 1.3)
./arena3d/meteoro_3d.gd:393:	var raio_m: float = sim.ccfg("meteoro_raio", 70.0) / PPM
./arena3d/meteoro_3d.gd:395:	for mt in sim.meteoros:
./arena3d/jogo_base.gd:18:const Meteoro3DScript := preload("res://arena3d/meteoro_3d.gd")  # meteoro do evento Chuva de Meteoros em 3D (data/meteoro_3d.json)
./arena3d/jogo_base.gd:90:var firmamento_pool: Array = []   # meteoro de ceu da ult do Atlas (R)
./arena3d/jogo_base.gd:129:var meteoro3d  # arena3d/meteoro_3d.gd: rocha, aviso no chão, rastro e impacto do evento
./arena3d/jogo_base.gd:276:	meteoro3d = Meteoro3DScript.new()
./arena3d/jogo_base.gd:277:	meteoro3d.name = "Meteoro3D"
./arena3d/jogo_base.gd:278:	add_child(meteoro3d)
./arena3d/jogo_base.gd:279:	meteoro3d.preparar(Callable(self, "_mundo"))
./arena3d/jogo_base.gd:391:	if meteoro3d != null:
./arena3d/jogo_base.gd:392:		meteoro3d.visible = true
./arena3d/jogo_base.gd:393:		meteoro3d.atualizar(sim, 0.016)
./arena3d/jogo_base.gd:1251:		if meteoro3d != null:
./arena3d/jogo_base.gd:1252:			meteoro3d.visible = false
./arena3d/jogo_base.gd:1258:	if meteoro3d != null:
./arena3d/jogo_base.gd:1259:		meteoro3d.visible = true
./arena3d/jogo_base.gd:1260:		meteoro3d.atualizar(sim, dt)
./data/cartas.json:2:  "_LEIA": "Cartas do modo TODOS CONTRA TODOS. No começo de cada rodada todo mundo escolhe 1 de 3 cartas (o último colocado vê 4); elas se somam e viram a build da partida. CARTA: id, nome, raridade (comum, rara, lendaria ou maldita = muito forte com um preço), icone (veja icones em interface/ui_cards.gd), familia (chave de 'familias'), efeitos, lore (frase curta de sabor) e herois (opcional: lista de heróis que podem receber a carta). O texto da carta é montado sozinho a partir dos efeitos usando 'efeitos_info' (rótulo, tipo: % = porcentagem, n = número, s = segundos, x = sem número; ruim: true = é um preço, aparece em vermelho). Cartas de especialista usam trava_q / trava_e (a skill para de sair) com recarga_b/q/e e dano_b/q/e/r. Coringa puxa N cartas surpresa da pilha. FAMÍLIAS: juntar cartas da mesma família ativa bônus de conjunto (chave = quantas cartas precisa). COMBOS SECRETOS: as 'cartas' de um combo juntas na build ligam os 'efeitos' dele (a tela só avisa que a carta completa um combo; o nome aparece quando liga). EVENTOS: a partir de 'evento_a_partir_da_rodada', cada rodada tem 'chance_evento' de vir com um evento que dá os efeitos dele a TODOS (não use 'vida' em evento; 'bau': true = o baú de cartas cai com certeza e mais cedo; 'meteoros': true = cai um meteoro a cada meteoro_intervalo segundos perto de alguém, com aviso de meteoro_aviso segundos, raio meteoro_raio e dano meteoro_dano da vida máxima). COROA: quem lidera no começo da rodada usa a coroa; derrubar quem usa dá 'pontos_por_derrubar_coroa'. config: rodadas, segundos_por_rodada, zona_comeca_em, zona_final, zona_dano_por_segundo, zona_dano_aumento_por_minuto (quanto o dano da zona cresce a cada minuto de partida: 0.4 = +40% por minuto), segundos_entre_rounds, pontos_por_abate, pontos_por_vencer_round, tempo_renascer, segundos_para_escolher, rerolls_por_round (quantas vezes cada jogador pode sortear as cartas de novo em cada rodada; renova toda rodada), peso_raridade, maldita_a_partir_da_rodada, cartas_para_o_ultimo, bots_cacam_coroa (bots preferem atacar quem usa a coroa: menor = mais), bots_cacam_rancor (bot com a carta Rancor prefere quem o derrubou: menor = mais), chance_bau (chance de cair um BAÚ DE CARTAS na rodada), bau_aparece_em (segundos da rodada até o baú cair), bau_segundos_para_abrir (tempo em cima dele, dentro de bau_raio e sozinho, para abrir e ganhar 1 carta surpresa; dá para se mexer e desviar sem sair do anel), bau_raio, bots_buscam_bau (distância em que os bots largam a briga e correm para o baú), max_nivel_carta (comuns e raras podem voltar e subir de nível até aqui), peso_carta_repetida (chance de uma carta que você já tem voltar), segunda_chance_vida (vida ao voltar), segunda_chance_invulneravel (segundos invulnerável ao voltar), atordoar_duracao, queimar_duracao, explosao_raio, furia_abaixo_de, escudo_duracao, segundos_no_podio (tela de fim de partida). Salve e aperte F5 para recarregar.",
./data/cartas.json:37:      "meteoro_intervalo": 2.2,
./data/cartas.json:38:      "meteoro_aviso": 1.3,
./data/cartas.json:39:      "meteoro_raio": 70,
./data/cartas.json:40:      "meteoro_dano": 0.18,
./data/cartas.json:95:    "resiste_ambiente": {"rotulo": "Menos dano de zona e meteoro", "tipo": "%"},
./data/cartas.json:143:    {"id": "chuva_de_meteoros", "nome": "Chuva de Meteoros", "icone": "sol", "cor": [1.0, 0.5, 0.2], "desc": "Meteoros caem perto de todo mundo. Saia do círculo vermelho!", "efeitos": {}, "meteoros": true}
./data/sala_personalizada.json:2:    "_LEIA": "Sala personalizada (interface/ui_lan.gd e rede/sala_personalizada.gd). Formato livre por cor: cada vaga tem uma cor de cores_equipe, mesma cor e mesma equipe, qualquer combinacao vale (3x3, 2x2x2, 3x3x3, 2x1x3, cada um com cor unica e o todos contra todos). capacidade e o total de vagas da sala, de capacidade_minima a capacidade_maxima. Placar, meta de pontos, spawn e vitoria sao por cor. meta_pontos ajustavel com slider na sala, limites em data/pontos_partida.json; sem override, o padrao tambem vem de data/pontos_partida.json. Eventos ligaveis (meteoro, bau, buffs) nos presets e no padrao. Setinhas nas pontas do cabecalho do cartao giram a cor da vaga e o nome escrito no meio, de nomes_cores, diz o time, sem bolinhas de cor. Nas configuracoes, setinhas giram a cor de cada equipe com nome escrito do time. Tamanho da setinha em seta_cor.",
./data/sala_personalizada.json:31:            "meteoro": true,
./data/sala_personalizada.json:53:                "meteoro": true,
./data/sala_personalizada.json:69:                "meteoro": false,
./data/sala_personalizada.json:85:                "meteoro": true,
./data/sala_personalizada.json:101:                "meteoro": false,
./data/sala_personalizada.json:221:        "meteoro",
./data/idioma_en.json:813:    "Menos dano de zona e meteoro": "Less zone and meteor damage",
./data/meteoro_3d.json:1:{"_LEIA": "Visual 3D do meteoro do evento Chuva de Meteoros (arena3d/meteoro_3d.gd). Só aparência: aviso, raio e dano continuam em data/cartas.json (meteoro_aviso, meteoro_raio, meteoro_dano). Medidas em metros, tempos em segundos. Passo a passo em arena3d/COMO-TROCAR-METEORO.md.", "altura_queda_m": 8.0, "aviso_cor": "#ff3b1a", "chama_comprimento_m": 3.4, "chama_largura_m": 1.2, "cratera_segundos": 4.0, "desvio_queda_m": 4.0, "faiscas_quantidade": 90, "fenda_brilho": 1.7, "fenda_cor": "#ff6a1a", "fumaca_quantidade": 36, "giro_graus_por_s": 260.0, "impacto_fragmentos": 9, "impacto_particulas": 140, "luz_alcance_m": 9.0, "luz_energia": 2.2, "rocha_cor": "#3a2c26", "rocha_cor_clara": "#6b4a38", "rocha_raio_m": 1.05, "sombra_forca": 0.55}
./data/narracao_helmy.json:27:   "meteoro": 35,
./data/narracao_helmy.json:41:   "meteoro": 75,
./data/narracao_helmy.json:58:   "meteoro",
./data/narracao_helmy.json:221:  "meteoro": [
./data/narracao_helmy.json:224:    "arquivo": "voz_helmy_meteoro_1.mp3",
./data/narracao_helmy.json:229:    "arquivo": "voz_helmy_meteoro_2.mp3",
./data/narracao_helmy.json:234:    "arquivo": "voz_helmy_meteoro_3.mp3",
./data/atlas_3d.json:97:  "_LEIA": "Queda do Firmamento: meteoro com textura de ceu (azul profundo, estrelas, sol dourado e nebulosa) caindo no centro da area, anel dourado de orbita e poeira estelar no rastro. raio_m e altura_queda_m mandam no tamanho e na queda.",
./data/falas_helmy_60.json:298:    "meteoro": [
./data/falas_helmy_60.json:301:        "arquivo": "voz_helmy_meteoro_1.mp3",
./data/falas_helmy_60.json:311:        "arquivo": "voz_helmy_meteoro_2.mp3",
./data/falas_helmy_60.json:321:        "arquivo": "voz_helmy_meteoro_3.mp3",
./data/audio.json:53:   "meteoro": -2.0
./nucleo/bot.gd:426:	# aviso de meteoro: sai de baixo, nem que seja do baú
./nucleo/bot.gd:427:	var fuga: Vector2 = g.CARTAS.meteoro_perigo(g, m)
./nucleo/cartas.gd:307:		if bool(e.get("meteoros", false)) and not g.evento_ligado("meteoro"):
./nucleo/cartas.gd:570:# ---------------------------------------------------------------- chuva de meteoros (evento)
./nucleo/cartas.gd:571:# Evento com "meteoros": true. A cada 'meteoro_intervalo' segundos um meteoro mira perto de um lutador
./nucleo/cartas.gd:572:# vivo: aparece o aviso no chão e, depois de 'meteoro_aviso' segundos, cai tirando 'meteoro_dano'
./nucleo/cartas.gd:573:# da vida máxima de quem estiver dentro de 'meteoro_raio'. g.meteoros guarda os que estão caindo.
./nucleo/cartas.gd:574:static func meteoros_passo(g, dt: float) -> void:
./nucleo/cartas.gd:575:	if g.mode != "ffa" or not g.evento_ligado("meteoro"):
./nucleo/cartas.gd:576:		return   # dono desligou os meteoros nesta sala
./nucleo/cartas.gd:577:	for mt in g.meteoros:
./nucleo/cartas.gd:579:	var aviso: float = g.ccfg("meteoro_aviso", 1.3)
./nucleo/cartas.gd:580:	for mt in g.meteoros.duplicate():
./nucleo/cartas.gd:582:			g.meteoros.erase(mt)
## ferramentas
LEIA-ME.md
_achar_godot.bat
aplicar_peito_atlas.py
auditar_cartas.gd
auditar_cartas.gd.uid
balancear.bat
balancear.gd
balancear.gd.uid
balancear_cartas.bat
balancear_cartas.gd
balancear_cartas.gd.uid
blender
conferir_traducao.gd
conferir_traducao.gd.uid
corrigir_pegada_martelo_brom.py
discord_avisar_release.py
discord_embeds_oficiais.py
fatiar_sprites.bat
fatiar_sprites.gd
fatiar_sprites.gd.uid
gerar_aion_3d.py
gerar_atlas_3d.py
gerar_clipes_skill.py
gerar_lyra_andar_mirando.py
gerar_lyra_identidade.py
gerar_mapa_kit.py
gerar_musica_epica.py
gerar_pecas_telas.py
gerar_prova_chao_rachado.py
gerar_rework_personagens.py
gerar_simbolos_atributos.py
gerar_splash_atlas.py
mapa
medir_custo_ik.gd
medir_custo_ik.gd.uid
medir_fps_ambiente.gd
medir_fps_ambiente.gd.uid
medir_loading.gd
medir_loading.gd.uid
medir_loading_ascensao.gd
pintar_aion.py
pintar_atlas_uv.py
print_aion.gd
print_aion_costas.gd
print_aion_espada_unica.gd
print_aion_formas.gd
print_aion_hud_melee.gd
print_alinhamento.gd
print_alinhamento.gd.uid
print_altura_mapa.gd
print_arena3d.gd
print_arena3d.gd.uid
print_artes_padronizadas.gd
print_ascensao_1v1.gd
print_atlas_bots.gd
print_atlas_destino.gd
print_atlas_escala_exposicao.gd
print_avisos_vesper.gd
print_barra_dash.gd
print_bau_3d.gd
print_buffs_3d.gd
print_buffs_3d.gd.uid
print_camera_50_60_75.gd
print_cartas.gd
print_cartas.gd.uid
print_ceu_arena.gd
print_chat_abas.gd
print_chat_comandos_resize_fade.gd
print_chat_oculto_enter.gd
print_checkpoint_qc.gd
print_checkpoint_qc.gd.uid
print_colecao_filtros.gd
print_colecao_filtros.gd.uid
print_config.gd
print_config.gd.uid
print_dash_espaco.gd
print_decal_range.gd
print_direito_pt.gd
print_draft_cartas.gd
print_draft_cartas.gd.uid
print_emotes.gd
print_emotes.gd.uid
print_espectador.gd
print_espectador.gd.uid
print_fade_parede.gd
print_fila_regras.gd
print_fila_regras_partida.gd
print_fog_fade.gd
print_fundo_hub.gd
print_heroi_vistas.gd
print_heroi_vistas.gd.uid
print_herois_3d.gd
print_herois_3d.gd.uid
print_hub_lobby.gd
print_hud_bapbap.gd
print_hud_topo_chat.gd
print_hud_topo_simples.gd
print_icones_minimalistas.gd
print_icones_minimalistas.gd.uid
print_icones_vetor_hud.gd
print_juice.gd
print_juice.gd.uid
print_kaykit.gd
print_kaykit.gd.uid
print_lan_salas.gd
print_lan_salas.gd.uid
print_leitura.gd
print_libera_tudo.gd
print_libera_tudo.gd.uid
print_limpeza.gd
print_loading_arte.gd
print_loading_arte.gd.uid
print_login_hub.gd
print_loja_colecao.gd
print_loja_colecao.gd.uid
print_lyra_feedback.gd
print_mapa_definitivo.gd
print_mapa_modular.gd
print_mapa_modular.gd.uid
print_marca_vesper.gd
print_menu_arrumado.gd
print_menu_esc.gd
print_meta_pontos.gd
print_meteoro_3d.gd
print_moita.gd
print_movimento.gd
print_numeros_combate.gd
print_observador_adm.gd
print_observador_adm.gd.uid
print_pacote_beta.gd
print_pacote_beta.gd.uid
print_pacotes.gd
print_pacotes.gd.uid
print_peca_kit.gd
print_peca_kit.gd.uid
print_pedras_bioma.gd
print_pontos_skills.gd
print_projeteis_unicos.gd
print_projeteis_unicos.gd.uid
print_qc02.gd
print_qc02.gd.uid
print_quaternius.gd
print_quaternius.gd.uid
print_reroll_cartas.gd
print_rework_personagens.gd
print_sala_personalizada.gd
print_selecao_nova.gd
print_selecao_padronizada.gd
print_selecao_rodinha.gd
print_selecao_sem_modo.gd
print_selecao_versus_fim.gd
print_selecao_versus_fim.gd.uid
print_selo_arcano.gd
print_so_3d.gd
print_tela_inicial_abas.gd
print_tela_login.gd
print_telas.gd
print_telas.gd.uid
print_tooltip_simbolos.gd
print_ue_fonte.gd
print_ue_fonte.gd.uid
print_vegetacao.gd
print_vfx_brom.gd
print_vfx_piloto.gd
print_vfx_piloto.gd.uid
print_visao.gd
print_zona.gd
print_zona.gd.uid
prova_aion.py
prova_espada_tecido.py
simular_ascensao_bots.gd
testar.bat
testar.gd
testar.gd.uid
testar_fluxo_launcher_login.gd
testar_supabase.gd
testar_um.gd
testar_um.gd.uid
teste_ascensao_conquistas.gd
teste_ascensao_conquistas.gd.uid
teste_lan_duas_instancias.gd
teste_lan_duas_instancias.gd.uid
testes
transformar_assets_livres.py
trava_anti_regresso.py
uv_aion.py
verificar_aion_mao_uv.py
vfx_skills
video_rodada.gd
video_rodada.gd.uid
ferramentas/testar.gd:4:# Rode com ferramentas\testar.bat. No fim mostra "TUDO OK" ou a lista de problemas.
ferramentas/testar.gd:156:		print("  TUDO OK  (nenhum erro encontrado)")
ferramentas/vfx_skills/gerar_receitas.py:1145:         "- `ferramentas/testar.bat` no Godot termina com **TUDO OK** depois de trocar os PNG.",
ferramentas/trava_anti_regresso.py:23:print("TUDO OK" if not erros else "FALHAS: "+str(erros))
ferramentas/LEIA-ME.md:14:| `testar.bat` | Confere scripts, o `balance.json` (vírgula faltando, campo com nome errado, número negativo) e roda partidas bot x bot procurando erros. Termina com **TUDO OK** ou a lista do que quebrou. |
## cena partida
accounts.gd
accounts.gd.uid
amigos.gd
amigos.gd.uid
amigos_hub.gd
ascensao_bots.gd
bot.gd
bot.gd.uid
carregamento_partida.gd
carregamento_partida.gd.uid
cartas.gd
cartas.gd.uid
colecao.gd
colecao.gd.uid
controles.gd
controles.gd.uid
dojo2.gd
emotes.gd
emotes.gd.uid
lutador.gd
lutador.gd.uid
mercado.gd
mercado.gd.uid
mixagem.gd
musica.gd
musica.gd.uid
narracao_helmy.gd
navegacao_hub.gd
pings.gd
pings.gd.uid
pontos_partida.gd
pontos_partida.gd.uid
pos_partida.gd
pos_partida.gd.uid
progress.gd
progress.gd.uid
projeteis.gd
projeteis.gd.uid
sessao_login.gd
supabase_cliente.gd
telemetria.gd
telemetria.gd.uid
zona.gd
zona.gd.uid
zone_manager.gd
zone_manager.gd.uid
