extends "res://interface/tela_modular.gd"
# TELA DE LOADING DA PARTIDA (Ascensão, sala em rede e Dojo). É a única: aparece no primeiro quadro
# depois do Jogar e só sai quando a partida está pronta para jogar.
# Fundo: foto do mapa da partida, desfocada e escurecida. Em cima: nome do mapa, modo e meta.
# No meio: um cartão por jogador (arte do herói, imagem de perfil, nome e título do jogador, título do herói).
# Embaixo: dica e a barra geral.
#
# PROGRESSO REAL (nucleo/carregamento_partida.gd): tarefas que este PC terminou / total.
# Em rede, cada jogador de verdade tem a barra que o PC dele mandou. Bot não tem barra própria,
# porque não existe carregamento dele: ele roda no PC do anfitrião.
#
# Quem está na partida: nucleo/dados_loading.gd · Medidas e fotos: data/versus_layout.json
# Textos: data/textos_versus.json · Guia: assets/interface/versus/COMO-TROCAR.md

signal voltar                     # botão da mensagem de erro

const GUILD := preload("res://nucleo/guild.gd")
const ARQ_LAYOUT := "res://data/versus_layout.json"
const ARQ_TEXTOS := "res://data/textos_versus.json"
const SEL_LAYOUT := "res://data/selecao_layout.json"
const DADOS := preload("res://nucleo/dados_loading.gd")
const SPL := preload("res://interface/splash.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const HUB_DADOS := preload("res://interface/hub/dados.gd")

var t := 0.0
var aberta_ms := 0                # quando apareceu (o tempo mínimo na tela conta daqui)
var segurar := false              # jogo_base ainda carregando: fica na frente de tudo
var carga                         # nucleo/carregamento_partida.gd
var dados := {}
var dica := ""
var erro := ""
var _retratos := {}
var _herois := {}
var _fundo_blur: Texture2D
var _fundo_de := ""


func _init(jogo = null) -> void:
	super(jogo, ARQ_LAYOUT, ARQ_TEXTOS)
	_retratos = ler_json(SEL_LAYOUT).get("retratos", {})
	_herois = ler_json("res://data/balance.json")


## Primeiro quadro do carregamento, antes de existir jogo: `cfg` e `sala` são os pacotes do menu.
func abrir_carregando(cfg: Dictionary, sala: Dictionary, contador) -> void:
	carga = contador
	segurar = true
	dados = DADOS.da_partida(cfg, sala)
	dica = _sortear_dica()
	aberta_ms = Time.get_ticks_msec()
	t = 0.0
	visible = true


func abrir() -> void:
	t = 0.0
	aberta_ms = Time.get_ticks_msec()
	carregar_dados()
	atualizar_dados()


## Relê os jogadores do jogo (a sala em rede só fecha a lista quando o anfitrião começa).
func atualizar_dados() -> void:
	if g == null:
		return
	dados = DADOS.do_jogo(g)
	carga = g.get("carga_partida")
	if str(g.vs_tip) != "":
		dica = str(g.vs_tip)


func _sortear_dica() -> String:
	var lista: Array = ler_json("res://data/dicas.json").get("dicas", [])
	return "" if lista.is_empty() else str(lista[randi() % lista.size()])


func idioma() -> String:
	return super() if g != null else (IDIOMA.atual if T.has(IDIOMA.atual) else "pt")


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and erro != "" and (alvos.get("voltar", Rect2()) as Rect2).has_point(ev.position):
		voltar.emit()
	accept_event()


# ---------------------------------------------------------------- progresso
## Fração de um jogador, ou -1 quando esse dado não existe.
func fracao_de(j: Dictionary) -> float:
	if j["voce"]:
		return carga.fracao() if carga != null else -1.0
	if j["bot"] or g == null or not g.net.in_match:
		return -1.0
	return g.net.carga_de({"peer": j["peer"]})


## Barra geral = média das barras dos jogadores de verdade.
func fracao_geral() -> float:
	var soma := 0.0
	var n := 0
	for j in dados.get("jogadores", []):
		var f := fracao_de(j)
		if f >= 0.0:
			soma += f
			n += 1
	return soma / float(n) if n > 0 else 0.0


func texto_etapa() -> String:
	if carga == null:
		return ""
	var et: String = carga.etapa_atual()
	return tx("etapa_" + et) if et != "" else tx("etapa_jogadores" if g != null and g.net.role != "" else "etapa_pronto")


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	recalcular()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	alvos.clear()
	_fundo()
	_cabecalho()
	_cartoes()
	_rodape()
	if erro != "":
		_erro()


## Foto do mapa da partida (ferramentas/foto_mapa_loading.gd), reduzida e ampliada suave: vira desfoque.
func _fundo() -> void:
	var fd := peca("fundo")
	var arq := str((fd.get("fotos", {}) as Dictionary).get(str(dados.get("modo", "")), fd.get("foto", "")))
	if arq != _fundo_de:
		_fundo_de = arq
		_fundo_blur = null
		var foto := textura(arq)
		var img: Image = foto.get_image() if foto != null else null
		if img != null and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			var forca := maxi(1, int(fd.get("desfoque", 14)))
			var pequeno := Vector2i(maxi(8, img.get_width() / forca), maxi(8, img.get_height() / forca))
			img.resize(pequeno.x, pequeno.y, Image.INTERPOLATE_LANCZOS)
			img.resize(pequeno.x * 8, pequeno.y * 8, Image.INTERPOLATE_CUBIC)
			_fundo_blur = ImageTexture.create_from_image(img)
	fundo_cobrir(_fundo_blur, cor("veu"))
	# mais escuro em cima e embaixo, onde ficam os textos
	var c := cor("sombra")
	var limpo := Color(c, 0.0)
	var h := size.y * 0.26
	for par in [[0.0, h, c, limpo], [size.y - h, size.y, limpo, c]]:
		draw_polygon(PackedVector2Array([Vector2(0, par[0]), Vector2(size.x, par[0]), Vector2(size.x, par[1]), Vector2(0, par[1])]),
			PackedColorArray([par[2], par[2], par[3], par[3]]))


func _cabecalho() -> void:
	var modo := str(dados.get("modo", ""))
	var mapa := str(dados.get("mapa", ""))
	texto_peca("nome_mapa", IDIOMA.t(mapa) if mapa != "" else tx("mapa_" + modo))
	var rotulo := DADOS.rotulo_modo(modo)
	var m := int(dados.get("meta", 0))
	var t_modo := IDIOMA.t(rotulo) if rotulo != "" else tx("modo_" + modo)
	var t_meta := tx("meta_runas") % m if modo == "runas" else tx("meta") % m if m > 0 else tx("sem_meta")
	# modo e meta na mesma linha, centrados juntos
	var d := peca("modo_e_meta")
	var tam := float(d["tamanho"])
	var f := fonte("negrito")
	var fs := maxi(6, int(round(tam * k)))
	var w1 := f.get_string_size(t_modo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w2 := f.get_string_size(t_meta, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var vao := float(d["vao"]) * k
	var p := ponto(d) - Vector2((w1 + vao + w2) * 0.5, 0)
	texto(t_modo, p, tam, cor("ouro"), "negrito")
	texto(t_meta, p + Vector2(w1 + vao, 0), tam, cor("texto_claro"), "negrito")


func _cartoes() -> void:
	var lista: Array = dados.get("jogadores", [])
	var a: Array = lista.filter(func(j): return j["lado"] == 0)
	var b: Array = lista.filter(func(j): return j["lado"] == 1)
	# todos contra todos: só você do seu lado; os rivais ocupam as duas colunas, com a cor deles
	var livre := a.size() == 1 and b.size() > 3
	if livre:
		var meio := int(ceil(lista.size() / 2.0))
		a = lista.slice(0, meio)
		b = lista.slice(meio)
	if b.is_empty():
		_coluna(a, 0, true)
		return
	if livre:
		texto_peca("titulo_meio", tx("todos_contra_todos"))
	else:
		var sem_time := str(dados.get("modo", "")) == "ffa" and a.size() == 1
		texto_peca("titulo_aliado", tx("minha_equipe") if a.size() > 1 else tx("voce"))
		texto_peca("titulo_inimigo", tx("rival") if b.size() == 1 else tx("rivais" if sem_time else "equipe_inimiga"))
	_coluna(a, 0, false)
	_coluna(b, 1, false)


## Até 5 cartões por coluna no tamanho cheio; com mais gente eles encolhem e viram duas colunas por lado.
func _coluna(lista: Array, lado: int, sozinha: bool) -> void:
	var f := peca("cartoes")
	var area_w := float(f["largura"])
	var topo := float(f["topo"])
	var alto := float(f["base"]) - topo
	var vao := float(f["vao"])
	var sub := 1 if lista.size() <= int(f["maximo_coluna"]) else 2
	var linhas := int(ceil(lista.size() / float(sub)))
	var w := (area_w - vao * (sub - 1)) / sub
	var h := minf(float(f["altura"]), (alto - vao * (linhas - 1)) / maxf(1.0, linhas))
	var x0 := (REF.x - area_w) * 0.5 if sozinha else float(f["x_esquerda"] if lado == 0 else f["x_direita"])
	var y0 := topo + (alto - (h * linhas + vao * (linhas - 1))) * 0.5
	for i in lista.size():
		var r := Rect2(x0 + (w + vao) * (i % sub), y0 + (h + vao) * (i / sub), w, h)
		_cartao(lista[i], r, lado == 1, i)


func _chanfro(r: Rect2, c: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y - c),
		Vector2(r.end.x - c, r.end.y), Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + c)])


