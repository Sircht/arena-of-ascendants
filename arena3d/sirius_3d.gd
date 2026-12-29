extends Node3D
# A LUZ DO SIRIUS: cristal do cajado, tambores, tiros, orbe, lobos da Caçada, raio do Julgamento, aviso e feixe da ult. Só desenho:
# a regra é de herois/skills_sirius.gd. Toda placa de luz é uma chamada de desenho (shaders/sirius_luz.gdshader); os lobos da Caçada
# são o próprio Raijin em miniatura, reaproveitados. As cores vêm da skin do dono (data/skins_sirius.json). O que fere tem o tamanho exato da regra. Medidas em metros.

const SI := preload("res://herois/skills_sirius.gd")
const RAIJIN := preload("res://arena3d/raijin_3d.gd")
const LUZ := preload("res://shaders/sirius_luz.gdshader")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const PELE := preload("res://nucleo/pele_heroi.gd")
const PPM := 24.0
const SAIDA_M := 3.0            # metros até o tiro sair do cristal e entrar na linha da regra
const MAX := 220
const INIMIGO := Color(1.0, 0.26, 0.20)
const BRILHO := 0.0
const RAIO := 1.0
const AVISO := 2.0
const FEIXE := 3.0
const ANEL := 4.0
const IRA := 6.0
const MIRA := 7.0

# as cores da skin em uso (trocadas por _usar); os nomes são os de "cores" em data/skins_sirius.json
var _azul := Color.WHITE
var _ciano := Color.WHITE
var _violeta := Color.WHITE
var _ouro := Color.WHITE
var _camadas := {}              # skin -> Camada: cada skin presente na partida é uma chamada de desenho
var _camada: Camada
var _olho := Vector3.ZERO       # onde está a câmera: as placas olham para ela
var _direita := Vector3.RIGHT
var _cima := Vector3.UP
var _caidos: Array = []         # raios do Julgamento que acabaram de cair: [lugar, quando]
var _e_visto := {}
var _feixes := {}               # último feixe de cada um, para o fim
var _matilha: Array = []        # corpos pequenos do Raijin, livres ou em uso


class Camada:
	var mm: MultiMesh
	var n := 0
	var azul: Color
	var ciano: Color
	var violeta: Color
	var ouro: Color


## Daqui em diante, tudo que for desenhado usa as cores desta skin ("" = normal).
func _usar(skin: String) -> void:
	if not _camadas.has(skin):
		_camadas[skin] = _nova_camada(skin)
	_camada = _camadas[skin]
	_azul = _camada.azul
	_ciano = _camada.ciano
	_violeta = _camada.violeta
	_ouro = _camada.ouro


func _nova_camada(skin: String) -> Camada:
	var c := Camada.new()
	c.azul = PELE.cor("sirius", skin, "raio")
	c.ciano = PELE.cor("sirius", skin, "ciano")
	c.violeta = PELE.cor("sirius", skin, "violeta")
	c.ouro = PELE.cor("sirius", skin, "ouro")
	var mat := ShaderMaterial.new()
	mat.shader = LUZ
	mat.set_shader_parameter("ouro", c.ouro)
	mat.render_priority = 3
	c.mm = MultiMesh.new()
	c.mm.transform_format = MultiMesh.TRANSFORM_3D
	c.mm.use_colors = true
	c.mm.use_custom_data = true
	c.mm.mesh = QuadMesh.new()
	c.mm.instance_count = MAX
	c.mm.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = c.mm
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(-120, -10, -120), Vector3(240, 40, 240))
	add_child(no)
	return c


## `x` e `y` são os lados inteiros da placa; UV.x corre em `x`, UV.y desce em `y`.
func _placa(meio: Vector3, x: Vector3, y: Vector3, cor: Color, desenho: float, forca := 1.0, comp := 1.0, sorte := 0.0) -> void:
	var n := _camada.n
	if n >= MAX:
		return
	_camada.mm.set_instance_transform(n, Transform3D(Basis(x, y, x.cross(y).normalized()), meio))
	_camada.mm.set_instance_color(n, cor)
	_camada.mm.set_instance_custom_data(n, Color(forca, comp, desenho, sorte))
	_camada.n = n + 1


func _brilho(onde: Vector3, tam: float, cor: Color, forca := 1.0) -> void:
	_placa(onde, _direita * tam, _cima * tam, cor, BRILHO, forca)


