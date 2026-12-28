extends RefCounted
## Mini barra de vida em cima do que dá para quebrar: obelisco do Tekton, lanterna do Mori no chão, muralha do
## Boreas e pilar do Atlas. É a barra dos heróis em miniatura (interface/barra_vida.gd), sem nome.
## Tamanho e altura: data/quebraveis.json. Coisa nova que quebra = um item a mais em lista() e um tipo no JSON.
## Só lê o que já vai na rede, então o convidado vê o mesmo que o anfitrião.

const BARRA := preload("res://interface/barra_vida.gd")
const CORES := preload("res://interface/cores_leitura.gd")
const MORI := preload("res://herois/skills_mori.gd")
const TEKTON := preload("res://herois/skills_tekton.gd")
const CAMINHO := "res://data/quebraveis.json"

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
	return _cfg


## Tudo que dá para quebrar e que esta tela pode ver:
## {tipo, x, y, resta (0 a 1), casas (golpes que aguenta, 1 = vida corrida), dono (null = os dois times quebram), protegido}.
static func lista(g) -> Array:
	var out: Array = []
	var quem = g.visao_quem()
	if quem == null:
		return out
	for m in g.P:
		if not m.no_plano(quem):
			continue
		if m.cls == "tekton" and not m.tekton_obes.is_empty():
			var T: Dictionary = g.BAL["tekton"]
			for o in TEKTON.de_pe(g, m):
				var casas := int(T.get("golpes_ult", 8.0) if _no_canto(g, m, o) else T.get("golpes", 5.0))
				# depois da ult o limite volta a 5: quem já levou mais que isso cai no próximo golpe
				_por(g, out, {"tipo": "obelisco", "x": o[0], "y": o[1], "casas": casas, "dono": m,
					"resta": float(maxi(1, casas - int(o[3]))) / casas,
					"protegido": g.gtime < float(o[2]) + float(T.get("protegido", 1.0))})
		elif m.cls == "mori" and MORI.tem_lanterna(m):
			var cheia: float = m.maxhp * float(g.sk(m, "e").get("vida_lanterna", 0.2))
			_por(g, out, {"tipo": "lanterna", "x": MORI.tempo(m, "ml_x"), "y": MORI.tempo(m, "ml_y"), "casas": 1, "dono": m,
				"resta": MORI.tempo(m, "ml_v") / maxf(1.0, cheia), "protegido": false})
	if not g.walls.is_empty():
		var plano: int = g.plano_de(quem)
		for w in g.walls:
			if int(w.get("plano", -1)) == plano and float(w["hp"]) > 0.0:
				_por(g, out, {"tipo": "pilar" if w.get("atlas_pilar", false) else "gelo", "x": w["x"], "y": w["y"], "casas": 1, "dono": null,
					"resta": float(w["hp"]) / maxf(1.0, float(w.get("hp_max", w["hp"]))), "protegido": false})
	return out


## Canto da pirâmide de pé: aguenta mais golpes. Vai pelo lugar, porque o convidado não recebe a lista dos cantos.
static func _no_canto(g, m, o: Array) -> bool:
	if not TEKTON.na_ult(g, m):
		return false
	for i in 3:
		if TEKTON.canto(m.tekton_pir, i).distance_squared_to(Vector2(o[0], o[1])) < 1.0:
			return true
	return false


static func _por(g, out: Array, q: Dictionary) -> void:
	q["topo"] = g.head(q["x"], q["y"], float(cfg()["tipos"][q["tipo"]]["altura_m"]) * 24.0 / 0.78)   # head() trabalha em px de sprite
	if g.render3d and not g.screen_rect().grow(30.0).has_point(q["topo"]):
		return
	# névoa: a barra não entrega o que você não vê
	var time: int = g.visao_time()
	if (q["dono"] == null or q["dono"].team != time) and not g.ponto_visto_por(time, q["x"], q["y"]):
		return
	q["resta"] = clampf(q["resta"], 0.0, 1.0)
	out.append(q)


static func desenhar(g) -> void:
	var itens := lista(g)
	if itens.is_empty():
		return
	var c: Dictionary = BARRA.cfg(g.UI.nome_cfg())
	var alt := float(cfg()["altura_px"])
	g.screen_begin()
	for q in itens:
		var larg := float(cfg()["tipos"][q["tipo"]]["largura"])
		var topo: Vector2 = q["topo"]
		var r := Rect2(topo.x - larg * 0.5, topo.y - alt, larg, alt)
		var cor := Color.html(str(cfg()["cor_neutra"]))
		if q["dono"] != null:
			cor = CORES.cor(g, q["dono"], q["dono"] == g.visao_quem())
		if q["protegido"]:   # acabou de nascer: ainda não leva golpe, cor de escudo
			cor = BARRA._cor(c, "cor_escudo", "bfe6ff")
		g.draw_rect(r.grow(2.0), BARRA._cor(c, "cor_sombra", "05070db0"))
		g.draw_rect(r.grow(1.0), BARRA._cor(c, "cor_moldura", "c9b98f"))
		g.draw_rect(r, BARRA._cor(c, "cor_fundo", "1a1c22"))
		BARRA._faixa(g, BARRA._fatia(r, 0.0, q["resta"]), cor, c)
		BARRA._tiques(g, r, q["casas"], c)
	g.world_begin()
