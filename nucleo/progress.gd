extends RefCounted
# Conquistas (títulos), maestria por herói e contas ADM.
# Tudo vem de data/conquistas.json e data/adm.json: dá para mudar sem mexer no código.

const ACH_PATH := "res://data/conquistas.json"
const ADM_PATH := "res://data/adm.json"
const TESTERS_PATH := "res://data/testers.json"
const MISSIONS_PATH := "res://data/missoes.json"
const TESTER_TITLES := {"alpha": "Alpha Tester", "beta": "Beta Tester"}
const STAT_TOP := {"partidas": "games", "vitorias": "wins", "abates": "kills", "assistencias": "assists",
	"maior_combo": "best_combo", "melhor_sequencia": "best_streak", "dano_total": "dmg"}
const LOW_HP := 0.15   # "por um fio": venceu com menos de 15% da vida

static var _data := {}
static var _adm: Array = []
static var _testers := {}
static var _loaded := false

## Conta de administrador aberta neste PC: a coleção inteira fica liberada (títulos aqui embaixo,
## o resto em nucleo/colecao.gd, possui). Quem liga e desliga é o is_adm do main.gd. Não grava
## nada no perfil: quem perde o cargo volta a ter só o que era seu.
static var tudo_liberado := false


static func load_all() -> void:
	_loaded = true
	_data = {}
	_adm = []
	var js := JSON.new()
	if FileAccess.file_exists(ACH_PATH) and js.parse(FileAccess.get_file_as_string(ACH_PATH)) == OK and js.data is Dictionary:
		_data = js.data
	else:
		push_warning("data/conquistas.json não encontrado ou com erro")
	var jt := JSON.new()
	_testers = {}
	if FileAccess.file_exists(TESTERS_PATH) and jt.parse(FileAccess.get_file_as_string(TESTERS_PATH)) == OK and jt.data is Dictionary:
		_testers = jt.data
	var ja := JSON.new()
	if FileAccess.file_exists(ADM_PATH) and ja.parse(FileAccess.get_file_as_string(ADM_PATH)) == OK and ja.data is Dictionary:
		for n in ja.data.get("contas", []):
			_adm.append(str(n).strip_edges().to_lower())


static func data() -> Dictionary:
	if not _loaded:
		load_all()
	return _data


static func is_adm(name: String) -> bool:
	if not _loaded:
		load_all()
	return name.strip_edges().to_lower() in _adm


static func achievements() -> Array:
	return data().get("conquistas", [])


# valor de uma estatística no perfil (as básicas ficam no topo, as novas em "stats")
static func stat(p: Dictionary, key: String) -> float:
	var top := STAT_TOP
	if top.has(key):
		return float(p.get(top[key], 0))
	# "heroi:arc:k" = abates com a Lyra (g partidas, w vitórias, k abates, a assistências, mxp maestria)
	if key.begins_with("heroi:"):
		var parts := key.split(":")
		if parts.size() == 3:
			return float(p.get("heroes", {}).get(parts[1], {}).get(parts[2], 0))
	return float(p.get("stats", {}).get(key, 0))


# ---------------------------------------------------------------- maestria
static func mastery_cfg() -> Dictionary:
	return data().get("maestria", {"niveis": [0, 400, 1000, 2000, 3500, 5500, 8000],
		"nomes": ["Novato", "Aprendiz", "Adepto", "Veterano", "Mestre", "Grão-Mestre", "Lenda"], "titulo_niveis": [5, 7],
		"xp_partida": 60, "xp_vitoria": 120, "xp_abate": 12, "xp_assistencia": 6})


static func mastery_xp(rec: Dictionary) -> int:
	var c := mastery_cfg()
	if rec.get("left", false):
		return 0
	return int(c.get("xp_partida", 60)) + (int(c.get("xp_vitoria", 120)) if rec.get("win", false) else 0) \
		+ int(c.get("xp_abate", 12)) * int(rec.get("k", 0)) + int(c.get("xp_assistencia", 6)) * int(rec.get("a", 0))


# [nível (1..), nome, xp dentro do nível, xp para o próximo (0 se no máximo)]
static func mastery_level(mxp: int) -> Array:
	var c := mastery_cfg()
	var lv: Array = c.get("niveis", [0])
	var names: Array = c.get("nomes", [])
	var level := 1
	for i in range(lv.size()):
		if mxp >= int(lv[i]):
			level = i + 1
	var nm: String = str(names[level - 1]) if level - 1 < names.size() else "Nível %d" % level
	if level >= lv.size():
		return [level, nm, 0, 0]
	return [level, nm, mxp - int(lv[level - 1]), int(lv[level]) - int(lv[level - 1])]


static func mastery_titles(p: Dictionary, hero_names: Dictionary) -> Array:
	var out: Array = []
	var c := mastery_cfg()
	var names: Array = c.get("nomes", [])
	for h in p.get("heroes", {}):
		var ml := mastery_level(int(p["heroes"][h].get("mxp", 0)))
		for tl in c.get("titulo_niveis", []):
			if int(ml[0]) >= int(tl) and int(tl) - 1 < names.size():
				out.append("%s de %s" % [names[int(tl) - 1], hero_names.get(h, h)])
		# títulos próprios de cada herói, por nível de maestria
		var own: Dictionary = c.get("titulos_herois", {}).get(h, {})
		for lv in own:
			if int(ml[0]) >= int(lv):
				out.append(str(own[lv]))
	return out


