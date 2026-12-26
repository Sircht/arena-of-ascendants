extends RefCounted
# DADOS DO HUB: única porta entre as abas e o que o jogo sabe da conta, das missões, do passe,
# dos heróis e da coleção. As abas só desenham; regra de jogo continua em nucleo/.
# Nada é inventado aqui: se o dado não existe no projeto, a função devolve vazio e a aba mostra
# o estado vazio.

const UI := preload("res://interface/ui.gd")
const TX := preload("res://interface/hub/textos.gd")
const PRG := preload("res://nucleo/progress.gd")
const COL := preload("res://nucleo/colecao.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const SPL := preload("res://interface/splash.gd")
const GUILD := preload("res://nucleo/guild.gd")
const AMIGOS := preload("res://nucleo/amigos.gd")

static var _json := {}
static var _colecao := {}     # categoria -> {"marca": número, "itens": Array}


# arquivo de data/ lido uma vez só
static func json(arquivo: String) -> Dictionary:
	if not _json.has(arquivo):
		var p := "res://data/" + arquivo
		var d = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
		_json[arquivo] = d if d is Dictionary else {}
	return _json[arquivo]


# ---------------------------------------------------------------- conta
static func nivel_conta(g) -> Dictionary:
	var lv: Array = g.accounts.level_of(int(g.prof.get("xp", 0))) if g.accounts != null else [1, 0, 1]
	return {"nivel": int(lv[0]), "xp": int(lv[1]), "meta": maxi(1, int(lv[2])), "frac": float(lv[1]) / maxf(1.0, float(lv[2]))}


static func pct(a: float, b: float) -> String:
	return "%d%%" % int(round(100.0 * a / b)) if b > 0.0 else "-"


static func kda(d: Dictionary) -> float:
	return (float(d.get("k", 0)) + float(d.get("a", 0))) / maxf(1.0, float(d.get("d", 0)))


# herói mais jogado; conta nova usa o herói escolhido agora
static func heroi_favorito(g) -> String:
	var melhor := ""
	var jogos := -1
	for h in g.prof.get("heroes", {}):
		if g.ORDER.has(h) and int(g.prof["heroes"][h].get("g", 0)) > jogos:
			jogos = int(g.prof["heroes"][h].get("g", 0))
			melhor = h
	return melhor if melhor != "" else g.my_cls


# os n heróis mais jogados (empate: mais maestria, depois a ordem normal)
static func mais_jogados(g, n: int) -> Array:
	var hs: Dictionary = g.prof.get("heroes", {})
	var lista: Array = g.ORDER.duplicate()
	lista.sort_custom(func(a, b):
		for campo in ["g", "mxp"]:
			var va := int(hs.get(a, {}).get(campo, 0))
			var vb := int(hs.get(b, {}).get(campo, 0))
			if va != vb:
				return va > vb
		return g.ORDER.find(a) < g.ORDER.find(b))
	return lista.slice(0, n)


static func nome_heroi(g, cls: String) -> String:
	return str(g.BAL.get(cls, {}).get("heroi", cls))


static func nomes_herois(g) -> Dictionary:
	var out := {}
	for c in g.ORDER:
		out[c] = nome_heroi(g, c)
	return out


# relê a conta gravada e troca as missões do dia se a data virou
static func atualizar(g) -> void:
	if g.accounts == null or g.acc_name == "":
		return
	g.accounts.ensure_daily(g.acc_name)
	g.prof = g.accounts.get_profile(g.acc_name)
	g.hist = g.accounts.get_history(g.acc_name)


static func salvar(g) -> void:
	if g.accounts != null and g.acc_name != "":
		g.accounts.save_profile(g.acc_name, g.prof)


# ---------------------------------------------------------------- missões do dia
static func missoes(g) -> Dictionary:
	var d: Dictionary = g.prof.get("daily", {})
	var lista: Array = d.get("list", [])
	return {"lista": lista, "feitas": lista.filter(func(m): return m.get("done", false)).size(), "total": lista.size(),
		"bonus": int(PRG.missions_data().get("bonus_todas", 0)), "bonus_recebido": bool(d.get("bonus", false))}


# as missões trocam à meia-noite do computador (nucleo/progress.gd -> today)
static func prazo_missoes() -> String:
	var agora := Time.get_datetime_dict_from_system()
	var falta := (23 - int(agora["hour"])) * 60 + (60 - int(agora["minute"]))
	return TX.t("missoes.novas_em", [falta / 60, falta % 60])


static func missao_texto(g, m: Dictionary) -> String:
	return UI.IDIOMA.t(str(m.get("desc", ""))).replace("{heroi}", nome_heroi(g, str(m.get("heroi", ""))))


static func missao_icone(m: Dictionary) -> String:
	return str(TX.lista("missoes.icones").get(str(m.get("stat", "")), "missoes"))


# ---------------------------------------------------------------- passe
# O passe tem XP próprio (data/passe.json). Nenhuma parte do jogo credita esse XP ainda e não há
# recompensas cadastradas: a tela mostra o valor real da conta e diz isso, sem usar o XP da conta.
static func passe(g) -> Dictionary:
	var c := json("passe.json")
	var por_nivel := maxi(1, int(c.get("xp_por_nivel", 100)))
	var xp := maxi(0, int(g.prof.get(str(c.get("campo_perfil", "passe_xp")), 0)))
	return {"nivel": xp / por_nivel + 1, "xp": xp % por_nivel, "meta": por_nivel, "frac": float(xp % por_nivel) / por_nivel,
		"recompensas": c.get("recompensas", [])}


# ---------------------------------------------------------------- amigos
static func resumo_amigos(g) -> String:
	var n := AMIGOS.friends(g).size()
	if n == 0:
		return TX.t("amigos.nenhum")
	return TX.t("amigos.um") if n == 1 else TX.t("amigos.varios", [n])


static func convites_guild() -> int:
	return GUILD.dados.get("convites", []).size()


static func resumo_guild() -> String:
	if GUILD.tem():
		return "[%s]" % GUILD.dados["guild"]["tag"]
	var n := convites_guild()
	return TX.t("guild.sem") if n == 0 else (TX.t("guild.um_convite") if n == 1 else TX.t("guild.convites_n", [n]))


# ---------------------------------------------------------------- coleção
# Itens de uma categoria. É a lista de nucleo/colecao.gd; em Skins entra também a aparência
# original de cada herói (todo mundo tem). Só recalcula quando a conta muda.
static func itens(g, categoria: String) -> Array:
	var marca := hash([g.prof.hash(), g.acc_name, g.acc_title, g.ORDER.size()])
	var c: Dictionary = _colecao.get(categoria, {})
	if c.get("marca", 0) == marca and not c.is_empty():
		return c["itens"]
	var lista := COL.itens(g.prof, categoria, g.acc_name, nomes_herois(g), g.acc_title)
	if categoria == "skins":
		lista = lista + g.ORDER.map(func(h): return skin_original(g, h, lista))
	_colecao[categoria] = {"marca": marca, "itens": lista}
	return lista


static func heroi_da_skin(it: Dictionary) -> String:
	if it.has("heroi"):
		return str(it["heroi"])
	for i in [COL.item_alpha(str(it.get("id", ""))), COL.item_beta(str(it.get("id", "")))]:
		if not i.is_empty():
			return str(i.get("heroi", ""))
	return ""


static func skin_original(g, cls: String, exclusivas: Array) -> Dictionary:
	var em_uso := not exclusivas.any(func(x): return x.get("equipado", false) and heroi_da_skin(x) == cls)
	return {"id": "original_" + cls, "original": true, "heroi": cls, "vaga": SKINS.vaga(cls), "nome": nome_heroi(g, cls),
		"tem": true, "como": TX.t("colecao.original_como"), "raridade": "", "equipado": em_uso, "arte": arte_original(g, cls)}


static func arte_original(g, cls: String) -> String:
	var p := str(json("colecao_layout.json").get("artes_originais", {}).get(cls, ""))
	return p if p != "" and ResourceLoader.exists(p) else SPL.caminho_arte_rework(g, cls, "original")


# original primeiro, depois as exclusivas
static func skins_do_heroi(g, cls: String) -> Array:
	var todas := itens(g, "skins").filter(func(x): return heroi_da_skin(x) == cls)
	return todas.filter(func(x): return x.get("original", false)) + todas.filter(func(x): return not x.get("original", false))


# "alpha", "beta" ou "original": a forma que interface/splash.gd desenha
static func forma_da_skin(it: Dictionary) -> String:
	if it.get("original", false):
		return "original"
	for i in [COL.item_alpha(str(it.get("id", ""))), COL.item_beta(str(it.get("id", "")))]:
		if not i.is_empty():
			return str(i.get("skin", "original"))
	return "original"


# enquadramento da arte no cartão: [x, y, aproximação], por item ou pelo tipo de arte
static func foco(it: Dictionary) -> Array:
	var f: Dictionary = json("colecao_layout.json").get("foco_cartao", {})
	return f.get(str(it.get("id", "")), f.get("original" if it.get("original", false) else "padrao", [0.5, 0.3, 1.0]))


static func cor_item(it: Dictionary) -> Color:
	if it.get("original", false):
		return UI.CLS_COL.get(str(it["heroi"]), Color("8fb8ee"))
	return COL.cor_raridade(str(it.get("raridade", "comum")))


static func rotulo_item(it: Dictionary) -> String:
	if it.get("original", false):
		return TX.t("colecao.original")
	return str(COL.raridade(str(it.get("raridade", "comum"))).get("nome", ""))


# Equipa (ou tira, se já estava), grava na conta e avisa a sala aberta. Única porta para
# Coleção, Personagens e Conquistas.
static func equipar(g, categoria: String, it: Dictionary) -> Dictionary:
	var r: Dictionary
	if it.get("original", false):
		if g.prof.get("equip") is Dictionary:
			g.prof["equip"].erase(str(it["vaga"]))
		r = {"ok": true, "msg": TX.t("colecao.voltou_original", [it["nome"]])}
	else:
		r = COL.equipar(g.prof, categoria, it, g.acc_title)
	if r["ok"]:
		if r.has("titulo"):
			g.acc_title = str(r["titulo"])
			if g.accounts != null and g.acc_name != "":
				g.accounts.set_title(g.acc_name, g.acc_title)
		salvar(g)
		if g.net != null and g.net.role != "":
			g.net.avisar_visual()
	return r


# Número de pioneiro desta conta (0 = sem pacote beta). Grava na primeira vez que aparece.
static func numero_pioneiro(g) -> int:
	var antes := int(g.prof.get("pioneiro_numero", 0))
	var num := COL.garantir_numero_pioneiro(g.prof, g.acc_name)
	if num > 0 and num != antes:
		salvar(g)
	return num


# ---------------------------------------------------------------- tempo e data
static func duracao(s: int) -> String:
	var d := s / 86400
	var h := (s % 86400) / 3600
	var m := (s % 3600) / 60
	return ("%dd %dh" % [d, h]) if d > 0 else ("%dh %02dm" % [h, m])


static func data_hora(iso: String) -> String:
	return ("%s  %s" % [data_curta(iso), iso.substr(11, 5)]).strip_edges()


static func data_curta(iso: String) -> String:
	var p := iso.left(10).split("-")
	return "%s/%s/%s" % [p[2], p[1], p[0]] if p.size() == 3 else ""


# 12500 -> "12.500"
static func milhar(n: int) -> String:
	var s := str(absi(n))
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ".")
		i -= 3
	return ("-" if n < 0 else "") + s


# 990 -> "R$ 9,90"
static func reais(centavos: int) -> String:
	return "R$ %s,%02d" % [milhar(centavos / 100), centavos % 100]