## Raio entre dois pontos, de frente para a câmera.
func _raio(a: Vector3, b: Vector3, largura: float, cor: Color, forca := 1.0, sorte := 0.0) -> void:
	var x := b - a
	var comp := x.length()
	if comp < 0.05:
		return
	var lado := x.cross(_olho - (a + b) * 0.5).normalized()
	_placa((a + b) * 0.5, x, lado * largura, cor, RAIO, forca, comp, sorte)


func _no_chao(a: Vector3, b: Vector3, largura: float, cor: Color, desenho: float, forca: float, alto := 0.06, sorte := 0.0) -> void:
	var x := b - a
	x.y = 0.0
	if x.length() < 0.05:
		return
	_placa((a + b) * 0.5 + Vector3(0, alto, 0), x, x.normalized().cross(Vector3.UP) * largura, cor, desenho, forca, x.length(), sorte)


func _faisca(onde: Vector3, raio: float, cor: Color, i: int, agora: float, largura := 0.34) -> void:
	var a := float(i) * 2.4 + floorf(agora * 9.0) * 1.7
	var d := Vector3(cos(a), sin(a * 1.3) * 0.8, sin(a)).normalized() * raio
	_raio(onde, onde + d, largura, cor, 0.9, fmod(float(i) * 0.37, 1.0))