## `rl` em pixels de 1920x1080. `espelho`: coluna da direita, retrato na ponta de fora.
func _cartao(j: Dictionary, rl: Rect2, espelho: bool, ordem: int) -> void:
	var f := peca("cartoes")
	var entra := clampf((t - ordem * 0.05) / maxf(0.01, float(f.get("entrada_s", 0.3))), 0.0, 1.0)
	var a := 1.0 - pow(1.0 - entra, 3.0)
	var r := Rect2(base + rl.position * k, rl.size * k)
	var e := rl.size.y / float(f["altura"])          # cartão menor encolhe as letras junto
	var rival: bool = j["lado"] == 1
	var c_lado := cor("rival" if rival else "aliado")
	var corpo := _chanfro(r, 14.0 * k * e)
	var topo := cor("cartao_rival" if rival else "cartao_aliado")
	var fim := cor("cartao_fim")
	var cores := PackedColorArray()
	for p in corpo:
		var u := (p.x - r.position.x) / r.size.x
		cores.append(Color(topo.lerp(fim, 1.0 - u if espelho else u), a))
	draw_polygon(corpo, cores)
	_faixa_arte(j, r, espelho, a)
	# imagem de perfil do jogador (sem uma escolhida, o avatar do herói): círculo com aro da cor do lado (ou a moldura que o jogador equipou)
	var raio := rl.size.y * 0.37
	var cx := rl.size.x - rl.size.y * 0.55 if espelho else rl.size.y * 0.55
	var centro := base + (rl.position + Vector2(cx, rl.size.y * 0.5)) * k
	var rects_m := rects_moldura(str(j.get("moldura", "")), centro, raio * k)
	var raio_foto: float = raio * k if rects_m.is_empty() else (rects_m[1] as Rect2).size.x * 0.5
	foto_perfil(str(j.get("icone", "")), str(j["cls"]), centro, raio_foto, _retratos, Color(1, 1, 1, a))
	if not moldura_circulo(str(j.get("moldura", "")), centro, raio * k, Color(1, 1, 1, a)):
		draw_arc(centro, raio * k, 0, TAU, 56, Color(cor("ouro") if j["voce"] else c_lado, a), 4.0 * k * e, true)
	# borda e barra lateral do lado, mais grossa no seu cartão
	var borda := corpo.duplicate()
	borda.append(corpo[0])
	draw_polyline(borda, Color(cor("ouro") if j["voce"] else c_lado, a * (1.0 if j["voce"] else 0.75)), (3.0 if j["voce"] else 1.6) * k, true)
	_marca(rival, base + (rl.position + Vector2(rl.size.x - 34 * e if not espelho else 34 * e, 32 * e)) * k, 12.0 * k * e, Color(c_lado, a))
	# textos
	var tx_x := rl.size.y * 1.08
	var larg := rl.size.x - tx_x - 70 * e
	var px := base.x + (rl.position.x + (rl.size.x - tx_x if espelho else tx_x)) * k
	var al := "direita" if espelho else "esquerda"
	var py := func(y: float) -> Vector2: return Vector2(px, base.y + (rl.position.y + rl.size.y * y) * k)
	var tem_barra := fracao_de(j) >= 0.0
	var nome := str(j["n"])
	if nome == "":
		nome = tx("bot") if j["bot"] else tx("jogador")
	nome = GUILD.nome(str(j.get("guild", "")), nome)
	# com título do jogador são três linhas (nome, título, herói); sem título, duas
	var tit_jog := str(j.get("titulo", ""))
	var ys := [0.27, 0.0, 0.54] if tem_barra else [0.34, 0.0, 0.66]
	if tit_jog != "":
		ys = [0.2, 0.42, 0.61] if tem_barra else [0.25, 0.5, 0.74]
		texto("<%s>" % IDIOMA.t(tit_jog), py.call(ys[1]), 24 * e, Color(cor("ouro"), a), "negrito", al, true, larg)
	texto(nome, py.call(ys[0]), 42 * e, Color(1, 1, 1, a), "negrito", al, true, larg)
	var h: Dictionary = _herois.get(str(j["cls"]), {})
	var titulo := str(h.get("titulo", ""))
	var heroi := str(h.get("heroi", j["cls"]))
	texto(heroi + (", " + IDIOMA.t(titulo) if titulo != "" else ""), py.call(ys[2]), 27 * e, Color(cor("ouro_claro"), a), "texto", al, true, larg)
	if tem_barra:
		_barra_jogador(j, rl, tx_x, larg, espelho, e, a)


