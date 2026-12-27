extends RefCounted
# LISTA DE CONFIGURAÇÕES: a mesma lista aparece na aba Configurações do hub (interface/hub/aba_config.gd),
# no menu do ESC (interface/ui_pause.gd) e, com as linhas do Dojo, na aba que o ESC abre no Dojo.
# Cada grupo é uma aba na faixa da esquerda; a de admin só aparece para quem tem cargo.
#
# Quer mudar as abas, o que aparece, a ordem, o padrão ou o limite? data/configuracoes.json.
# Quer mudar o texto? data/hub_textos.json, bloco "config".
# Aqui fica só o que cada linha FAZ (valor, mudar) e como ela é desenhada. Tudo vale na hora e fica
# salvo neste PC (ui_pause.gd save_settings).

const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const IDIOMA := preload("res://interface/idioma.gd")
const GRAFICOS := preload("res://nucleo/graficos.gd")
const ARQ := "res://data/configuracoes.json"

const FAIXA := 142.0           # largura da faixa de abas
const ABA := 38.0              # altura de cada aba
const VAO_FAIXA := 24.0        # espaço entre a faixa e as linhas
const LINHA := 38.0            # altura de cada linha no Dojo e no minimapa
const LINHA_ABA := 44.0        # altura de cada linha dentro de uma aba
const TITULO := 42.0           # altura do nome da aba, em cima das linhas
const AVISO := 58.0            # espaço da explicação embaixo das linhas de admin
const CONTROLE_ABA := 220.0    # largura do controle dentro de uma aba
const CONTROLE := 156.0        # largura do controle deslizante, do seletor e do botão
const ROTULO_MIN := 122.0      # espaço do nome da linha, menos nas que têm "largura" própria nos dados
const NUMERO := 50.0           # espaço do "85%"

static var _dados := {}
static var aba := "jogo"              # aba aberta, a mesma no hub e no menu do ESC
static var _trilho := Rect2()         # trilho do deslizante que foi pego


# ---------------------------------------------------------------- dados
static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		_dados = d if d is Dictionary else {}
	return _dados


static func padroes() -> Dictionary:
	return dados()["padroes"]


static func info(id: String) -> Dictionary:
	return dados()["linhas"].get(id, {})


## Menor valor, maior valor e o valor que aparece como 100%.
static func limites(id: String) -> Array:
	var i := info(id)
	return [float(i.get("min", 0.0)), float(i.get("max", 1.0)), float(i.get("cem", 1.0))]


# ---------------------------------------------------------------- abas
## Abas que esta conta vê. admin = a conta tem cargo (main.gd, admin_tem_cargo).
static func abas(admin := false) -> Array:
	return dados()["grupos"].filter(func(grupo): return admin or not grupo.get("so_admin", false))


## Grupo da aba aberta. Quem perdeu o cargo com a aba de admin aberta volta para a primeira.
static func aberta(admin := false) -> Dictionary:
	var lista := abas(admin)
	for grupo in lista:
		if grupo["id"] == aba:
			return grupo
	return lista[0]


## Aba onde a linha mora ("" = nenhuma).
static func aba_de(id: String) -> String:
	for grupo in dados()["grupos"]:
		if id in grupo["linhas"]:
			return grupo["id"]
	return ""


static func aba_rect(origem: Vector2, i: int) -> Rect2:
	return Rect2(origem.x, origem.y + i * (ABA + 4.0), FAIXA, ABA)


## Clique na faixa de abas: true se caiu em uma.
static func click_abas(g, origem: Vector2, mp: Vector2) -> bool:
	var lista := abas(g.admin_tem_cargo())
	for i in range(lista.size()):
		if aba_rect(origem, i).has_point(mp):
			aba = lista[i]["id"]
			g.sfx.play("click", -4.0)
			return true
	return false


# ---------------------------------------------------------------- onde fica cada linha
## Altura que serve para a aba mais cheia: o painel não muda de tamanho ao trocar de aba.
static func altura(admin := false) -> float:
	var maior := 0.0
	for grupo in abas(admin):
		maior = maxf(maior, TITULO + grupo["linhas"].size() * LINHA_ABA + (AVISO if grupo.get("so_admin", false) else 0.0))
	return maior


static func _conteudo(origem: Vector2, largura: float) -> Rect2:
	return Rect2(origem.x + FAIXA + VAO_FAIXA, origem.y, largura - FAIXA - VAO_FAIXA, 0.0)


## Linhas da aba aberta, com o canto da faixa em `origem`: [{id, tipo, r (linha inteira), c (controle)}].
static func linhas(origem: Vector2, largura: float, admin := false) -> Array:
	var out: Array = []
	var q := _conteudo(origem, largura)
	for id in aberta(admin)["linhas"]:
		out.append(_linha(id, Rect2(q.position.x, q.position.y + TITULO + out.size() * LINHA_ABA, q.size.x, LINHA_ABA), CONTROLE_ABA))
	return out


## Lista de uma coluna só: "dojo" ou "minimapa".
static func linhas_de(chave: String, r: Rect2) -> Array:
	var out: Array = []
	for id in dados()[chave]:
		out.append(_linha(id, Rect2(r.position.x, r.position.y + out.size() * LINHA, r.size.x, LINHA)))
	return out


