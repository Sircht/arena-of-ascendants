extends RefCounted
# Idiomas do jogo: português (padrão) e inglês.
#
# COMO FUNCIONA
# O texto continua escrito em português no código e nos JSON. Na hora de DESENHAR,
# UI.text / UI.title / botões / balões passam o texto por IDIOMA.t(), que troca pelo
# inglês usando data/idioma_en.json. A lógica do jogo nunca vê o texto traduzido.
#
# ONDE MUDAR
# - Traduzir um texto novo: adicione "texto em português": "English text" em data/idioma_en.json.
# - Texto com números ou nomes no meio: escreva a chave com %d (número), %.1f (decimal) ou
#   %s (texto), igual ao código. Ex.: "Nível %d": "Level %d". Os valores entram na mesma ordem.
#   O que cai num %s também é traduzido (ex.: nome de item dentro de uma frase).
# - Pedaço que começa frases montadas com +: chave terminando em espaço, ex. "Novo título: ".
# - O idioma escolhido fica em settings["idioma"] (salvo com as outras configurações).

const ARQ := "res://data/idioma_en.json"
const IDIOMAS := ["pt", "en"]
const SEPARADORES := ["\n", "   |   ", "  |  ", "   ·   ", "  ·  ", " · ", " — ", "  ", ", ", ": "]

static var atual := "pt"
static var _exato := {}        # "Texto": "Text"
static var _maius := {}        # "TEXTO": "TEXT" (para textos que o jogo põe em maiúsculas)
static var _modelos := []      # [RegEx, tradução, pedaço fixo mais longo]
static var _prefixos := []     # [["Novo título: ", "New title: "], ...] do maior para o menor
static var _cache := {}
static var _carregado := false
static var _tr_godot: Translation = null
static var erros := []         # problemas achados ao carregar (o teste confere)
static var anotar_faltando := false   # ferramentas/conferir_traducao.gd liga para listar o que ficou em português
static var faltando := {}


# troca o idioma ("pt" ou "en"). Chamado por interface/ui_pause.gd (apply) e pelas bandeiras do login.
static func definir(lang: String) -> void:
	if not lang in IDIOMAS:
		lang = "pt"
	carregar()
	atual = lang
	_cache.clear()
	TranslationServer.set_locale(lang)


# texto traduzido para o idioma atual (em português devolve igual)
static func t(s: String) -> String:
	if atual == "pt" or s == "":
		return s
	if _cache.has(s):
		return _cache[s]
	var r := _traduzir(s, 0)
	if anotar_faltando and r == s:
		faltando[s] = true
	if _cache.size() > 6000:
		_cache.clear()   # textos com números mudando (tempo, vida) não enchem a memória
	_cache[s] = r
	return r


# true se o texto tem tradução (mesmo que igual, ex.: "Combo")
static func tem_traducao(s: String) -> bool:
	carregar()
	var lang := atual
	atual = "en"
	var ok := _exato.has(s) or _maius.has(s) or _traduzir(s, 0) != s
	atual = lang
	return ok


# lê data/idioma_en.json (uma vez)
static func carregar() -> void:
	if _carregado:
		return
	_carregado = true
	erros.clear()
	var txt := FileAccess.get_file_as_string(ARQ)
	var j := JSON.new()
	if txt == "" or j.parse(txt) != OK or typeof(j.data) != TYPE_DICTIONARY:
		erros.append("%s não abriu (linha %d: %s)" % [ARQ, j.get_error_line(), j.get_error_message()])
		return
	var textos = j.data.get("textos", {})
	if typeof(textos) != TYPE_DICTIONARY:
		erros.append("%s: falta o bloco \"textos\"" % ARQ)
		return
	_tr_godot = Translation.new()
	_tr_godot.locale = "en"
	for k in textos:
		var pt := str(k)
		var en := str(textos[k])
		if pt.begins_with("_"):
			continue   # comentário
		if _tem_marcador(pt):
			_add_modelo(pt, en)
			continue
		_exato[pt] = en
		var up := pt.to_upper()
		if up != pt and not _maius.has(up):
			_maius[up] = en.to_upper()
		if pt.ends_with(" ") or pt.ends_with(":"):
			_prefixos.append([pt, en])
		_tr_godot.add_message(pt, en)   # caixas de texto nativas (placeholder) usam isto
	_prefixos.sort_custom(func(a, b): return a[0].length() > b[0].length())
	_modelos.sort_custom(func(a, b): return a[2].length() > b[2].length())
	TranslationServer.add_translation(_tr_godot)


# ---------------------------------------------------------------- por dentro

static var _re_marcador: RegEx = null

static func _marcador() -> RegEx:
	if _re_marcador == null:
		_re_marcador = RegEx.create_from_string("%(%|[+]?0?\\d*(?:\\.\\d+)?[dfs])")
	return _re_marcador


static var _rn1: RegEx = null
static var _rn2: RegEx = null

static func _re_num() -> RegEx:
	if _rn1 == null:
		_rn1 = RegEx.create_from_string("^((?:[✓★✦◆]\\s*)?[^\\s]*\\d[^\\s]*:?\\s+)(.+)$")
	return _rn1


static func _re_num_fim() -> RegEx:
	if _rn2 == null:
		_rn2 = RegEx.create_from_string("^(.+?)(:?\\s+[^\\s]*\\d[^\\s]*)$")
	return _rn2