## Faixa da arte do herói atrás do texto, sumindo para o lado do retrato.
func _faixa_arte(j: Dictionary, r: Rect2, espelho: bool, a: float) -> void:
	var cls := str(j["cls"])
	if cls == "":
		return
	var skin := str(j.get("skin", ""))
	var caminho := SPL.caminho_arte_rework(g, cls, skin) if skin != "" else HUB_DADOS.arte_original(g, cls)
	var img := textura(caminho)   # a mesma arte da Coleção
	if img == null:
		return
	var foco: Dictionary = peca("arte").get("focos", {})
	var fc: Array = foco.get(cls + ":" + skin, foco.get(cls, foco.get("padrao", [0.5, 0.2, 0.7])))
	var iw := float(img.get_width())
	var ih := float(img.get_height())
	# recorte: centro x, centro y e largura, em fração da imagem
	var dw := r.size.x * float(peca("arte").get("largura", 0.62))
	var rosto := MINI.rosto(caminho, Vector2(fc[0], fc[1]))
	var sw := minf(iw * float(fc[2]), ih * dw / r.size.y)
	var sh := sw * r.size.y / dw
	var src := Rect2(clampf(iw * rosto.x - sw * 0.5, 0.0, iw - sw), clampf(ih * rosto.y - sh * 0.5, 0.0, maxf(0.0, ih - sh)), sw, sh)
	var x0 := r.position.x if espelho else r.end.x - dw
	var m := 2.0 * k
	var cols := 12
	for i in cols:
		var u0 := float(i) / cols
		var u1 := float(i + 1) / cols
		var fora := func(u: float) -> float:   # 0 perto do texto, 1 na ponta de dentro da tela
			var q := 1.0 - u if espelho else u
			return smoothstep(0.0, 0.75, q) * float(peca("arte").get("forca", 0.75)) * a
		var pts := PackedVector2Array([Vector2(x0 + dw * u0, r.position.y + m), Vector2(x0 + dw * u1, r.position.y + m),
			Vector2(x0 + dw * u1, r.end.y - m), Vector2(x0 + dw * u0, r.end.y - m)])
		var s0 := 1.0 - u0 if espelho else u0
		var s1 := 1.0 - u1 if espelho else u1
		var uv := PackedVector2Array([_uv(src, s0, 0, iw, ih), _uv(src, s1, 0, iw, ih), _uv(src, s1, 1, iw, ih), _uv(src, s0, 1, iw, ih)])
		var c0 := Color(1, 1, 1, fora.call(u0))
		var c1 := Color(1, 1, 1, fora.call(u1))
		draw_polygon(pts, PackedColorArray([c0, c1, c1, c0]), uv, img)


