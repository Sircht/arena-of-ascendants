extends RefCounted
# A CONTA das skills e das cartas: o número que o jogador lê sai daqui, do mesmo dado que o combate usa.
# - texto(): troca {campo} da descrição (data/balance.json) pelo número de verdade.
# - total_dano(), recarga(): o valor final já com as cartas; as partes_* dizem de onde veio cada %.
# - comparar(): o que uma carta muda no SEU herói (antes -> depois), mostrado ao segurar CTRL.
# Só lê e escreve texto. A regra continua em combate/combate.gd e nucleo/cartas.gd.

const CARTAS := preload("res://nucleo/cartas.gd")
const IDIOMA := preload("res://interface/idioma.gd")
const TECLAS := ["b", "q", "e", "r"]
const PX_POR_M := 24.0

static var forcar_detalhe := false   # prints e testes ligam aqui, sem precisar do teclado
static var _re_campo: RegEx = null


# o jogador está segurando CTRL para ver a conta?
static func detalhe() -> bool:
	return forcar_detalhe or Input.is_key_pressed(KEY_CTRL)


# 5 -> "5", 0.45 -> "0,45" (ponto no inglês)
static func num(v: float) -> String:
	var s := "%.2f" % v
	s = s.rstrip("0").rstrip(".")
	if s == "-0" or s == "":
		s = "0"
	return s.replace(".", ",") if IDIOMA.atual == "pt" else s


static func pct(v: float) -> String:
	return num(snappedf(v * 100.0, 0.1)) + "%"


# ---------------------------------------------------------------- cartas que mudam o número
# valor somado do efeito `k`: cartas do lutador + evento da rodada (igual a main.gd modv)
static func _soma(g, mods: Dictionary, k: String) -> float:
	var evento: Dictionary = g.ev_mods if "ev_mods" in g and g.mode == "ffa" else {}
	return float(mods.get(k, 0.0)) + float(evento.get(k, 0.0))


static func mods_de_quem(m) -> Dictionary:
	return m.mods if m != null and "mods" in m else {}


# multiplicador fixo do dano da skill (o que depende da vida do alvo ou da sorte fica fora)
static func mult_dano(g, mods: Dictionary, tecla: String) -> float:
	var k := 1.0 + _soma(g, mods, "dano")
	if tecla in TECLAS:
		k *= maxf(0.1, 1.0 + _soma(g, mods, "dano_" + tecla))
	return k


# de onde vem o bônus de dano: ["+12% Lâmina Afiada", ...]
static func partes_dano(g, m, tecla: String) -> Array:
	return _partes(g, m, ["dano", "dano_" + tecla])


static func _chave_recarga(tecla: String) -> String:
	return "recarga_dash" if tecla == "s" else "recarga_" + tecla


# velocidade com que a recarga anda (1 = normal), igual a main.gd upd
static func pressa(g, mods: Dictionary, tecla: String) -> float:
	return maxf(0.05, 1.0 + _soma(g, mods, "recarga") + _soma(g, mods, _chave_recarga(tecla)))


static func partes_recarga(g, m, tecla: String) -> Array:
	return _partes(g, m, ["recarga", _chave_recarga(tecla)])


static func _partes(g, m, chaves: Array) -> Array:
	var out: Array = []
	if mods_de_quem(m).is_empty() and not ("ev_mods" in g and not g.ev_mods.is_empty()):
		return out
	for k in chaves:
		for f in CARTAS.fontes(g, m, k):
			out.append("%s%s %s" % ["+" if float(f[1]) >= 0.0 else "", pct(float(f[1])), IDIOMA.t(str(f[0]))])
	return out


# cartas que só valem em certa hora: ["Chance de crítico (1,8x) +15%", ...]
static func bonus_condicional(g, m, S: Dictionary) -> Array:
	var ef := {}
	for k in ["critico", "executar", "furia", "cacador", "vinganca"]:
		if absf(_soma(g, mods_de_quem(m), k)) > 0.0001:
			ef[k] = _soma(g, mods_de_quem(m), k)
	if S.has("velocidade") and absf(_soma(g, mods_de_quem(m), "alcance")) > 0.0001:
		ef["alcance"] = _soma(g, mods_de_quem(m), "alcance")
	return CARTAS.linhas(g, ef).map(func(l): return "%s %s" % [l["v"], IDIOMA.t(str(l["r"]))])


# ---------------------------------------------------------------- dano
static func escala(H: Dictionary, S: Dictionary) -> float:
	return float(S.get("escala_forca", 0.0)) * float(H.get("forca", 0.0)) + float(S.get("escala_magia", 0.0)) * float(H.get("poder_magico", 0.0))


# dano base da skill (sem escala). Aion em forma de Ponteiro usa os campos dele.
static func base_dano(cls: String, idx: int, S: Dictionary, forma: int = 0) -> float:
	var base := float(S.get("dano", 0.0))
	if cls == "aion" and forma == 1 and idx == 2:
		base = float(S.get("dano_tick_ponteiro", 0.0))
	if cls == "aion" and forma == 1 and idx == 3:
		base = float(S.get("dano_lanca_ponteiro", 0.0))
	if base <= 0.0 and S.has("tiro"):
		base = float(S["tiro"].get("dano", 0.0))
	if base <= 0.0:
		base = float(S.get("dano_por_segundo", 0.0))
	return base