static func _linha(id: String, r: Rect2, controle := CONTROLE) -> Dictionary:
	var tipo := str(info(id).get("tipo", ""))
	var larg := float(info(id).get("largura", minf(controle, r.size.x - ROTULO_MIN)))
	var c := Rect2(r.end.x - larg, r.get_center().y - 14.0, larg, 28.0)
	if tipo == "liga":
		c = Rect2(r.end.x - 46.0, r.get_center().y - 11.0, 46.0, 22.0)
	return {"id": id, "tipo": tipo, "r": r, "c": c}


static func trilho_de(l: Dictionary) -> Rect2:
	var c: Rect2 = l["c"]
	return Rect2(c.position.x + 6.0, c.get_center().y - 2.0, c.size.x - 6.0 - NUMERO, 4.0)


static func trilho(id: String, origem: Vector2, largura: float) -> Rect2:
	for l in linhas(origem, largura):
		if l["id"] == id and l["tipo"] == "porcento":
			return trilho_de(l)
	return Rect2()


# ---------------------------------------------------------------- o que cada linha faz
## Valor atual: número (porcento), true/false (liga) ou o nome da opção escolhida (opcoes).
static func valor(g, id: String) -> Variant:
	match id:
		"zoom": return g.view_zoom_target
		"admin_conta": return g.acc_name
		"admin_cargo": return TX.t("config.admin." + g.admin_cargo_atual()) if g.admin_tem_cargo() else ""
		"admin_rede": return TX.t("config.admin." + ("online" if g.admin_online() else "offline"))
		"idioma": return IDIOMA.atual
		"dojo_ult": return g.dojo_ult_cheia
		"dojo_cd": return g.tr_nocd
		"dojo_vida": return g.tr_god
		"dojo_inimigo": return g.dojo_inimigo_modo
		"dojo_agressividade", "dojo_limiar_recuo", "dojo_valor_buff": return g.DOJO.controle_bot(g, id.trim_prefix("dojo_"))
	if GRAFICOS.e_opcao(id):
		return GRAFICOS.valor(g.settings, id)
	return g.settings.get(id, padroes().get(id))


static func mudar(g, id: String, novo: Variant) -> void:
	match id:
		"zoom":
			g.view_zoom_target = float(novo)
		"dojo_ult", "dojo_cd", "dojo_vida", "dojo_inimigo", "dojo_agressividade", "dojo_limiar_recuo", "dojo_valor_buff":
			g.dojo_acao(id.trim_prefix("dojo_"), novo)
			return
		"compartilhar":
			g.settings[id] = novo
			g.TEL.set_enabled(g, novo)
		_:
			if GRAFICOS.e_opcao(id):
				GRAFICOS.mudar(g.settings, id, novo)
			elif id == "qualidade" and novo == "manual":
				GRAFICOS.virar_manual(g.settings)
			else:
				g.settings[id] = novo
	if g.UIPA.CANAIS.has(id):
		g.UIPA.aplicar_volume(g, id)
	elif GRAFICOS.e_opcao(id) or id in ["qualidade", "tela_cheia", "vsync", "limite_fps", "idioma"]:
		g.UIPA.apply(g)
	if id == "idioma":
		g.update_pass_hint()


## O botão do console abre o console ou, no lobby sem internet na conta, leva para o login.
static func _console_ativo(g) -> bool:
	return g.admin_pode_abrir() or (g.state == "hub" and not g.admin_online())


## Por que o console abre ou não abre, em uma frase.
static func aviso_admin(g) -> String:
	if not g.admin_online():
		return "recusada" if g.supabase != null and g.supabase.senha_recusada else "sem_rede"
	return "pronto" if g.admin_pode_abrir() else "desligado"


static func porcento(g, id: String) -> int:
	return roundi(float(valor(g, id)) / limites(id)[2] * 100.0)


static func fracao(g, id: String) -> float:
	var lim := limites(id)
	return clampf(inverse_lerp(lim[0], lim[1], float(valor(g, id))), 0.0, 1.0)


# ---------------------------------------------------------------- mouse
## Clique numa das linhas. Devolve o id ("" = clicou fora). Botão não faz nada aqui: quem chamou decide.
static func click(g, lista: Array, mp: Vector2) -> String:
	for l in lista:
		var c: Rect2 = l["c"]
		match l["tipo"]:
			"porcento":
				if trilho_de(l).grow_individual(8, 12, 8, 12).has_point(mp):
					g.slider_ativo = l["id"]
					_trilho = trilho_de(l)
					arrastar(g, mp)
					return l["id"]
			"liga":
				if l["r"].has_point(mp):
					mudar(g, l["id"], not valor(g, l["id"]))
					g.sfx.play("click", -4.0)
					g.UIPA.save_settings(g)
					return l["id"]
			"opcoes":
				var nomes: Array = info(l["id"])["opcoes"]
				var i := C.segmento_em(c, nomes.size(), mp)
				if i >= 0:
					mudar(g, l["id"], nomes[i])
					g.sfx.play("click", -4.0)
					g.UIPA.save_settings(g)
					return l["id"]
			"botao":
				if c.has_point(mp):
					if l["id"] == "admin_console" and not _console_ativo(g):
						g.sfx.play("block")
						return ""
					g.sfx.play("click", -4.0)
					return l["id"]
	return ""


