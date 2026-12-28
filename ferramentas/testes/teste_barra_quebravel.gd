extends RefCounted
# Mini barra do que dá para quebrar (interface/barra_quebravel.gd): obelisco conta golpes, lanterna, muralha e pilar
# contam vida, e o que está na névoa não aparece.

const BQ := preload("res://interface/barra_quebravel.gd")
const TT := preload("res://ferramentas/testes/teste_tekton.gd")
const TK := preload("res://herois/skills_tekton.gd")


static func rodar(sim) -> Array:
	var p: Array = []
	var ok := func(c: bool, txt: String) -> void:
		if not c:
			p.append("Barra do que quebra: " + txt)
	var salvo := {}
	for k in ["P", "mode", "gtime", "walls", "obstacles", "obstacles_tiro", "render3d", "state", "los_mapa"]:
		salvo[k] = sim.get(k)
	sim.mode = "treino"   # sem névoa
	sim.obstacles = []
	sim.obstacles_tiro = []
	sim.walls = []
	sim.render3d = false
	sim.gtime = 100.0
	var d: Array = TT._dupla(sim, 60.0)
	var a = d[0]
	var b = d[1]
	ok.call(BQ.lista(sim).is_empty(), "sem nada quebrável não devia haver barra")

	# obelisco: uma casa por golpe, e cada golpe de verdade tira uma
	var o: Array = TT._por(sim, a, 60.0, 0.0)
	var l: Array = BQ.lista(sim)
	ok.call(l.size() == 1 and l[0]["casas"] == int(sim.BAL["tekton"]["golpes"]) and l[0]["resta"] == 1.0 and not l[0]["protegido"], "obelisco novo: barra cheia com uma casa por golpe")
	TK._levar(sim, a, o)
	l = BQ.lista(sim)
	ok.call(l.size() == 1 and absf(l[0]["resta"] - (1.0 - 1.0 / l[0]["casas"])) < 0.001, "um golpe devia tirar uma casa")
	a.tekton_obes = [[o[0], o[1], 99.5, 0]]
	ok.call(BQ.lista(sim)[0]["protegido"], "obelisco recém-caído devia aparecer protegido")
	a.tekton_obes = [[o[0], o[1], 101.0, 0]]
	ok.call(BQ.lista(sim).is_empty(), "obelisco ainda caindo não tem barra")
	# na pirâmide aguenta mais; fora do canto, não
	a.tekton_obes = [[o[0], o[1], 90.0, 6]]
	a.tekton_pir = [o[0], o[1], o[0] + 90.0, o[1], o[0], o[1] + 90.0, 99.0, 103.0, 0]
	l = BQ.lista(sim)
	ok.call(l[0]["casas"] == int(sim.BAL["tekton"]["golpes_ult"]) and absf(l[0]["resta"] - 0.25) < 0.001, "canto da pirâmide devia contar os golpes da ult")
	a.tekton_pir = []
	ok.call(BQ.lista(sim)[0]["resta"] > 0.0, "obelisco de pé nunca mostra barra vazia")
	TK.zerar(a)

	# lanterna do Mori
	var mori = sim.make_fighter("mori", sim.CENTER.x, false)
	mori.team = 0
	mori.chg_t["ml"] = 5.0
	mori.chg_t["ml_n"] = 0.0
	mori.chg_t["ml_x"] = sim.CENTER.x
	mori.chg_t["ml_y"] = sim.CENTER.y
	mori.chg_t["ml_v"] = mori.maxhp * float(sim.sk(mori, "e")["vida_lanterna"])
	sim.P = [mori, b]
	l = BQ.lista(sim)
	ok.call(l.size() == 1 and l[0]["tipo"] == "lanterna" and absf(l[0]["resta"] - 1.0) < 0.001, "lanterna nova: barra cheia")
	sim.SK["mori"]._ferir_lanterna(sim, mori, mori.chg_t["ml_v"] * 0.5)
	ok.call(absf(BQ.lista(sim)[0]["resta"] - 0.5) < 0.001, "metade da vida da lanterna, metade da barra")
	mori.chg_t["ml"] = 0.0

	# muralha e pilar; em outro plano (duelo) não aparece
	sim.walls = [{"x": a.x, "y": a.y, "r": 15.0, "hp": 70.0, "hp_max": 280.0, "t": 3.0, "gelo": true},
		{"x": a.x, "y": a.y, "r": 26.0, "hp": 320.0, "hp_max": 320.0, "t": 3.0, "atlas_pilar": true},
		{"x": a.x, "y": a.y, "r": 26.0, "hp": 320.0, "hp_max": 320.0, "t": 3.0, "atlas_pilar": true, "plano": 1}]
	l = BQ.lista(sim)
	ok.call(l.size() == 2 and l[0]["tipo"] == "gelo" and absf(l[0]["resta"] - 0.25) < 0.001 and l[1]["tipo"] == "pilar", "muralha e pilar deviam mostrar a própria vida, e só no mesmo plano")

	# névoa: o que o time não vê não ganha barra; o que é do próprio time aparece sempre
	sim.mode = "ffa"
	sim.state = "play"
	sim.los_mapa = func(_time, _o) -> bool: return false
	ok.call(sim.fog_on() and BQ.lista(sim).is_empty(), "o que está na névoa não pode aparecer")
	mori.chg_t["ml"] = 5.0
	ok.call(BQ.lista(sim).size() == 1, "a própria lanterna aparece mesmo na névoa")
	for k in salvo:
		sim.set(k, salvo[k])
	return p