static func _tem_marcador(s: String) -> bool:
	for m in _marcador().search_all(s):
		if m.get_string(1) != "%":
			return true
	return false


# "Nível %d de %s" -> RegEx ^Nível ([+-]?\d+...) de (.+?)$
static func _add_modelo(pt: String, en: String) -> void:
	var re_txt := "^"
	var fixo := ""
	var maior := ""
	var pos := 0
	var n_pt := 0
	var textos: Array = []   # quais grupos são %s (texto)
	for m in _marcador().search_all(pt):
		var lit := pt.substr(pos, m.get_start() - pos)
		fixo += lit
		if lit.length() > maior.length():
			maior = lit
		re_txt += _escapar(lit)
		var tipo := m.get_string(1)
		if tipo == "%":
			re_txt += "%"
			fixo += "%"
		elif tipo.ends_with("s"):
			re_txt += "(.+?)"
			n_pt += 1
			textos.append(n_pt)
		else:
			re_txt += "([+-]?\\d+(?:[.,]\\d+)?)"
			n_pt += 1
		pos = m.get_end()
	var fim := pt.substr(pos)
	if fim.length() > maior.length():
		maior = fim
	re_txt += _escapar(fim) + "$"
	var n_en := 0
	for m in _marcador().search_all(en):
		if m.get_string(1) != "%":
			n_en += 1
	if n_en != n_pt:
		erros.append("\"%s\": a tradução tem %d marcadores, o original tem %d" % [pt, n_en, n_pt])
		return
	var re := RegEx.create_from_string(re_txt)
	if not re.is_valid():
		erros.append("\"%s\": não virou RegEx" % pt)
		return
	_modelos.append([re, en, maior, textos, pt])


static func _escapar(s: String) -> String:
	var out := ""
	for ch in s:
		if ch in "\\^$.|?*+()[]{}":
			out += "\\"
		out += ch
	return out


static func _traduzir(s: String, fundo: int) -> String:
	if fundo > 6:
		return s
	if _exato.has(s):
		return _exato[s]
	if _maius.has(s):
		return _maius[s]
	# espaços em volta: traduz o miolo e devolve os espaços
	var miolo := s.strip_edges()
	if miolo != s and miolo != "":
		var a := s.find(miolo)
		var m := _traduzir(miolo, fundo + 1)
		if m != miolo:
			return s.substr(0, a) + m + s.substr(a + miolo.length())
	# entre aspas: traduz o que está dentro
	for q in [["“", "”"], ["\"", "\""], ["<", ">"], ["(", ")"]]:
		if s.length() > 2 and s.begins_with(q[0]) and s.ends_with(q[1]):
			var dentro := s.substr(1, s.length() - 2)
			var td := _traduzir(dentro, fundo + 1)
			if td != dentro:
				return q[0] + td + q[1]
	# Tenta o modelo genérico “X de Y” só depois de separar valores e rótulos.
	# Assim “2: +5% Roubo de vida” usa a tradução completa de “Roubo de vida”.
	var generico: RegExMatch = null
	var formato := ""
	# modelos com números e nomes
	for md in _modelos:
		if md[2] != "" and not (md[2] in s):
			continue
		var r: RegExMatch = md[0].search(s)
		if r != null and _pedacos_ok(r, md[3]):
			if md[4] == "%s de %s":
				formato = md[1]
				generico = r
				continue
			return _preencher(md[1], r, fundo)
	# frases montadas: "Novo título: " + nome
	for p in _prefixos:
		if s.begins_with(p[0]) and s.length() > p[0].length():
			return p[1] + _traduzir(s.substr(p[0].length()), fundo + 1)
	# frases juntadas com separadores: traduz cada pedaço
	for sep in SEPARADORES:
		if sep in s:
			var partes := s.split(sep)
			var mudou := false
			for i in partes.size():
				var tp := _traduzir(partes[i], fundo + 1)
				if tp != partes[i]:
					partes[i] = tp
					mudou = true
			if mudou:
				return sep.join(partes)
	# número na frente ou no fim ("+10% Dano", "✓ 2: ...", "Vida 120"): traduz o resto
	var rn := _re_num().search(s)
	if rn != null:
		var resto := _traduzir(rn.get_string(2), fundo + 1)
		if resto != rn.get_string(2):
			return rn.get_string(1) + resto
	rn = _re_num_fim().search(s)
	if rn != null:
		var antes := _traduzir(rn.get_string(1), fundo + 1)
		if antes != rn.get_string(1):
			return antes + rn.get_string(2)
	if generico != null:
		return _preencher(formato, generico, fundo)
	return s


# um %s não pode engolir frases juntadas ("15 m · área de 5 m" não é "%s de %s")
static func _pedacos_ok(r: RegExMatch, textos: Array) -> bool:
	for i in textos:
		var v := r.get_string(i)
		for sep in ["\n", " · ", " | ", "  "]:
			if sep in v:
				return false
	return true


static func _preencher(en: String, r: RegExMatch, fundo: int) -> String:
	var out := ""
	var pos := 0
	var i := 1
	for m in _marcador().search_all(en):
		out += en.substr(pos, m.get_start() - pos)
		var tipo := m.get_string(1)
		if tipo == "%":
			out += "%"
		else:
			var v := r.get_string(i)
			out += _traduzir(v, fundo + 1) if tipo.ends_with("s") else v
			i += 1
		pos = m.get_end()
	return out + en.substr(pos)
