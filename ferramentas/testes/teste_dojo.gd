extends RefCounted
# Dojo: botão no hub, mapa único e novo, alvos, reset de skills e saída fácil.

static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Dojo: " + s)
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/dojo.json"))
	if not cfg is Dictionary or cfg.get("alvos", []).size() < 3:
		falha.call("data/dojo.json sem alvos suficientes")
	var hub := FileAccess.get_file_as_string("res://interface/ui_hub.gd")
	if not hub.contains("dojo_rect") or not hub.contains('"DOJO"') or not hub.contains("go_training()"):
		falha.call("botão Dojo não voltou no hub")
	var main := FileAccess.get_file_as_string("res://main.gd")
	for trecho in ["dojo_reset_skills", "RESETAR SKILLS (0)", "ESC no Dojo so abre pausa", "sair só pelo botão SAIR", "nas abas do hub o ESC volta para a tela principal do hub", 'UIH.set_tab(self, "jogar")']:
		if not main.contains(trecho):
			falha.call("main.gd sem " + trecho)
	sim.mode = "treino"
	sim.match_vs = "treino"
	sim.obstacles = [Rect2(0, 0, 10, 10)]
	sim.buffs = [{"tipo": "dano", "x": 0.0, "y": 0.0, "t": 0.0, "ativo": true}]
	sim.start_training()
	if sim.state != "play":
		falha.call("Dojo não abriu direto, sem partida")
	if sim.obstacles.size() != 4 or not sim.buffs.is_empty():
		falha.call("Dojo sem as quatro bordas baixas do tatame ou com buff de partida")
	var bonecos := 0
	for m in sim.P:
		if m.dummy:
			bonecos += 1
	if bonecos < 3:
		falha.call("Dojo sem bonecos de treino")
	if not sim.P.is_empty():
		for k in ["b", "q", "e", "s", "r", "p"]:
			sim.P[0].cd[k] = 9.0
		sim.P[0].ult = 0.0
		sim.dojo_reset_skills()
		for k in ["b", "q", "e", "s", "r", "p"]:
			if float(sim.P[0].cd.get(k, 1.0)) != 0.0:
				falha.call("reset não zerou recarga " + k)
		if sim.P[0].ult != 100.0:
			falha.call("reset não encheu a ult")
	var mapa_src := FileAccess.get_file_as_string("res://arena3d/mapa_dojo.gd")
	for trecho in ["_tatame", "_centro", "_bordas", "_biombo_norte", "borda_dojo"]:
		if not mapa_src.contains(trecho):
			falha.call("mapa_dojo.gd sem " + trecho)
	var jogo_src := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	if not jogo_src.contains("mapa = MAPA_DOJO.new()"):
		falha.call("jogo_base não abre o mapa do Dojo no treino")
	if not jogo_src.contains('sim.mode = str(cfg.get("mode", "ffa"))'):
		falha.call("jogo_base força partida e ignora o treino do hub")
	var cfg_mapa: Dictionary = cfg.get("mapa", {})
	if float(cfg_mapa.get("largura_m", 0.0)) <= 0.0 or cfg_mapa.get("texturas", {}).is_empty():
		falha.call("data/dojo.json sem bloco mapa do Dojo")
	return problemas
