extends RefCounted
# CONQUISTAS: títulos para usar, maestria e a lista de conquistas com pesquisa e filtros.
# Conquistas, títulos e maestria: nucleo/progress.gd e data/conquistas.json.

const PRG := preload("res://nucleo/progress.gd")
const COL := preload("res://nucleo/colecao.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const CAMPOS := preload("res://interface/hub/campos.gd")
const PERFIL := preload("res://interface/hub/aba_perfil.gd")

const FILTROS := ["todas", "obtidas", "faltam", "favoritas"]
const TITULOS := 6        # fileiras de títulos visíveis (2 colunas)
const FILEIRAS := 7       # fileiras de conquistas visíveis (2 colunas)

static var filtro := "todas"
static var heroi := ""
static var _pos := 0
static var _pos_titulos := 0
static var _cache := {"marca": 0, "itens": []}


# ---------------------------------------------------------------- áreas clicáveis
static func esq_rect() -> Rect2:
	return PERFIL.esq_rect()

static func dir_rect() -> Rect2:
	return PERFIL.dir_rect()

static func titulo_rect(k: int) -> Rect2:
	var r := esq_rect()
	var w := (r.size.x - 48.0) * 0.5
	return Rect2(r.position.x + 14 + (k % 2) * (w + 8), r.position.y + 58 + int(k / 2) * 32, w, 28)

static func busca_rect() -> Rect2:
	var r := dir_rect()
	return Rect2(r.position.x + 14, r.position.y + 44, 190, 28)

static func filtros_rect() -> Rect2:
	var b := busca_rect()
	return Rect2(b.end.x + 10, b.position.y, dir_rect().end.x - b.end.x - 24, 28)

# i = 0 é "todos os heróis"
static func heroi_rect(i: int) -> Rect2:
	var r := dir_rect()
	return Rect2(r.position.x + 14 + (0.0 if i == 0 else 58.0 + (i - 1) * 32.0), r.position.y + 80, 52.0 if i == 0 else 28.0, 28)

static func conquista_rect(k: int) -> Rect2:
	var r := dir_rect()
	var w := (r.size.x - 46.0) * 0.5
	return Rect2(r.position.x + 14 + (k % 2) * (w + 8), r.position.y + 118 + int(k / 2) * 50, w, 45)

static func estrela_rect(k: int) -> Rect2:
	var b := conquista_rect(k)
	return Rect2(b.end.x - 24, b.position.y + 3, 20, 20)


# ---------------------------------------------------------------- dados
static func _heroi_de(a: Dictionary) -> String:
	var st := str(a.get("stat", ""))
	return st.split(":")[1] if st.begins_with("heroi:") else ""


# conquistas do filtro atual, favoritas primeiro
static func lista(g) -> Array:
	var q := COL._normalizar(CAMPOS.texto(g, "conquistas"))
	var marca := hash([q, filtro, heroi, g.favs, g.prof.hash()])
	if _cache["marca"] == marca:
		return _cache["itens"]
	var fav := func(a): return g.favs.has(str(a.get("id", "")))
	var itens: Array = PRG.achievements().filter(func(a):
		if heroi != "" and _heroi_de(a) != heroi:
			return false
		if q != "" and not COL._normalizar(str(a.get("titulo", "")) + " " + str(a.get("desc", ""))).contains(q):
			return false
		match filtro:
			"obtidas": return PRG.has_ach(g.prof, a)
			"faltam": return not PRG.has_ach(g.prof, a)
			"favoritas": return fav.call(a)
		return true)
	itens = itens.filter(fav) + itens.filter(func(a): return not fav.call(a))
	_cache = {"marca": marca, "itens": itens}
	return itens


# títulos que a conta pode usar: sem título, favoritos e o resto
static func titulos(g) -> Array:
	var todos: Array = PRG.titles(g.prof, g.acc_name, D.nomes_herois(g))
	var favoritos: Array = PRG.achievements().filter(func(a): return g.favs.has(str(a.get("id", "")))).map(func(a): return str(a.get("titulo", "")))
	return [""] + todos.filter(func(t): return t in favoritos) + todos.filter(func(t): return not t in favoritos)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	C.subabas(g, PERFIL.opcoes(), "conquistas", mp)
	_titulos(g, mp)
	_conquistas(g, mp)
	C.campo(g, busca_rect(), CAMPOS.foco_em(g) == "conquistas")
	CAMPOS.mostrar(g, "conquistas", busca_rect())


static func _titulos(g, mp: Vector2) -> void:
	var r := esq_rect()
	C.painel(g, r)
	var x := r.position.x + 18.0
	C.nobre(g, TX.t("conquistas.seus_titulos"), Vector2(x, r.position.y + 28), E.T_SECAO, E.OURO_CLARO)
	C.texto(g, TX.t("conquistas.titulos_info"), Vector2(x, r.position.y + 46), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36)
	var l := titulos(g)
	var maximo := C.linhas_ate(l.size(), 2, TITULOS)
	_pos_titulos = clampi(_pos_titulos, 0, maximo)
	for k in range(TITULOS * 2):
		var i := _pos_titulos * 2 + k
		if i >= l.size():
			break
		var on: bool = g.acc_title == l[i]
		C.botao(g, titulo_rect(k), ("<%s>" % l[i]) if l[i] != "" else TX.t("perfil.sem_titulo"), mp, "em_uso" if on else "comum")
	C.rolagem(g, Rect2(r.end.x - 15, r.position.y + 58, 5, TITULOS * 32 - 4), _pos_titulos, maximo, TITULOS)
	var y := r.position.y + 276.0
	C.divisor(g, x, r.end.x - 18, y - 22)
	C.nobre(g, TX.t("personagens.maestria"), Vector2(x, y), E.T_SECAO, E.OURO_CLARO)
	for cls in D.mais_jogados(g, 5):
		var hd: Dictionary = g.prof.get("heroes", {}).get(cls, {})
		var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
		PERFIL.retrato(g, cls, Rect2(x + 2, y + 10, 28, 28), int(hd.get("g", 0)) == 0)
		C.texto(g, D.nome_heroi(g, cls), Vector2(x + 42, y + 22), E.T_CORPO, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, 120)
		C.texto(g, "%d · %s" % [ml[0], C.UI.IDIOMA.t(str(ml[1]))], Vector2(x + 42, y + 36), E.T_LEGENDA + 1, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, 120)
		var bx := x + 176.0
		var bw := r.end.x - bx - 20.0
		C.barra(g, Rect2(bx, y + 16, bw, 6), 1.0 if int(ml[3]) == 0 else float(ml[2]) / float(ml[3]), C.UI.CLS_COL.get(cls, E.OURO))
		C.texto(g, TX.t("personagens.maximo") if int(ml[3]) == 0 else "%d / %d" % [ml[2], ml[3]], Vector2(bx, y + 36), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, bw)
		y += 37.0


static func _conquistas(g, mp: Vector2) -> void:
	var r := dir_rect()
	C.painel(g, r)
	var todas: Array = PRG.achievements()
	var feitas := todas.filter(func(a): return PRG.has_ach(g.prof, a)).size()
	C.nobre(g, TX.t("perfil.conquistas"), r.position + Vector2(18, 28), E.T_SECAO, E.OURO_CLARO)
	C.texto(g, "%d / %d" % [feitas, todas.size()], Vector2(r.position.x, r.position.y + 28), E.T_DESTAQUE, E.OURO, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 20)
	C.barra(g, Rect2(r.end.x - 230, r.position.y + 20, 150, 6), float(feitas) / maxf(1.0, todas.size()))
	C.segmentos(g, filtros_rect(), FILTROS.map(func(f): return TX.t("conquistas.filtros." + f)), FILTROS.find(filtro), mp, E.T_LEGENDA + 1)
	C.botao(g, heroi_rect(0), TX.t("conquistas.todos"), mp, "em_uso" if heroi == "" else "comum", true, E.T_LEGENDA + 1)
	for i in range(g.ORDER.size()):
		var hr := heroi_rect(i + 1)
		var on: bool = heroi == g.ORDER[i]
		C.UI.hov(g, hr, hr.has_point(mp))
		PERFIL.retrato(g, g.ORDER[i], hr, heroi != "" and not on)
		if on or hr.has_point(mp):
			g.draw_rect(hr.grow(1.5), E.OURO_CLARO, false, 2.0 if on else 1.0)
	var l := lista(g)
	if l.is_empty():
		var procurou := heroi != "" or CAMPOS.texto(g, "conquistas") != ""
		C.vazio(g, Rect2(r.position + Vector2(0, 110), r.size - Vector2(0, 120)), "busca" if procurou else "trofeu", TX.t("conquistas.nada") if procurou else TX.t("conquistas.vazio." + filtro))
		return
	var maximo := C.linhas_ate(l.size(), 2, FILEIRAS)
	_pos = clampi(_pos, 0, maximo)
	for k in range(FILEIRAS * 2):
		var i := _pos * 2 + k
		if i < l.size():
			_conquista(g, k, l[i], mp)
	C.rolagem(g, Rect2(r.end.x - 15, r.position.y + 118, 5, FILEIRAS * 50 - 5), _pos, maximo, FILEIRAS)


static func _conquista(g, k: int, a: Dictionary, mp: Vector2) -> void:
	var b := conquista_rect(k)
	var tem := PRG.has_ach(g.prof, a)
	var v := PRG.stat(g.prof, str(a.get("stat", "")))
	var meta := maxf(1.0, float(a.get("meta", 1)))
	C.linha(g, b, Vector2.INF, tem, false)
	C.texto(g, "<%s>" % a.get("titulo", ""), Vector2(b.position.x + 12, b.position.y + 16), E.T_CORPO, E.OURO_CLARO if tem else E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44)
	C.texto(g, str(a.get("desc", "")), Vector2(b.position.x + 12, b.position.y + 29), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 40)
	C.barra(g, Rect2(b.position.x + 12, b.position.y + 35, b.size.x - 86, 4), v / meta, E.OURO if tem else E.INFO)
	# liberada pelo painel ADM sem bater a meta: a tela diz
	C.texto(g, "ADM" if tem and v < meta else "%d / %d" % [int(minf(v, meta)), int(meta)], Vector2(b.end.x - 72, b.position.y + 40), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, 62)
	var er := estrela_rect(k)
	var fav: bool = g.favs.has(str(a.get("id", "")))
	var sobre := er.grow(3.0).has_point(mp)
	C.UI.hov(g, er, sobre)
	C.icone(g, "estrela", er.get_center(), 16.0, E.OURO_CLARO if fav else (E.TEXTO if sobre else Color(E.APAGADO, 0.45)))


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	if PERFIL.click_subabas(g, mp):
		return
	for i in range(g.ORDER.size() + 1):
		if heroi_rect(i).has_point(mp):
			var h: String = "" if i == 0 else g.ORDER[i - 1]
			heroi = "" if heroi == h else h
			_pos = 0
			g.sfx.play("click")
			return
	var f := C.segmento_em(filtros_rect(), FILTROS.size(), mp)
	if f >= 0:
		filtro = FILTROS[f]
		_pos = 0
		g.sfx.play("click")
		return
	var l := lista(g)
	for k in range(FILEIRAS * 2):
		var i := _pos * 2 + k
		if i < l.size() and estrela_rect(k).grow(3.0).has_point(mp):
			_favoritar(g, str(l[i].get("id", "")))
			return
	var ts := titulos(g)
	for k in range(TITULOS * 2):
		var i := _pos_titulos * 2 + k
		if i < ts.size() and titulo_rect(k).has_point(mp):
			g.acc_title = ts[i]
			g.accounts.set_title(g.acc_name, ts[i])
			g.UIH.toast(g, TX.t("conquistas.titulo_usado", [ts[i]]) if ts[i] != "" else TX.t("perfil.sem_titulo"), true)
			return


static func _favoritar(g, id: String) -> void:
	var favs: Array = g.favs.duplicate()
	if favs.has(id):
		favs.erase(id)
	else:
		favs.append(id)
	g.favs = favs
	g.accounts.set_favs(g.acc_name, favs)
	g.sfx.play("select" if favs.has(id) else "click")


static func wheel(g, d: int, mp: Vector2) -> void:
	if esq_rect().has_point(mp):
		_pos_titulos = C.rolar(_pos_titulos, d, C.linhas_ate(titulos(g).size(), 2, TITULOS))
	else:
		_pos = C.rolar(_pos, d, C.linhas_ate(lista(g).size(), 2, FILEIRAS))


# ADM: botão direito numa conquista libera ou tira, sem mexer nas estatísticas
static func adm_alternar(g, mp: Vector2) -> bool:
	if not g.is_adm or g.hub_tab != "conquistas":
		return false
	var l := lista(g)
	for k in range(FILEIRAS * 2):
		var i := _pos * 2 + k
		if i >= l.size() or not conquista_rect(k).has_point(mp):
			continue
		var id := str(l[i].get("id", ""))
		var lib: Array = g.accounts.get_unlocked(g.acc_name)
		if lib.has(id):
			lib.erase(id)
		else:
			lib.append(id)
		g.accounts.set_unlocked(g.acc_name, lib)
		g.refresh_profile()
		g.UIH.toast(g, TX.t("conquistas.liberada" if lib.has(id) else "conquistas.removida", [str(l[i].get("titulo", ""))]), true)
		return true
	return false
