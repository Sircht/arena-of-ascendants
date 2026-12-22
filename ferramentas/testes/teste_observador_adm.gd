extends RefCounted
# Testes do observador ADM (painel F1): zoom destravado, modo fantasma só
# observador sem personagem nenhum, voo com WASD sem mover o herói, sair
# restaurando herói, câmera e zoom, e jogador comum sem acesso.
# Também trava o Dojo sem menu no canto: sem caixa CONTROLE na tela e com
# as ações do Dojo seguindo no ESC, aba Dojo. Devolve a lista de problemas.

const GUARDAR := ["P", "mode", "state", "is_adm", "adm_open", "adm_used",
	"view_zoom", "view_zoom_target", "pause_open", "card_open", "pick_open", "chat_open"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Observador ADM: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v

	# Dojo sem menu no canto, ações no ESC
	var main_txt := FileAccess.get_file_as_string("res://main.gd")
	var pausa_txt := FileAccess.get_file_as_string("res://interface/ui_pause.gd")
	if main_txt.contains("dojo_aba_aberta") or main_txt.contains("dojo_cursor_livre") \
			or main_txt.contains("dojo_botoes") or main_txt.contains('"CONTROLE "'):
		falha.call("caixa CONTROLE voltou para o canto do Dojo")
	if not main_txt.contains("func dojo_acao"):
		falha.call("dojo_acao sumiu, a aba Dojo do ESC ficou sem ações")
	if not pausa_txt.contains('"dojo" if no_dojo(g) else "main"'):
		falha.call("ESC sem aba Dojo dentro do Dojo")
	if not pausa_txt.contains('g.mode == "treino" and g.state == "play"'):
		falha.call("aba Dojo vazou para fora do Dojo")

	# cena mínima: eu e um inimigo no Dojo
	var c: Vector2 = sim.CENTER
	var eu = sim.make_fighter("war", c.x - 160.0, false)
	var ini = sim.make_fighter("war", c.x + 160.0, true)
	eu.team = 0
	ini.team = 1
	eu.y = c.y
	ini.y = c.y
	sim.P = [eu, ini]
	sim.mode = "treino"
	sim.state = "play"
	sim.pause_open = false
	sim.card_open = false
	sim.pick_open = false
	sim.chat_open = false
	sim.adm_obs_resetar()
	sim.view_zoom_target = 0.8
	sim.view_zoom = 0.8

	# jogador comum não acessa nada do observador
	sim.is_adm = false
	if sim.adm_pode_observador():
		falha.call("jogador comum pode abrir o observador")
	if sim.adm_definir_zoom_livre(true) or sim.adm_zoom_livre:
		falha.call("jogador comum destravou o zoom")
	if sim.adm_entrar_fantasma() or sim.adm_fantasma:
		falha.call("jogador comum entrou no modo fantasma")
	if sim.adm_obs_acao("fantasma") or sim.adm_fantasma:
		falha.call("jogador comum entrou no fantasma pelo painel")

	# zoom travado respeita a faixa de partida dos dois lados
	sim.is_adm = true
	sim.view_zoom_target = 0.8
	for i in range(40):
		sim.adm_aplicar_roda_zoom(1)
	if sim.view_zoom_target > sim.ZOOM_MAX + 0.001:
		falha.call("zoom travado passou do máximo de partida")
	for i in range(80):
		sim.adm_aplicar_roda_zoom(-1)
	if sim.view_zoom_target < sim.ZOOM_MIN - 0.001:
		falha.call("zoom travado passou do mínimo de partida")

	# zoom destravado passa bem além e desligar volta para a faixa normal
	sim.view_zoom_target = 0.8
	if not sim.adm_definir_zoom_livre(true):
		falha.call("ADM não conseguiu destravar o zoom")
	for i in range(40):
		sim.adm_aplicar_roda_zoom(1)
	if sim.view_zoom_target <= sim.ZOOM_MAX:
		falha.call("zoom destravado não aproximou além da faixa normal")
	if sim.view_zoom_target > sim.adm_obs_num("zoom_max", 6.0) + 0.001:
		falha.call("zoom destravado passou do limite do data/adm.json")
	for i in range(120):
		sim.adm_aplicar_roda_zoom(-1)
	if sim.view_zoom_target >= sim.ZOOM_MIN:
		falha.call("zoom destravado não afastou além da faixa normal")
	if sim.view_zoom_target < sim.adm_obs_num("zoom_min", 0.12) - 0.001:
		falha.call("zoom destravado passou do limite mínimo do data/adm.json")
	if sim.adm_zoom_pct() >= 100:
		falha.call("porcentagem do zoom afastado não caiu abaixo de 100")
	sim.adm_definir_zoom_livre(false)
	if sim.view_zoom_target < sim.ZOOM_MIN or sim.view_zoom_target > sim.ZOOM_MAX:
		falha.call("desligar o zoom destravado deixou a câmera fora da faixa normal")

	# modo fantasma: sem personagem nenhum, herói parado e fora de alvo
	sim.view_zoom_target = 0.9
	var pos_heroi := Vector2(eu.x, eu.y)
	var hp_heroi: float = eu.hp
	sim.adm_open = true
	if not sim.adm_entrar_fantasma():
		falha.call("ADM não entrou no modo fantasma")
	if sim.adm_open:
		falha.call("painel ADM não recolheu ao entrar no fantasma")
	if not sim.adm_zoom_livre:
		falha.call("fantasma não destravou a rodinha do zoom")
	if sim.adm_obs_pos != pos_heroi:
		falha.call("câmera do observador não nasceu no herói")
	if eu in sim.enemies(ini):
		falha.call("herói fantasma continua alvo do inimigo")
	var dano: Dictionary = sim.dmg(eu, 999.0, ini, {"src": "adm"})
	if float(dano.get("aplicado", -1.0)) != 0.0 or eu.hp != hp_heroi:
		falha.call("herói fantasma tomou dano")
	if sim.play_controls_ok():
		falha.call("skills continuam liberadas no fantasma")
	eu.mx = 1.0
	eu.fire = true
	sim.read_input()
	if eu.mx != 0.0 or eu.fire:
		falha.call("input continua controlando o herói no fantasma")

	# WASD voa a câmera e não move o herói, Espaço sobe e Shift acelera
	var cam_antes: Vector2 = sim.adm_obs_pos
	sim.adm_obs_mover(1.0, Vector2(1, 0), 0.0, false)
	if sim.adm_obs_pos.x <= cam_antes.x:
		falha.call("D não voou a câmera para a direita")
	sim.adm_obs_mover(1.0, Vector2(0, -1), 0.0, false)
	if sim.adm_obs_pos.y >= cam_antes.y:
		falha.call("W não voou a câmera para cima do mapa")
	if Vector2(eu.x, eu.y) != pos_heroi:
		falha.call("voo do observador moveu o herói")
	sim.adm_obs_mover(0.5, Vector2.ZERO, 1.0, false)
	if sim.adm_obs_altura_m <= 0.0:
		falha.call("Espaço não subiu a câmera do observador")
	sim.adm_obs_mover(1.0, Vector2.ZERO, -1.0, false)
	if sim.adm_obs_altura_m != 0.0:
		falha.call("Ctrl não desceu a câmera até o chão")
	var x_lento: float = sim.adm_obs_pos.x
	sim.adm_obs_mover(0.1, Vector2(1, 0), 0.0, false)
	var passo_lento: float = sim.adm_obs_pos.x - x_lento
	var x_rapido: float = sim.adm_obs_pos.x
	sim.adm_obs_mover(0.1, Vector2(1, 0), 0.0, true)
	if sim.adm_obs_pos.x - x_rapido <= passo_lento * 1.5:
		falha.call("Shift não acelerou o voo do observador")
	# sem fog no observador enxerga o inimigo longe, com fog volta o normal
	sim.adm_obs_sem_fog = true
	if not sim.seen_by(0, ini):
		falha.call("observador sem fog não enxerga o mapa")

	# sair restaura herói, câmera e zoom normal sem resetar o treino
	if not sim.adm_sair_fantasma():
		falha.call("não saiu do modo fantasma")
	if sim.adm_fantasma or sim.adm_zoom_livre:
		falha.call("sair do fantasma deixou zoom destravado ligado")
	if absf(sim.view_zoom_target - 0.9) > 0.001:
		falha.call("sair do fantasma não restaurou o zoom de antes")
	if Vector2(eu.x, eu.y) != pos_heroi or eu.hp != hp_heroi:
		falha.call("sair do fantasma mexeu no herói")
	if not (eu in sim.enemies(ini)):
		falha.call("herói não voltou a ser alvo depois do fantasma")
	if not sim.play_controls_ok():
		falha.call("herói não voltou a ser controlável depois do fantasma")
	if not sim.adm_used:
		falha.call("partida com observador ADM não marcou adm_used")

	# painel tem a seção de câmera com sliders de porcentagem
	var ui_txt := FileAccess.get_file_as_string("res://interface/ui_adm.gd")
	for trecho in ["Zoom destravado", "Modo fantasma", "Velocidade do voo",
			"Inclinação da câmera", "Voltar ao herói", "Zoom atual"]:
		if not ui_txt.contains(trecho):
			falha.call("painel ADM sem " + trecho)

	sim.adm_obs_resetar()
	for k in GUARDAR:
		sim.set(k, salvo[k])
	print("   observador ADM: zoom destravado, fantasma sem personagem, voo e restauração, ok = %s" % problemas.is_empty())
	return problemas