# ---------------------------------------------------------------- títulos
# conquista obtida: pela estatística OU liberada na mão pelo ADM (sem mexer nas estatísticas)
static func has_ach(p: Dictionary, a: Dictionary) -> bool:
	if p.get("liberadas", []).has(str(a.get("id", ""))):
		return true
	return stat(p, str(a.get("stat", ""))) >= float(a.get("meta", 1))


static func unlocked_ids(p: Dictionary) -> Array:
	var out: Array = []
	for a in achievements():
		if has_ach(p, a):
			out.append(str(a.get("id", "")))
	return out


# todos os títulos que a conta pode usar
# fase de testes ligada agora ("alpha", "beta" ou "")
static func tester_phase() -> String:
	if not _loaded:
		load_all()
	return str(_testers.get("fase_atual", ""))


# fases em que a conta testou: as marcadas no perfil (ganhas ao entrar no jogo) + as listas de data/testers.json
static func tester_phases(p: Dictionary, name: String) -> Array:
	if not _loaded:
		load_all()
	var out: Array = []
	var low := name.strip_edges().to_lower()
	for ph in ["alpha", "beta"]:
		var listed: bool = _testers.get(ph, []).map(func(n): return str(n).strip_edges().to_lower()).has(low)
		if listed or p.get("tester", []).has(ph):
			out.append(ph)
	return out


static func titles(p: Dictionary, name: String, hero_names: Dictionary) -> Array:
	if tudo_liberado:
		return todos_os_titulos(hero_names)
	var out: Array = []
	if is_adm(name):
		out.append("ADM")
	for ph in tester_phases(p, name):
		out.append(TESTER_TITLES[ph])
	for a in achievements():
		if has_ach(p, a):
			out.append(str(a.get("titulo", "")))
	out.append_array(mastery_titles(p, hero_names))
	# títulos comprados na Loja rotativa e título do pacote beta tester (nucleo/colecao.gd)
	var col = load("res://nucleo/colecao.gd")
	if col.tem_pacote_beta(p, name):
		for it in col.itens_beta():
			if str(it.get("tipo", "")) == "titulo":
				out.append(str(it.get("nome", "")))
	for it in col.catalogo():
		if it["tipo"] == "titulo" and it["id"] in p.get("colecao", []):
			out.append(str(it["nome"]))
	return out


# todos os títulos do jogo, sem repetir (conta de administrador)
static func todos_os_titulos(hero_names: Dictionary) -> Array:
	var col = load("res://nucleo/colecao.gd")
	var topo := int(mastery_cfg().get("niveis", [0]).back())
	var herois := {}
	for h in hero_names:
		herois[h] = {"mxp": topo}
	var lista: Array = ["ADM"] + TESTER_TITLES.values()
	lista.append_array(achievements().map(func(a): return str(a.get("titulo", ""))))
	lista.append_array(mastery_titles({"heroes": herois}, hero_names))
	for it in col.itens_beta() + col.catalogo():
		if str(it.get("tipo", "")) == "titulo":
			lista.append(str(it.get("nome", "")))
	var out: Array = []
	for t in lista:
		if t != "" and not t in out:
			out.append(t)
	return out


static func title_of(id: String) -> String:
	for a in achievements():
		if str(a.get("id", "")) == id:
			return str(a.get("titulo", id))
	return id


# ---------------------------------------------------------------- missões do dia
static var _missions := {}

static func missions_data() -> Dictionary:
	if _missions.is_empty():
		var js := JSON.new()
		if FileAccess.file_exists(MISSIONS_PATH) and js.parse(FileAccess.get_file_as_string(MISSIONS_PATH)) == OK and js.data is Dictionary:
			_missions = js.data
		else:
			_missions = {"missoes": []}
	return _missions


static func today() -> String:
	return Time.get_date_string_from_system()


# 3 missões sorteadas (sempre as mesmas para a mesma conta no mesmo dia)
static func roll_daily(name: String, date: String, heroes: Array) -> Array:
	var pool: Array = missions_data().get("missoes", []).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name.to_lower() + "|" + date)
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		var m: Dictionary = pool.pop_at(rng.randi() % pool.size()).duplicate()
		if str(m.get("heroi", "")) == "?":
			m["heroi"] = heroes[rng.randi() % heroes.size()] if not heroes.is_empty() else "war"
		m["prog"] = 0
		m["done"] = false
		out.append(m)
	return out


# quanto uma partida avança a missão
static func mission_gain(m: Dictionary, rec: Dictionary) -> int:
	var st: Dictionary = rec.get("st", {})
	match str(m.get("stat", "")):
		"partidas":
			return 1
		"vitorias":
			return 1 if rec.get("win", false) else 0
		"abates":
			return int(rec.get("k", 0))
		"assistencias":
			return int(rec.get("a", 0))
		"dano":
			return int(rec.get("dmg", 0))
		"combo":
			return int(rec.get("combo", 0))
		"heroi":
			return 1 if str(rec.get("hero", "")) == str(m.get("heroi", "")) else 0
		"modo":
			return 1 if str(rec.get("mode", "")) == str(m.get("modo", "")) else 0
	return int(st.get(str(m.get("stat", "")), 0))
