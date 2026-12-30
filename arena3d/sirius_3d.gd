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
const PRESA := 8.0
const RASTRO := 9.0
const ESFERA := 10.0
const PATAS := ["pata.L", "pata.R", "pe.L", "pe.R"]
const PEGADA_S := 0.32          # quanto dura a descarga da pata no chão
const PISA_M := 0.17

# as cores da skin em uso (trocadas por _usar); os nomes são os de "cores" em data/skins_sirius.json
var _azul := Color.WHITE
var _ciano := Color.WHITE
var _violeta := Color.WHITE
var _ouro := Color.WHITE
var _camadas := {}              # skin -> Camada: cada skin presente na partida é uma chamada de desenho
var _camada: Camada
var _skin := ""
var _olho := Vector3.ZERO       # onde está a câmera: as placas olham para ela
var _direita := Vector3.RIGHT
var _cima := Vector3.UP
var _caidos: Array = []         # raios do Julgamento que acabaram de cair: [lugar, quando]
var _e_visto := {}
var _patas := {}                # dono -> altura de cada pata no quadro anterior
var _pegadas: Array = []        # descargas no chão onde a pata bateu: [lugar, quando, força, skin]
var _corridas := {}             # dono -> pontos por onde o lobo passou: [lugar, quando]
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
	_skin = skin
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
	_chao_das_patas(agora)
	_julgamento(sim, mundo, agora, meu)
	for c in _camadas.values():
		c.mm.visible_instance_count = c.n


func _humano(sim, m, v, agora: float) -> void:
	var e: float = m.sirius_energia
	var c: Vector3 = v.ponto_do_osso("cristal")
	var carga: float = SI.carga(sim, m) if SI.carregando(m) else 0.0
	# cristal: brilho fraco, faíscas, raios pelo cajado (a aura da energia cheia é de heroi_visual_3d.gd)
	# o cristal fica dentro da boca do cajado: o brilho vem um pouco para a frente, senão a cabeça de lobo o esconde
	var frente := (_olho - c).normalized() * 0.30
	_brilho(c + frente, 1.15 + 0.0055 * e + 0.8 * carga, _azul, 0.70 + 0.002 * e + 0.10 * sin(agora * 6.0))
	_brilho(c + frente, 0.36 + 0.10 * carga, _ciano, 1.0)
	_brilho(c + frente * 1.1, 0.26 + 0.05 * sin(agora * 9.0), Color.WHITE, 1.0)
	var fios := (2 if e >= 40.0 else 0) + (2 if e >= 70.0 else 0) + int(carga * 4.0)
	for i in fios:
		_faisca(c, 0.30 + 0.25 * carga + 0.002 * e, _azul.lerp(_ouro, 0.5 if i % 3 == 2 else 0.0), i, agora)
	if e >= 70.0:
		var base: Vector3 = v.ponto_do_osso("cajado")
		_raio(base, c, 0.42, _azul, 0.85, 0.3)
	# tambores: um aceso a cada oitavo da barra; o brilho fica atrás do disco, para o desenho dele aparecer; vizinhos acesos trocam raios
	var acesos := int(floor(e / 100.0 * 8.0 + 0.001))
	var ant := Vector3.INF
	for i in acesos:
		var q: Vector3 = v.ponto_do_osso("tamb_%d" % (i + 1))
		_brilho(q - (_olho - q).normalized() * 0.20, 0.80 + 0.08 * sin(agora * 7.0 + i), _azul, 0.9)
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
	var peito: Vector3 = v.ponto_do_osso("chest") + v.global_basis.z * 0.70
	_brilho(peito, 0.7 + 0.5 * k, _azul, 0.30 + 0.30 * k)
	_corrida(m, v, agora)
	for i in 4:
		var q: Vector3 = v.ponto_do_osso("tamb_%d" % (i + 1))
		_brilho(q, 0.40 + 0.35 * k, _azul, 0.35 + 0.35 * k)
		if k > 0.15 and (int(agora * 5.0) + i) % 4 == 0:
			_raio(q, v.ponto_do_osso("spine" if i % 2 == 0 else "chest"), 0.30, _ciano.lerp(_violeta, 0.4), 0.8, i * 0.21)
	for i in 1 + int(k * 3.0):   # descargas nas patas e na cauda
		if (int(agora * 7.0) + i) % 3 == 0:
			_faisca(v.ponto_do_osso(["pata.R", "cauda_4", "pata.L", "juba_2"][i]), 0.50, _ouro if i % 2 == 1 else _ciano, i, agora)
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


