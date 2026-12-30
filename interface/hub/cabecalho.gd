extends RefCounted
# CABEÇALHO DO HUB: marca, abas, conta, correio, engrenagem e sair. Igual em todas as abas.

const UI := preload("res://interface/ui.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const NAV := preload("res://nucleo/navegacao_hub.gd")
const CORREIO := preload("res://nucleo/correio.gd")
const GUILD := preload("res://nucleo/guild.gd")
const MARCA := "res://assets/interface/hub/marca-hub.png"
const LINHA_Y := 62.0


# ---------------------------------------------------------------- áreas clicáveis
static func perfil_rect() -> Rect2:
	return Rect2(E.dir() - 302.0, 7.0, 166.0, 50.0)

static func correio_rect() -> Rect2:
	return Rect2(E.dir() - 128.0, 18.0, 28.0, 28.0)

# engrenagem discreta de 28x28, separada do perfil e de sair da conta
static func gear_rect() -> Rect2:
	return Rect2(E.dir() - 91.0, 18.0, 28.0, 28.0)

static func logout_rect() -> Rect2:
	return Rect2(E.dir() - 44.0, 18.0, 44.0, 28.0)

static func adm_rect() -> Rect2:
	return Rect2(E.dir() - 44.0, 45.0, 44.0, 14.0)

static func tab_rect(i: int) -> Rect2:
	# cada aba tem a largura do nome; a sobra vira espaço igual entre elas
	var x := E.esq() + 140.0
	var larguras: Array = NAV.ABAS_VISIVEIS.map(func(id): return C.largura_texto(TX.t("abas." + id), E.T_DESTAQUE))
	var soma := 0.0
	for l in larguras:
		soma += l
	var folga: float = (perfil_rect().position.x - 10.0 - x - soma) / larguras.size()
	for k in range(i):
		x += larguras[k] + folga
	return Rect2(x, 12.0, larguras[i] + folga, 40.0)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	var tela := Rect2(-g.scr_off, g.scr_size)
	g.draw_polygon(PackedVector2Array([tela.position, Vector2(tela.end.x, tela.position.y), Vector2(tela.end.x, LINHA_Y), Vector2(tela.position.x, LINHA_Y)]),
		PackedColorArray([Color(E.NOITE, 0.94), Color(E.NOITE, 0.94), Color(E.NOITE, 0.60), Color(E.NOITE, 0.60)]))
	g.draw_line(Vector2(tela.position.x, LINHA_Y), Vector2(tela.end.x, LINHA_Y), E.LINHA_FRACA, 1.0)
	var marca := MINI.cartao(MARCA, Vector2(120, 44), Vector2(0.5, 0.5))
	if marca != null:
		g.draw_texture_rect(marca, Rect2(E.esq(), 9, 120, 44), false, E.MARFIM)
	for i in range(NAV.ABAS_VISIVEIS.size()):
		_aba(g, i, mp)
	_conta(g, mp)
	C.botao_icone(g, correio_rect(), "correio", mp)
	var novas := CORREIO.nao_lidas(g)
	if novas > 0:
		C.aviso_novo(g, correio_rect().position + Vector2(25, 3), novas)
	C.botao_icone(g, gear_rect(), "engrenagem", mp)
	var lr := logout_rect()
	var sobre := lr.has_point(mp)
	UI.hov(g, lr, sobre)
	C.texto(g, TX.t("cabecalho.sair"), Vector2(lr.position.x, lr.get_center().y + 4), E.T_CORPO, E.OURO_CLARO if sobre else E.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, lr.size.x)
	if g.is_adm:
		var ar := adm_rect()
		C.etiqueta(g, ar, TX.t("cabecalho.adm"), E.OURO_CLARO if ar.has_point(mp) else E.RUIM, 9)


static func _aba(g, i: int, mp: Vector2) -> void:
	var id: String = NAV.ABAS_VISIVEIS[i]
	var r := tab_rect(i)
	var on: bool = g.hub_tab == id
	var sobre := r.has_point(mp)
	UI.hov(g, r, sobre)
	var nome := TX.t("abas." + id)
	C.texto(g, nome, Vector2(r.position.x, r.get_center().y + 5), E.T_DESTAQUE, E.OURO if on else (E.MARFIM if sobre else Color(E.TEXTO, 0.80)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var w := C.largura_texto(nome, E.T_DESTAQUE)
	var cx := r.get_center().x
	if on:
		g.draw_rect(Rect2(cx - w * 0.5, r.end.y - 3, w, 3), E.OURO)
		for d in [-1.0, 1.0]:
			C.losango(g, Vector2(cx + d * (w * 0.5 + 5.0), r.end.y - 1.5), 2.4, E.OURO)
	elif sobre:
		g.draw_rect(Rect2(cx - w * 0.5, r.end.y - 2, w, 2), Color(E.TEXTO, 0.35))


static func _conta(g, mp: Vector2) -> void:
	var r := perfil_rect()
	var sobre := r.has_point(mp)
	UI.hov(g, r, sobre)
	if sobre or g.hub_tab in ["perfil", "conquistas", "config"]:
		C.placa(g, r.grow_individual(4, 0, 2, 0), Color(E.CAMPO_HOVER, 0.7), Color(E.CAMPO_HOVER, 0.4), E.LINHA_FRACA)
	var eq: Dictionary = g.prof.get("equip", {})
	var nv := D.nivel_conta(g)
	UI.avatar_moldura(g, str(eq.get("icone", "")), D.heroi_favorito(g), Rect2(r.position.x, 10, 42, 42), str(eq.get("moldura", "")))
	var nr := Rect2(r.position.x - 5, 42, 20, 13)
	C.placa(g, nr, E.OURO_CLARO, E.OURO, Color.TRANSPARENT, 3.0)
	C.texto(g, str(nv["nivel"]), Vector2(nr.position.x, nr.end.y - 3), E.T_LEGENDA, E.TINTA, HORIZONTAL_ALIGNMENT_CENTER, nr.size.x, null, false)
	# Sessão Supabase, não o estado do multiplayer nem o título ADM.
	var conectado: bool = g.supabase != null and g.supabase.logado_online() and g.supabase.modo == "online" and str(g.supabase.perfil.get("nome", "")).to_lower() == str(g.acc_name).to_lower()
	C.etiqueta(g, Rect2(r.position.x + 16, 42, 32, 13), "ON" if conectado else "OFF", Color("#63d99b") if conectado else E.RUIM, 9)
	var x := r.position.x + 50.0
	var w := r.end.x - x - 2.0
	# o adorno equipado (se houver) diz onde o nome cabe
	var nome_r := Rect2(x, 8, w, 20)
	var tam := E.T_DESTAQUE
	if str(eq.get("adorno", "")) != "":
		nome_r = UI.adorno_atras(g, str(eq["adorno"]), Rect2(x - 4, 6, w + 6, 22))
		tam = E.T_CORPO
	C.texto(g, GUILD.nome(g.acc_guild, g.acc_name), Vector2(nome_r.position.x, nome_r.get_center().y + tam * 0.36 if tam == E.T_CORPO else 23.0), tam, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, nome_r.size.x)
	C.texto(g, ("<%s>" % g.acc_title) if g.acc_title != "" else TX.t("perfil.sem_titulo"), Vector2(x, 35), E.T_LEGENDA, E.OURO if g.acc_title != "" else E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.barra(g, Rect2(x, 39, w, 4), nv["frac"])
	C.texto(g, "%d / %d XP" % [nv["xp"], nv["meta"]], Vector2(x, 54), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w)
