extends RefCounted
# RESGATE DE CÓDIGO: painel solto. A aba que o usa (aba_codigo.gd) passa o retângulo e chama
# draw(g, r, mp) e click(g, r, mp). Cabe em 400 x 220 ou mais. Textos: data/hub_textos.json -> codigo.
# O código é conferido no servidor (nucleo/codigos.gd); aqui só se desenha a resposta.

const COD := preload("res://nucleo/codigos.gd")
const COL := preload("res://nucleo/colecao.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const CAMPOS := preload("res://interface/hub/campos.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")

const PREMIOS_VISIVEIS := 3

static var retorno := {}         # resposta do último resgate (vazio = nada para mostrar)


static func campo_rect(r: Rect2) -> Rect2:
	return Rect2(r.position.x + 20, r.position.y + 92, r.size.x - 184, 34)

static func botao_rect(r: Rect2) -> Rect2:
	return Rect2(r.end.x - 154, r.position.y + 92, 134, 34)


# ---------------------------------------------------------------- desenho
static func draw(g, r: Rect2, mp: Vector2) -> void:
	C.painel(g, r)
	C.icone(g, "presente", r.position + Vector2(33, 34), 24.0)
	C.nobre(g, TX.t("codigo.titulo"), r.position + Vector2(54, 41), E.T_TITULO - 2)
	C.paragrafo(g, TX.t("codigo.info"), r.position + Vector2(20, 54), r.size.x - 40, E.T_CORPO, E.APAGADO, 2)
	C.campo(g, campo_rect(r), CAMPOS.foco_em(g) == "codigo", "presente")
	CAMPOS.mostrar(g, "codigo", campo_rect(r)).editable = not COD.ocupado
	C.botao(g, botao_rect(r), TX.t("codigo.resgatando" if COD.ocupado else "codigo.resgatar"), mp, "principal",
		not COD.ocupado and CAMPOS.texto(g, "codigo") != "", E.T_DESTAQUE)
	var baixo := Rect2(r.position.x + 20, campo_rect(r).end.y + 12, r.size.x - 40, r.end.y - campo_rect(r).end.y - 24)
	if COD.ocupado:
		C.carregando(g, Rect2(baixo.position, Vector2(baixo.size.x, 30)))
	elif retorno.get("ok", false):
		_sucesso(g, baixo)
	elif not retorno.is_empty():
		C.paragrafo(g, mensagem(retorno), baixo.position, baixo.size.x, E.T_CORPO, E.RUIM, 3)


static func _sucesso(g, r: Rect2) -> void:
	var lista := premios(retorno["recompensa"])
	C.icone(g, "check", r.position + Vector2(7, 7), 14.0, E.BOM)
	C.texto(g, TX.t("codigo.recebeu"), r.position + Vector2(20, 12), E.T_CORPO, E.BOM)
	var recado := mensagem_presente(retorno["recompensa"])
	if recado != "":
		C.paragrafo(g, recado, r.position + Vector2(20, 16), r.size.x - 20, E.T_CORPO, E.OURO_CLARO, 2)
		r = Rect2(r.position + Vector2(0, 30), r.size - Vector2(0, 30))
	var w := (r.size.x - (PREMIOS_VISIVEIS - 1) * 10.0) / PREMIOS_VISIVEIS
	for i in range(mini(lista.size(), PREMIOS_VISIVEIS)):
		var q := Rect2(r.position.x + i * (w + 10.0), r.position.y + 20, w, r.size.y - 20)
		var p: Dictionary = lista[i]
		# com mais prêmios do que lugares, o último lugar diz quantos faltam
		if i == PREMIOS_VISIVEIS - 1 and lista.size() > PREMIOS_VISIVEIS:
			p = {"nome": TX.t("codigo.e_mais", [lista.size() - i]), "arte": "", "cor": E.OURO, "icone": "mais", "inteira": false}
		C.placa(g, q, E.CAMPO, E.CAMPO, Color(p["cor"], 0.7), 5.0)
		var arte := Rect2(q.position + Vector2(1, 1), Vector2(q.size.x - 2, q.size.y - 20))
		var tex: Texture2D = null
		if p["arte"] != "":
			tex = MINI.inteira(str(p["arte"])) if p["inteira"] else MINI.cartao(str(p["arte"]), arte.size, Vector2(0.5, 0.3))
		if tex != null:
			if p["inteira"]:      # moldura, título e adorno são peças recortadas: aparecem sem corte
				var t := tex.get_size() * minf(arte.size.x / tex.get_width(), arte.size.y / tex.get_height())
				arte = Rect2(arte.get_center() - t * 0.5, t)
			g.draw_texture_rect(tex, arte, false)
		else:
			C.icone(g, str(p["icone"]), arte.get_center(), 22.0, p["cor"])
		C.texto(g, str(p["nome"]), Vector2(q.position.x + 4, q.end.y - 6), E.T_CORPO - 1, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, q.size.x - 8)


## Recado do presente: o que o adm escreveu no lote, ou o recado padrão quando o lote não traz um.
static func mensagem_presente(rec: Dictionary) -> String:
	var m := str(rec.get("mensagem", "")).strip_edges()
	return m if m != "" else TX.t("codigo.presente_padrao")


## Texto do erro. O bloqueio conta o tempo na tela.
static func mensagem(r: Dictionary) -> String:
	if r["motivo"] == "bloqueado":
		var s := maxi(0, ceili((int(r.get("ate", 0)) - Time.get_ticks_msec()) / 1000.0))
		if s == 0:
			return TX.t("codigo.liberado")
		var espera := "%d s" % s if s < 60 else ("%d min" % ceili(s / 60.0) if s < 3600 else "%d h" % ceili(s / 3600.0))
		return TX.t("codigo.bloqueado", [espera])
	return TX.t("codigo.erros." + str(r["motivo"]))


## O que veio no prêmio: [{nome, arte, cor, icone, inteira}], com os nomes que o jogo já usa.
static func premios(rec: Dictionary) -> Array:
	var out: Array = []
	if int(rec.get("ouro", 0)) > 0:
		out.append({"nome": TX.t("loja.preco", [D.milhar(int(rec["ouro"]))]), "arte": "", "cor": E.PRATA, "icone": "moeda", "inteira": false})
	for id in rec.get("colecao", []):
		var it := {}
		for fonte in [COL.item_alpha(id), COL.item_beta(id), COL.item_exclusivo(id), COL.item(id)]:
			if it.is_empty():
				it = fonte
		out.append({"nome": str(it.get("nome", id)), "arte": str(it.get("arte", "")), "cor": COL.cor_raridade(str(it.get("raridade", "comum"))),
			"icone": "titulos" if it.get("tipo", "") == "titulo" else "presente", "inteira": it.get("tipo", "") in ["titulo", "moldura", "adorno"]})
	for it in D.json("loja.json").get("itens", []):
		if it["id"] in rec.get("mercado", []):
			out.append({"nome": str(it["nome"]), "arte": "", "cor": Color(it["cor"][0], it["cor"][1], it["cor"][2]).lightened(0.2), "icone": "mercado", "inteira": false})
	return out


# ---------------------------------------------------------------- entrada
static func click(g, r: Rect2, mp: Vector2) -> bool:
	if not botao_rect(r).has_point(mp):
		return r.has_point(mp)
	resgatar(g)
	return true


# também chamado pelo Enter no campo (interface/hub/campos.gd)
static func resgatar(g) -> void:
	if COD.ocupado or CAMPOS.texto(g, "codigo") == "":
		return
	retorno = {}
	var r: Dictionary = await COD.resgatar(g, CAMPOS.texto(g, "codigo"))
	if r["motivo"] == "" and not r["ok"]:
		return
	retorno = r
	if r["ok"]:
		CAMPOS.limpar(g, "codigo")
	g.sfx.play("lockin" if r["ok"] else "block", -5.0)
	g.queue_redraw()