func _uv(src: Rect2, u: float, v: float, iw: float, ih: float) -> Vector2:
	return Vector2((src.position.x + src.size.x * u) / iw, (src.position.y + src.size.y * v) / ih)


## Marca do lado pela FORMA, para quem não distingue as cores: escudo = sua equipe, espadas cruzadas = rival.
func _marca(rival: bool, c: Vector2, s: float, cor_marca: Color) -> void:
	draw_circle(c, s * 1.55, Color(0.01, 0.02, 0.05, 0.72 * cor_marca.a))
	if rival:
		draw_line(c + Vector2(-s, -s) * 0.8, c + Vector2(s, s) * 0.8, cor_marca, s * 0.34, true)
		draw_line(c + Vector2(s, -s) * 0.8, c + Vector2(-s, s) * 0.8, cor_marca, s * 0.34, true)
		return
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s) * 0.85, c + Vector2(s, -s) * 0.85, c + Vector2(s * 0.85, s * 0.2),
		c + Vector2(0, s * 1.05), c + Vector2(-s * 0.85, s * 0.2)]), cor_marca)


func _barra_jogador(j: Dictionary, rl: Rect2, x: float, larg: float, espelho: bool, e: float, a: float) -> void:
	var w := larg * 0.62
	var rx := rl.position.x + (rl.size.x - x - w if espelho else x)
	var b := Rect2(base + Vector2(rx, rl.position.y + rl.size.y * 0.76) * k, Vector2(w, 12 * e) * k)
	var fr := fracao_de(j)
	draw_rect(b, Color(cor("trilho"), a))
	var cheio := b.size.x * clampf(fr, 0.0, 1.0)
	draw_rect(Rect2(Vector2(b.end.x - cheio if espelho else b.position.x, b.position.y), Vector2(cheio, b.size.y)), Color(cor("ouro"), a))
	var rot := tx("pronto") if fr >= 1.0 else "%d%%" % int(floor(fr * 100.0))
	texto(rot, Vector2(b.position.x - 12 * k * e if espelho else b.end.x + 12 * k * e, b.get_center().y), 24 * e, Color(cor("texto_claro"), a), "negrito", "direita" if espelho else "esquerda")


func _rodape() -> void:
	if dica != "":
		texto_peca("texto_dica", tx("dica") % IDIOMA.t(dica))
	var fr := fracao_geral()
	var d := peca("barra_geral")
	var r := rect_de(d)
	draw_rect(r.grow(2.0 * k), cor("trilho"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(fr, 0.0, 1.0), r.size.y)), cor("ouro"))
	texto_peca("texto_etapa", texto_etapa())
	texto_peca("texto_pct", "%d%%" % int(floor(fr * 100.0)))


func _erro() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.04, 0.72))
	texto_peca("erro_titulo", tx("erro_titulo"))
	texto_peca("erro_texto", IDIOMA.t(erro))
	var r := rect_de(peca("erro_botao"))
	alvos["voltar"] = r
	draw_colored_polygon(_chanfro(r, 10 * k), cor("ouro"))
	texto(tx("voltar"), r.get_center(), 28, Color(0.1, 0.07, 0.02), "negrito", "centro", false)