static func _dir(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


## Uma vez por quadro. `corpo` devolve o visual do lutador, ou null se ele não aparece.
func atualizar(sim, mundo: Callable, cam: Camera3D, corpo: Callable, dt: float) -> void:
	for c in _camadas.values():
		c.n = 0
	_olho = cam.global_position
	_direita = cam.global_basis.x
	_cima = cam.global_basis.y
	var agora: float = sim.gtime
	var meu: int = sim.visao_time()
	for m in sim.P:
		if m.cls != "sirius" or m.hp <= 0.0 or sim.fora_da_tela(m):
			continue
		var v = corpo.call(m)
		if v == null:
			continue
		_usar(SKINS.na_luta(sim, m))
		if SI.lobo(m):
			_raijin(sim, m, v, agora, m.team == meu, mundo)
		else:
			_humano(sim, m, v, agora)
	var usados := 0
	for p in sim.na_tela(sim.proj):
		if not (p is Dictionary) or not p.has("sirius") or p["dead"]:
			continue
		if p["o"].team != meu and not sim.ponto_visto_por(meu, p["x"], p["y"]):
			continue
		var skin := SKINS.na_luta(sim, p["o"])
		_usar(skin)
		if str(p["sirius"]) == "lobo":
			_lobinho(usados, skin, p, mundo.call(p["x"], p["y"]), dt, agora)
			usados += 1
		else:
			_tiro(sim, p, mundo.call(p["x"], p["y"]), agora, p["o"].team == meu, corpo.call(p["o"]))
	for i in range(usados, _matilha.size()):
		_matilha[i].visible = false
	_apagar_feixes(agora)
	_julgamento(sim, mundo, agora, meu)
	for c in _camadas.values():
		c.mm.visible_instance_count = c.n


func _humano(sim, m, v, agora: float) -> void:
	var e: float = m.sirius_energia
	var c: Vector3 = v.ponto_do_osso("cristal")
	var carga: float = SI.carga(sim, m) if SI.carregando(m) else 0.0
	# cristal: brilho fraco, faíscas, raios pelo cajado (a aura da energia cheia é de heroi_visual_3d.gd)
	_brilho(c, 0.55 + 0.0075 * e + 0.8 * carga, _azul, 0.40 + 0.0045 * e + 0.15 * sin(agora * 6.0))
	var fios := (2 if e >= 40.0 else 0) + (2 if e >= 70.0 else 0) + int(carga * 4.0)
	for i in fios:
		_faisca(c, 0.30 + 0.25 * carga + 0.002 * e, _azul.lerp(_ouro, 0.5 if i % 3 == 2 else 0.0), i, agora)
	if e >= 70.0:
		var base: Vector3 = v.ponto_do_osso("cajado")
		_raio(base, c, 0.42, _azul, 0.85, 0.3)
	# tambores: um aceso a cada sétimo da barra; vizinhos acesos trocam raios
	var acesos := int(floor(e / 100.0 * 7.0 + 0.001))
	var ant := Vector3.INF
	for i in acesos:
		var q: Vector3 = v.ponto_do_osso("tamb_%d" % (i + 1))
		_brilho(q, 0.62 + 0.10 * sin(agora * 7.0 + i), _azul, 0.75)
		if ant != Vector3.INF and (int(agora * 6.0) + i) % 3 == 0:
			_raio(ant, q, 0.30, _ciano, 0.8, i * 0.13)
		ant = q
	if m.dash > 0.0:   # esfera de raio
		var meio: Vector3 = v.global_position + Vector3(0, 1.0, 0)
		_brilho(meio, 3.0, _azul, 1.0)
		_brilho(meio, 1.5, Color.WHITE, 1.0)
		for i in 5:
			_faisca(meio, 1.0, _ciano, i, agora * 2.0, 0.5)


func _raijin(sim, m, v, agora: float, meu_time: bool, mundo: Callable) -> void:
	var k := clampf(m.sirius_energia / 100.0, 0.0, 1.0)
	var peito: Vector3 = v.ponto_do_osso("chest") + v.global_basis.z * 0.50
	_brilho(peito, 0.6 + 0.6 * k, _ciano, 0.35 + 0.45 * k)
	for i in 4:
		var q: Vector3 = v.ponto_do_osso("tamb_%d" % (i + 1))
		_brilho(q, 0.30 + 0.35 * k, _ciano, 0.35 + 0.45 * k)
		if k > 0.15 and (int(agora * 5.0) + i) % 4 == 0:
			_raio(q, v.ponto_do_osso("spine" if i % 2 == 0 else "chest"), 0.30, _ciano.lerp(_violeta, 0.4), 0.8, i * 0.21)
	for i in 1 + int(k * 3.0):   # descargas nas patas e na cauda
		if (int(agora * 7.0) + i) % 3 == 0:
			_faisca(v.ponto_do_osso(["pata.R", "cauda_4", "pata.L", "juba_2"][i]), 0.35, _ouro if i % 2 == 1 else _ciano, i, agora)
	if m.sirius_feixe.is_empty():
		return
	var S: Dictionary = sim.sk(m, "r")
	var a: float = m.sirius_feixe_ang
	var largura := float(S.get("largura", 43.2)) / PPM
	var de2: Vector2 = SI.origem(m, a)
	var ate2: Vector2 = de2 + Vector2.from_angle(a) * float(m.sirius_feixe_comp)
	var de: Vector3 = mundo.call(de2.x, de2.y)
	var ate: Vector3 = mundo.call(ate2.x, ate2.y)
	var boca: Vector3 = v.ponto_do_osso("jaw") + v.global_basis.z * 0.25
	var dono: int = m.get_instance_id()
	if agora < float(m.sirius_feixe[0]):   # mira: a linha fina diz onde vai sair, as beiras dizem a largura que fere
		var pronto := clampf(1.0 - (float(m.sirius_feixe[0]) - agora) / maxf(0.05, float(S.get("canalizacao", 0.8))), 0.0, 1.0)
		var tinta := _azul if meu_time else INIMIGO
		_no_chao(de, ate, largura, Color(tinta, 0.6), AVISO, pronto)
		var alvo := ate + Vector3(0, 1.0, 0)
		var reta := alvo - boca
		_placa((boca + alvo) * 0.5, reta, reta.cross(_olho - boca).normalized() * 0.34, tinta, MIRA, pronto, reta.length())
		_brilho(boca, 0.4 + 1.3 * pronto, _ciano, 1.0)
		_brilho(v.global_position + Vector3(0, 0.9, 0), 3.4, tinta, 0.35 + 0.45 * pronto)   # o corpo inteiro acende
		for i in 3:   # a energia corre para dentro da boca
			_faisca(boca, 1.5 * (1.0 - pronto) + 0.3, _ciano if i else _ouro, i, agora)
		_feixes.erase(dono)
		return
	# sai da boca como um fio e engrossa em um quarto de segundo; depois fica firme e pulsa a cada golpe
	var passou := agora - float(m.sirius_feixe[0])
	var golpe := maxf(0.05, float(S.get("tick", 0.2)))
	var pulso := 1.0 - fmod(passou, golpe) / golpe
	var estouro := clampf(1.0 - passou / 0.18, 0.0, 1.0)
	var cor := _ciano if meu_time else _ciano.lerp(INIMIGO, 0.75)
	var fim := ate + Vector3(0, 1.0, 0)
	var cresce := smoothstep(0.0, 0.25, passou)
	_feixe(de, ate, boca, fim, largura * lerpf(0.25, 1.0, cresce), cor, 0.36 + 0.07 * pulso, 1.0)
	_feixes[dono] = [de, ate, boca, fim, largura, cor, agora, SKINS.na_luta(sim, m)]
	_brilho(v.global_position + Vector3(0, 0.9, 0), 3.6, cor, 0.65)
	_brilho(boca, 1.5 + 0.5 * pulso + 1.2 * estouro, Color(1.0, 0.97, 0.86), 1.0)
	_brilho(fim, 2.2 + 0.6 * pulso + 1.5 * estouro, cor, 1.0)
	for i in 2:
		_faisca(fim, 1.1, _ouro if i == 1 else cor, i, agora, 0.5)


func _feixe(de: Vector3, ate: Vector3, boca: Vector3, fim: Vector3, largura: float, cor: Color, miolo: float, forca: float) -> void:
	_no_chao(de, ate, largura, Color(cor, 0.7 * forca), IRA, forca, 0.08, miolo * 0.7)
	var x := fim - boca
	var meio := (boca + fim) * 0.5
	_placa(meio, x, x.cross(_olho - meio).normalized() * largura, Color(cor, forca), IRA, forca, x.length(), miolo)


# o feixe acaba seco: afina e some em um décimo de segundo
func _apagar_feixes(agora: float) -> void:
	for dono in _feixes.keys():
		var c: Array = _feixes[dono]
		var k := 1.0 - (agora - float(c[6])) / 0.12
		if k <= 0.0 or k > 1.01:
			_feixes.erase(dono)
		elif k < 0.999:
			_usar(str(c[7]))
			_feixe(c[0], c[1], c[2], c[3], c[4], c[5], 0.30 * k, k)


# `v` = corpo de quem atirou, ou null se ele não aparece. O tiro nasce no cristal do cajado, onde ele estiver na animação, e
# chega à altura e à linha da regra em SAIDA_M metros. Só desenho: o que fere é o ponto da simulação.
func _tiro(sim, p: Dictionary, onde: Vector3, agora: float, meu_time: bool, v) -> void:
	var d := _dir(atan2(p["vy"], p["vx"]))
	var o := onde + Vector3(0, 1.15, 0)
	var voo := 99.0   # metros já voados: o rastro não passa para trás do cajado
	if str(p["sirius"]) in ["centelha", "lanca"]:
		voo = float(p.get("dist", 0.0)) / PPM
		var nasceu := o - d * voo
		if v != null and voo < SAIDA_M and not SI.lobo(p["o"]):
			o += (v.ponto_do_osso("cristal") - nasceu) * (1.0 - smoothstep(0.0, SAIDA_M, voo))
	var cor := _azul if meu_time else INIMIGO.lerp(_azul, 0.25)
	match str(p["sirius"]):
		"centelha":
			_brilho(o, 0.95, cor, 1.0)
			_raio(o - d * minf(1.1, voo + 0.1), o + d * 0.35, 0.55, cor, 1.0, 0.1)
		"lanca":
			var k := float(p.get("si_carga", 0.0))
			var comp := minf(1.8 + 1.8 * k, voo + 0.3)
			_raio(o - d * comp, o + d * 0.7, 0.9 + 0.6 * k, cor, 1.0, 0.4)
			_raio(o - d * comp * 0.6, o + d * 0.7, 0.5 + 0.5 * k, _ouro, 1.0, 0.8)
			_placa(o - d * comp * 0.25, d * comp * 1.3, d.cross(_olho - o).normalized() * (0.30 + 0.35 * k), cor, FEIXE, 1.0, comp, 0.5)
			_brilho(o + d * 0.5, 1.1 + 1.1 * k, cor, 1.0)
		"presa":
			# duas presas curvas: a dobra segue a curva do voo
			var lado := d.cross(Vector3.UP) * (-1.0 if float(p.get("si_giro", 0.0)) > 0.0 else 1.0)
			var tinta := _ciano if meu_time else cor
			_raio(o - d * 0.75 + lado * 0.28, o, 0.5, tinta, 1.0, 0.2)
			_raio(o, o + d * 0.45, 0.42, tinta, 1.0, 0.6)
			_placa(o - d * 0.15, d * 1.05, d.cross(_olho - o).normalized() * 0.26, tinta, FEIXE, 1.0, 1.0, 0.3)
			_brilho(o + d * 0.35, 0.75, tinta, 0.9)
		"orbe":
			var S: Dictionary = p.get("si_S", {})
			var tinta := _ciano if meu_time else cor
			var tam := 1.0 + 1.1 * clampf(1.0 - float(p.get("rng", 0.0)) / maxf(1.0, float(S.get("alcance", 480.0))), 0.0, 1.0)
			_brilho(o, tam * 2.0, tinta, 1.0)
			_brilho(o, tam * 0.9, Color.WHITE, 1.0)
			for i in 4:
				_faisca(o, tam * 0.85, _ouro if i == 2 else tinta, i, agora, 0.45)
			var r := float(S.get("raio_area", 72.0)) / PPM
			_placa(onde + Vector3(0, 0.05, 0), Vector3(r * 2.0, 0, 0), Vector3(0, 0, r * 2.0), Color(_azul if meu_time else INIMIGO, 0.55), ANEL, 0.7)


# lobos da Caçada: o Raijin em miniatura, correndo
func _lobinho(i: int, skin: String, p: Dictionary, onde: Vector3, dt: float, agora: float) -> void:
	while _matilha.size() <= i:
		var novo := RAIJIN.new()
		novo.scale = Vector3.ONE * 0.62
		for mi in novo._solidos:
			mi.visible = false   # o cristal e os tambores são só do verdadeiro
		add_child(novo)
		_matilha.append(novo)
	var r = _matilha[i]
	r.vestir_pele(skin)
	r.visible = true
	r.position = onde
	r.rotation.y = atan2(p["vx"], p["vy"])
	r.tocar("run", 1.5)
	r.ap.advance(dt)
	r.definir(0.85, 0.85)
	var d := _dir(atan2(p["vy"], p["vx"]))
	_raio(onde + Vector3(0, 0.6, 0) - d * 1.6, onde + Vector3(0, 0.6, 0), 0.6, _ciano, 0.8, i * 0.3)
	_brilho(onde + Vector3(0, 0.7, 0), 1.5, _ciano, 0.30 + 0.1 * sin(agora * 20.0 + i))


# Julgamento: sobe do cajado, e na hora certa cai no lugar marcado
func _julgamento(sim, mundo: Callable, agora: float, meu: int) -> void:
	for a in sim.areas:
		if str(a.get("efx", "")) != "sirius/e" or (a["o"].team != meu and not sim.ponto_visto_por(meu, a["x"], a["y"])):
			continue
		var falta := float(a["delay"]) - float(a["t"])
		var onde: Vector3 = mundo.call(a["x"], a["y"])
		var skin := SKINS.na_luta(sim, a["o"])
		_usar(skin)
		var cor := _azul if a["o"].team == meu else INIMIGO
		if falta > 0.05:
			var r := float(sim.sk(a["o"], "e").get("raio_centro", 28.8)) / PPM * 2.0
			_placa(onde + Vector3(0, 0.07, 0), Vector3(r, 0, 0), Vector3(0, 0, r), cor, ANEL, 1.0)   # o miolo atordoa
			if fmod(agora * 9.0, 2.0) < 1.0:
				_raio(onde + Vector3(0, 7.0, 0), onde + Vector3(0, 3.0, 0), 0.7, cor, 0.6 * (1.0 - falta), 0.2)
			continue
		var chave := "%d|%d|%d" % [int(a["x"]), int(a["y"]), int((agora + falta) * 4.0)]
		if not _e_visto.has(chave):
			_e_visto[chave] = agora
			_caidos.append([onde, agora, skin])
	for c in _caidos.duplicate():
		var k: float = 1.0 - (agora - float(c[1])) / 0.28
		if k <= 0.0 or k > 1.01:
			_caidos.erase(c)
			continue
		_usar(str(c[2]))
		var pe: Vector3 = c[0]
		_raio(pe + Vector3(0.5, 12.0, 0), pe, 2.6 * k, _ciano, 1.0, 0.1)
		_raio(pe + Vector3(-0.4, 12.0, 0), pe, 1.6 * k, _ouro, 1.0, 0.6)
		_placa(pe + Vector3(0, 6.0, 0), Vector3(0, 12.0, 0), _direita * 0.9 * k, _ciano, FEIXE, k, 12.0, 0.4)
		_brilho(pe + Vector3(0, 0.6, 0), 5.0 * k, _ciano, k)
	if _e_visto.size() > 12:
		_e_visto.erase(_e_visto.keys()[0])