static func arrastar(g, mp: Vector2) -> void:
	var id: String = g.slider_ativo
	if id in ["mapa_lugar", "mapa_canto"]:
		g.MINIMAPA.arrastar(g, id, mp)   # o próprio minimapa preso no mouse, na tela de ajuste dele
		g.queue_redraw()
		return
	var r := _trilho
	var lim := limites(id)
	var v := lerpf(lim[0], lim[1], clampf((mp.x - r.position.x) / r.size.x, 0.0, 1.0))
	# anda de 1% em 1%, sem passar do limite
	mudar(g, id, clampf(roundf(v / lim[2] * 100.0) / 100.0 * lim[2], lim[0], lim[1]))
	g.queue_redraw()


static func soltar(g) -> void:
	if g.slider_ativo == "":
		return
	if g.slider_ativo == "zoom":
		g.save_zoom()
	g.slider_ativo = ""
	g.UIPA.save_settings(g)


# ---------------------------------------------------------------- desenho
## Faixa de abas, nome da aba aberta e as linhas dela.
static func draw_abas(g, origem: Vector2, largura: float, mp: Vector2) -> void:
	var admin: bool = g.admin_tem_cargo()
	var atual := aberta(admin)
	var lista := abas(admin)
	for i in range(lista.size()):
		var r := aba_rect(origem, i)
		var on: bool = lista[i]["id"] == atual["id"]
		var sobre := r.has_point(mp)
		C.UI.hov(g, r, sobre)
		if on or sobre:
			C.placa(g, r, Color(E.AZUL_TOPO, 0.42) if on else E.CAMPO_HOVER, Color(E.AZUL_BASE, 0.55) if on else E.CAMPO, E.LINHA if on else E.LINHA_FRACA, 6.0)
		if on:
			g.draw_rect(Rect2(r.position.x, r.position.y + 9.0, 2.5, r.size.y - 18.0), E.OURO_CLARO)
		C.icone(g, lista[i]["icone"], Vector2(r.position.x + 24.0, r.get_center().y), 18.0, E.OURO_CLARO if on else (E.OURO if sobre else E.APAGADO))
		C.texto(g, TX.t("config.grupos." + lista[i]["id"]), Vector2(r.position.x + 44.0, r.get_center().y + 5.0), E.T_DESTAQUE, E.MARFIM if on else E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 50.0)
	var q := _conteudo(origem, largura)
	C.nobre(g, TX.t("config.grupos." + atual["id"]), q.position + Vector2(0, 24), E.T_SECAO + 2, E.OURO_CLARO)
	g.draw_line(q.position + Vector2(0, TITULO - 6.0), Vector2(q.end.x, q.position.y + TITULO - 6.0), E.LINHA_FRACA, 1.0)
	var linhas_ := linhas(origem, largura, admin)
	draw(g, linhas_, mp)
	if atual.get("so_admin", false):
		C.paragrafo(g, TX.t("config.admin." + aviso_admin(g)), Vector2(q.position.x, linhas_[-1]["r"].end.y + 18.0), q.size.x, E.T_CORPO, E.APAGADO, 3)


static func draw(g, lista: Array, mp: Vector2) -> void:
	for l in lista:
		var r: Rect2 = l["r"]
		var id: String = l["id"]
		var c: Rect2 = l["c"]
		var meio := r.get_center().y
		C.texto(g, TX.t("config.linhas." + id), Vector2(r.position.x, meio + 4.5), E.T_CORPO + 1, E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, c.position.x - r.position.x - 5.0)
		match l["tipo"]:
			"porcento":
				C.deslizante(g, trilho_de(l), fracao(g, id), g.slider_ativo == id, mp)
				C.texto(g, "%d%%" % porcento(g, id), Vector2(c.end.x - NUMERO + 4.0, meio + 5.0), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_RIGHT, NUMERO - 4.0)
			"liga":
				C.interruptor(g, c, bool(valor(g, id)), r.has_point(mp))
			"opcoes":
				var ids: Array = info(id)["opcoes"]
				C.segmentos(g, c, ids.map(func(o): return TX.t("config.opcoes." + o)), ids.find(valor(g, id)), mp)
			"info":
				var cor := E.MARFIM
				if id == "admin_rede":
					cor = E.BOM if g.admin_online() else E.RUIM
				C.texto(g, str(valor(g, id)), Vector2(c.position.x, meio + 5.0), E.T_DESTAQUE, cor, HORIZONTAL_ALIGNMENT_RIGHT, c.size.x)
			"botao":
				var nome := "admin_entrar" if id == "admin_console" and not g.admin_online() else id
				C.botao(g, c, TX.t("config.botoes." + nome), mp, "comum", id != "admin_console" or _console_ativo(g), E.T_CORPO)
