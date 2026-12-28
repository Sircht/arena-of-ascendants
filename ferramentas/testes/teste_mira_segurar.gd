extends RefCounted
# Segurar Q/E/R abre a mira, soltar dispara e fecha, cancelar fecha sem disparar.
# Confere também os números da mira em data/indicadores_range.json.

const CAMPOS := ["borda_opacidade", "borda_espessura_px", "brilho_opacidade", "brilho_espessura_px",
	"recheio_opacidade_centro", "recheio_opacidade_borda", "recheio_inicio", "alcance_opacidade", "guia_opacidade"]
const FORMAS := ["linha", "area", "em_volta", "cone", "muro", "nenhum", "dash", "alvo"]


static func rodar(sim) -> Array:
	var pr: Array = []
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/indicadores_range.json"))
	var cfg: Dictionary = d.get("mira", {}) if d is Dictionary else {}
	for c in CAMPOS:
		var v = cfg.get(c)
		if typeof(v) != TYPE_FLOAT or v < 0.0 or (not c.ends_with("_px") and v > 1.0):
			pr.append("Mira: campo '%s' falta ou está fora da faixa" % c)
	for c in ["cor_borda", "cor_recheio", "cor_recarga"]:
		if not Color.html_is_valid(str(cfg.get(c, "x"))):
			pr.append("Mira: cor '%s' inválida" % c)
	for cls in sim.SK:
		for k in sim.BAL[cls]["skills"]:
			var ind := str(sim.BAL[cls]["skills"][k].get("indicador", "linha"))
			if not ind in FORMAS:
				pr.append("Mira: %s %s usa a forma desconhecida '%s'" % [cls, k, ind])

	var guarda := {"P": sim.P, "state": sim.state, "buf": sim.in_buf, "pausa": sim.pause_open,
		"pick": sim.pick_open, "carta": sim.card_open, "edit": sim.adm_edit, "fantasma": sim.adm_fantasma}
	var m = load("res://nucleo/lutador.gd").new()
	m.cls = "mag"
	m.hp = 100.0
	sim.P = _lista(sim, m)
	sim.state = "play"
	sim.in_buf = {}
	sim.pause_open = false
	sim.pick_open = false
	sim.card_open = false
	sim.adm_edit = ""
	sim.adm_fantasma = false
	for k in ["q", "e", "r"]:
		sim.in_buf.clear()
		sim.play_press(k, true, false)
		if m.aim != k or sim.in_buf.has(k):
			pr.append("Mira: segurar %s não abriu a mira, ou disparou antes de soltar" % k)
		sim.play_press(k, false, false)
		if m.aim != "" or not sim.in_buf.has(k):
			pr.append("Mira: soltar %s não disparou, ou deixou a mira na tela" % k)
		sim.in_buf.clear()
		sim.play_press(k, true, false)
		sim.play_press("cancelar", true, false)
		sim.play_press(k, false, false)
		if m.aim != "" or sim.in_buf.has(k):
			pr.append("Mira: cancelar %s não fechou a mira, ou disparou ao soltar" % k)
	sim.play_press("q", true, false)
	sim.pause_open = true
	sim.passo_clique_basico(0.016)
	if m.aim != "":
		pr.append("Mira: abrir o menu com a tecla segurada deixou a mira presa")
	sim.P = guarda["P"]
	sim.state = guarda["state"]
	sim.in_buf = guarda["buf"]
	sim.pause_open = guarda["pausa"]
	sim.pick_open = guarda["pick"]
	sim.card_open = guarda["carta"]
	sim.adm_edit = guarda["edit"]
	sim.adm_fantasma = guarda["fantasma"]
	if pr.is_empty():
		print("   mira: segurar mostra, soltar dispara, cancelar some, 0 problema(s)")
	return pr


# lista com um lutador só, do mesmo tipo que a do jogo
static func _lista(sim, m):
	var l = sim.P.duplicate()
	l.clear()
	l.append(m)
	return l