# galope com peso: cada pata que bate no chão solta uma descarga, e o corpo deixa uma faixa de raio que some em um terço de segundo
func _corrida(m, v, agora: float) -> void:
	var dono: int = m.get_instance_id()
	var chao: float = v.global_position.y
	var anda := Vector2(m.vx, m.vy).length()
	var ant: Array = _patas.get(dono, [])
	var altos := []
	for i in PATAS.size():
		var pe: Vector3 = v.ponto_do_osso(PATAS[i])
		altos.append(pe.y - chao)
		if ant.size() == PATAS.size() and anda > 60.0 and ant[i] > PISA_M and altos[i] <= PISA_M and _pegadas.size() < 24:
			_pegadas.append([Vector3(pe.x, chao, pe.z), agora, 1.0 if m.dash <= 0.0 else 1.5, _skin])
	_patas[dono] = altos
	var fila: Array = _corridas.get(dono, [])
	var meio: Vector3 = v.ponto_do_osso("spine")
	var vida := 0.34 if m.dash > 0.0 or anda > 130.0 else 0.12
	if fila.is_empty() or (fila[-1][0] as Vector3).distance_to(meio) > 0.30:
		if not fila.is_empty() and (fila[-1][0] as Vector3).distance_to(meio) > 4.0:
			fila.clear()   # veio de outro lugar (renasceu, puxado): não risca o mapa
		fila.append([meio, agora])
	while not fila.is_empty() and (agora - float(fila[0][1]) > vida or agora < float(fila[0][1])):
		fila.remove_at(0)
	_corridas[dono] = fila
	if fila.size() > 1:
		var pontos := PackedVector3Array()
		for c in fila:
			pontos.append(c[0])
		pontos.append(meio)
		_fita(pontos, 1.25 if m.dash > 0.0 else 0.80, _azul, 0.9 if m.dash > 0.0 else 0.55)


func _chao_das_patas(agora: float) -> void:
	for i in range(_pegadas.size() - 1, -1, -1):
		var c: Array = _pegadas[i]
		var k := 1.0 - (agora - float(c[1])) / PEGADA_S
		if k <= 0.0 or k > 1.01:
			_pegadas.remove_at(i)
			continue
		_usar(str(c[3]))
		var onde: Vector3 = c[0] + Vector3(0, 0.05, 0)
		var r := (0.5 + 0.9 * (1.0 - k)) * float(c[2])
		_placa(onde, Vector3(r, 0, 0), Vector3(0, 0, r), _azul, ANEL, k)
		if k > 0.45:
			for n in 2:
				var a := float(i) * 1.9 + n * 2.6 + float(c[1]) * 7.0
				_raio(onde, onde + Vector3(cos(a) * 0.7, 0.12, sin(a) * 0.7) * float(c[2]), 0.32, _ciano, k, n * 0.4)