# ---------------------------------------------------------------- descrição com número de verdade
# {campo} valor · {campo:%} porcentagem · {campo:+%} quanto passa de 1 (1.5 vira +50%) · {campo:m} metros
# {campo:dano} dano final (escala + cartas) · {campo:extra} dano somado ao golpe (só cartas)
static func texto(g, cls: String, tecla: String, S: Dictionary, txt: String, m = null) -> String:
	if not "{" in txt:
		return txt
	if _re_campo == null:
		_re_campo = RegEx.create_from_string("\\{([a-z_]+)(?::([^}]+))?\\}")
	var H: Dictionary = g.BAL.get(cls, {})
	var out := ""
	var pos := 0
	for r in _re_campo.search_all(txt):
		out += txt.substr(pos, r.get_start() - pos)
		pos = r.get_end()
		var v := float(S.get(r.get_string(1), 0.0))
		match r.get_string(2):
			"%": out += pct(v)
			"+%": out += "+" + pct(v - 1.0)
			"m": out += num(snappedf(v / PX_POR_M, 0.1)) + " m"
			"dano": out += str(roundi((v + escala(H, S)) * mult_dano(g, mods_de_quem(m), tecla)))
			"extra": out += str(roundi(v * mult_dano(g, mods_de_quem(m), tecla)))
			_: out += num(v)
	return out + txt.substr(pos)


# descrição pronta para a tela: traduz o modelo e depois põe os números
static func descricao(g, cls: String, tecla: String, S: Dictionary, chave: String = "desc", m = null) -> String:
	return texto(g, cls, tecla, S, IDIOMA.t(str(S.get(chave, S.get("desc", "")))), m)


# ---------------------------------------------------------------- carta: antes e depois no seu herói
# [{r: "Q · Golpe", a: "180", d: "202", bom: true}, ...]. Não conta combo secreto novo, para não estragar a surpresa.
static func comparar(g, me, c: Dictionary) -> Array:
	var out: Array = []
	var cls := str(me.cls)
	var H: Dictionary = g.BAL.get(cls, {})
	var antes := mods_de_quem(me)
	var depois := CARTAS.mods_de(g, me.cards + [str(c.get("id", ""))], cls, CARTAS.combos_ativos(g, me.cards))
	var teclas_txt := {"b": IDIOMA.t("Básico"), "q": "Q", "e": "E", "r": IDIOMA.t("Ult"), "s": "Dash"}
	var forma := int(me.aion_forma) if "aion_forma" in me else 0
	for i in range(TECLAS.size()):
		var k: String = TECLAS[i]
		var S: Dictionary = H.get("skills", {}).get(k, {})
		if _soma(g, depois, "trava_" + k) > 0.0:
			if _soma(g, antes, "trava_" + k) <= 0.0:
				out.append({"r": teclas_txt[k], "a": "", "d": IDIOMA.t("travado"), "bom": false})
			continue
		var base := base_dano(cls, i, S, forma)
		if base <= 0.0:
			continue
		base += escala(H, S)
		_linha(out, IDIOMA.t("Dano") + " · " + str(teclas_txt[k]), base * mult_dano(g, antes, k), base * mult_dano(g, depois, k), "", true)
	for k in ["b", "q", "e", "s"]:
		var rec := float(H.get("skills", {}).get(k, {}).get("recarga", 0.0))
		if rec > 0.0 and _soma(g, depois, "trava_" + k) <= 0.0:
			_linha(out, IDIOMA.t("Recarga") + " · " + str(teclas_txt[k]), rec / pressa(g, antes, k), rec / pressa(g, depois, k), "s", false)
	var vida: float = g.vida_base(cls) if g.CLS.has(cls) else float(H.get("vida", 0.0))
	_linha(out, IDIOMA.t("Vida máxima"), vida * maxf(0.25, 1.0 + float(antes.get("vida", 0.0))), vida * maxf(0.25, 1.0 + float(depois.get("vida", 0.0))), "", true)
	for par in [["resistencia", "Dano recebido"], ["tenacidade", "Controle em você"]]:
		_linha(out, IDIOMA.t(par[1]), CARTAS.fator_menos(_soma(g, antes, par[0])), CARTAS.fator_menos(_soma(g, depois, par[0])), "%", false)
	_linha(out, IDIOMA.t("Corte de cura"), CARTAS.corte_de_cura(g, _soma(g, antes, "ferida")), CARTAS.corte_de_cura(g, _soma(g, depois, "ferida")), "%", true)
	# o resto das cartas: soma simples do efeito
	var ja := ["dano", "vida", "recarga", "recarga_dash", "resistencia", "tenacidade", "ferida"]
	for k in TECLAS:
		ja.append_array(["dano_" + k, "recarga_" + k, "trava_" + k])
	for k in depois:
		if k in ja:
			continue
		var info: Dictionary = g.CARD_INFO.get(k, {})
		var tipo := str(info.get("tipo", "%"))
		if tipo == "x":
			if _soma(g, antes, k) <= 0.0:
				out.append({"r": IDIOMA.t(str(info.get("rotulo", k))), "a": "", "d": "", "bom": true})
			continue
		_linha(out, IDIOMA.t(str(info.get("rotulo", k))), _soma(g, antes, k), _soma(g, depois, k), {"%": "%", "s": "s"}.get(tipo, ""), true)
	return out


static func _linha(out: Array, rotulo: String, a: float, d: float, tipo: String, maior_melhor: bool) -> void:
	if absf(a - d) < 0.0001:
		return
	var f := func(v: float) -> String:
		if tipo == "%":
			return "%d%%" % roundi(v * 100.0) if absf(v) >= 0.1 else pct(v)
		if tipo == "s":
			return num(snappedf(v, 0.01 if absf(v) < 2.0 else 0.1)) + " s"
		return num(v) if absf(v) < 30.0 else str(roundi(v))
	out.append({"r": rotulo, "a": f.call(a), "d": f.call(d), "bom": (d > a) == maior_melhor})