## Faixa contínua do ponto mais velho ao mais novo, de frente para a câmera.
func _fita(pontos: PackedVector3Array, largura: float, cor: Color, forca := 1.0) -> void:
	var n := pontos.size() - 1
	for i in n:
		var x := pontos[i + 1] - pontos[i]
		if x.length() < 0.01:
			continue
		var lado := x.cross(_olho - pontos[i]).normalized()
		_placa((pontos[i] + pontos[i + 1]) * 0.5, x * 1.04, lado * largura, cor, RASTRO, forca, float(i) / n, 1.0 / n)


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
	if str(p["sirius"]) in ["centelha", "lanca", "presa", "orbe"]:
		voo = float(p.get("dist", 0.0)) / PPM
		var nasceu := o - d * voo
		var do_lobo: bool = str(p["sirius"]) in ["presa", "orbe"]
		if v != null and voo < SAIDA_M and SI.lobo(p["o"]) == do_lobo:
			o += (v.ponto_do_osso("jaw" if do_lobo else "cristal") - nasceu) * (1.0 - smoothstep(0.0, SAIDA_M, voo))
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
			# duas presas de raio, uma espelho da outra: a lâmina e o rastro seguem a curva do voo
			var giro := float(p.get("si_giro", 0.0))
			var tinta := _azul.lerp(_ciano, 0.35) if meu_time else cor
			var lado := d.cross(_olho - o).normalized() * (-1.0 if giro > 0.0 else 1.0)
			var nasce := clampf(voo / 1.2, 0.45, 1.0)
			var pontos := PackedVector3Array()
			var tras := minf(2.6, voo)
			for i in range(5, -1, -1):
				var s := tras * i / 5.0
				var g := -giro * PPM * s * 0.5   # de volta pelo arco
				pontos.append(o - d.rotated(Vector3.UP, -g) * s)
			_fita(pontos, 0.62, tinta, 0.95)
			_placa(o + d * 0.15, d * 1.75 * nasce, lado * 1.05 * nasce, tinta, PRESA, 1.0, 1.0, 0.3 if giro > 0.0 else 0.7)
			_brilho(o + d * 0.75, 0.55, _ciano if meu_time else cor, 0.8)
		"orbe":
			var S: Dictionary = p.get("si_S", {})
			var tinta := _azul.lerp(_ciano, 0.45) if meu_time else cor
			var tam := 1.0 + 0.7 * clampf(1.0 - float(p.get("rng", 0.0)) / maxf(1.0, float(S.get("alcance", 480.0))), 0.0, 1.0)
			var pontos := PackedVector3Array()
			for i in range(4, -1, -1):
				pontos.append(o - d * minf(2.8, voo) * i / 4.0 + Vector3(0, sin(agora * 14.0 + i * 1.3) * 0.06 * i, 0))
			_fita(pontos, tam * 1.25, tinta, 0.9)
			_brilho(o, tam * 2.6, tinta, 0.55)
			_placa(o, _direita * tam * 1.7, _cima * tam * 1.7, tinta, ESFERA, 1.0, 1.0, 0.2)
			for i in 5:
				_faisca(o, tam * 1.05, _ouro if i == 2 else (_ciano if meu_time else cor), i, agora, 0.45)
			var r := float(S.get("raio_area", 72.0)) / PPM
			_placa(onde + Vector3(0, 0.05, 0), Vector3(r * 2.0, 0, 0), Vector3(0, 0, r * 2.0), Color(_azul if meu_time else INIMIGO, 0.55), ANEL, 0.7)


# lobos da Caçada: o Raijin em miniatura, correndo
func _lobinho(i: int, skin: String, p: Dictionary, onde: Vector3, dt: float, agora: float) -> void:
	while _matilha.size() <= i:
		var novo := RAIJIN.new()
		novo.scale = Vector3.ONE * 0.50
		for mi in novo._solidos:
			mi.visible = false   # o cristal e os tambores são só do verdadeiro
		add_child(novo)
		_matilha.append(novo)
	var r = _matilha[i]
	r.vestir_pele(skin)
	r.visible = true
	r.position = onde
	r.rotation.y = atan2(p["vx"], p["vy"])
	r.tocar("run", 1.7)
	r.ap.advance(dt)
	r.definir(0.85, 0.85)
	var d := _dir(atan2(p["vy"], p["vx"]))
	var pontos := PackedVector3Array()
	for n in range(4, -1, -1):
		pontos.append(onde + Vector3(0, 0.55 + 0.07 * n * sin(agora * 11.0 + n * 1.4 + i), 0) - d * minf(2.4, float(p.get("dist", 99.0)) / PPM) * n / 4.0)
	_fita(pontos, 1.0, _azul, 0.9)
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
