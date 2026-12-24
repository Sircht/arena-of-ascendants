extends RefCounted
# PONTES DA DISPUTA DAS RUNAS: madeira envelhecida com vigas, travessas e postes entalhados.
# Cada ponte é UMA malha com UM material (shaders/ponte_runas.gdshader): entalhe, cravo e ferro já vêm pintados
# em assets/arena3d/runas/ponte_entalhada.png (ferramentas/mapa/pintar_pontes.py), então não gastam triângulo.
# O tabuleiro cobre exatamente onde dá para andar; poste e corrimão ficam do lado de fora.
# ONDE MUDAR: medidas nas constantes; a cor da madeira está em pintar_pontes.py.

const FOLHA := 1024.0            # lado da imagem (px)
const PX_M := 128.0              # pixels da imagem por metro de tábua
# lugar de cada peça na imagem (px): o mesmo LUGAR de pintar_pontes.py
const TRANCA := Rect2(0, 512, 1024, 128)
const RUNAS := Rect2(0, 640, 1024, 128)
const POSTE := Rect2(0, 768, 128, 256)
const TOPO := Rect2(128, 768, 128, 128)
const FERRO := Rect2(128, 896, 128, 128)
const LISA := Rect2(256, 768, 512, 256)
const LUZ := 0.0                 # alfa do vértice: 0 acende (lanterna), 1 é madeira

const VIGA_M := 0.62             # largura da viga entalhada
const TABUA_M := 0.46            # largura média da tábua
const VAO_M := 3.9               # maior vão de tábua entre duas vigas (a imagem tem 4 m)
const POSTE_M := 0.46
const ALTURA_POSTE_M := 1.05

var _st: SurfaceTool
var _rng := RandomNumberGenerator.new()


# comp = metros ao longo do caminho (eixo x da malha), larg = de um lado ao outro (eixo z)
func malha(comp: float, larg: float, semente: int) -> ArrayMesh:
	_rng.seed = semente
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# vigas ao longo do caminho: as duas da beira e as do meio, que dividem os vãos
	var vaos := maxi(1, int(ceil((larg - VIGA_M) / (VAO_M + VIGA_M))))
	var vao := (larg - VIGA_M) / vaos
	for k in range(vaos + 1):
		var z := -larg * 0.5 + VIGA_M * 0.5 + k * vao
		var beira := k == 0 or k == vaos
		_viga(Vector3(0, 0.085 if beira else 0.075, z), comp, VIGA_M, 0.5 if beira else 0.3, false, TRANCA, k * 0.37)
	# soleiras: uma travessa de runas em cada ponta, encostada na ilha
	for k in range(vaos):
		var z := -larg * 0.5 + VIGA_M * 0.5 + (k + 0.5) * vao
		for lado in [-1.0, 1.0]:
			_viga(Vector3(lado * (comp - VIGA_M) * 0.5, 0.08, z), vao - VIGA_M, VIGA_M, 0.4, true, RUNAS, k * 0.25 + (0.5 if lado > 0 else 0.0))
		_tabuas(z, vao - VIGA_M, comp - VIGA_M * 2.0)
	for lado in [-1.0, 1.0]:
		_guarda(lado * (larg * 0.5 + POSTE_M * 0.5 + 0.05), comp)
	_st.index()
	return _st.commit()


# tábuas atravessadas entre duas vigas, cada uma com largura, altura e folga um pouco diferentes
func _tabuas(z: float, vao: float, comp: float) -> void:
	var n := maxi(1, roundi(comp / TABUA_M))
	var cortes := [0.0]
	for i in range(n):
		cortes.append(cortes[i] + _rng.randf_range(0.82, 1.18))
	var escala: float = comp / float(cortes[n])
	for i in range(n):
		var a: float = -comp * 0.5 + float(cortes[i]) * escala
		var b: float = -comp * 0.5 + float(cortes[i + 1]) * escala
		var linha := _rng.randi_range(0, 7)
		var uv := Rect2(512.0 * _rng.randi_range(0, 1), linha * 64.0 + 1.0, 512.0, 62.0)
		var t := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.006, 0.006)) * Basis(Vector3.BACK, _rng.randf_range(-0.03, 0.03)),
			Vector3((a + b) * 0.5, _rng.randf_range(0.02, 0.05), z))
		var tom := _rng.randf_range(0.86, 1.10)
		_caixa(t, Vector3(b - a - 0.035, 0.16, vao - 0.03), uv, true, Color(tom, tom, tom), 0.03)


# viga com o topo entalhado e cintas de ferro nas pontas e nas emendas. em_z = deitada de um lado ao outro
func _viga(topo: Vector3, comp: float, larg: float, alt: float, em_z: bool, desenho: Rect2, desloca: float) -> void:
	var partes := maxi(1, int(ceil(comp / 5.0)))
	var peca := comp / partes
	var giro := Basis(Vector3.UP, -PI * 0.5) if em_z else Basis.IDENTITY
	var px := peca / larg * desenho.size.y      # o desenho mantém a proporção na largura da viga
	for i in range(partes):
		var x := -comp * 0.5 + (i + 0.5) * peca
		# o começo do desenho cai num múltiplo de meio losango, para a runa não sair cortada
		var ini := fposmod(roundf((desloca + i * 0.31) * 8.0) * 128.0, 1024.0)
		var uv := Rect2(ini, desenho.position.y, px, desenho.size.y)
		_caixa(Transform3D(giro, topo + giro * Vector3(x, 0, 0)), Vector3(peca - 0.02, alt, larg), uv, false, Color.WHITE, 0.045)
	for i in range(partes + 1):
		if em_z and i in [0, partes]:
			continue
		var x := clampf(-comp * 0.5 + i * peca, -comp * 0.5 + 0.13, comp * 0.5 - 0.13)
		_caixa(Transform3D(giro, topo + giro * Vector3(x, 0.022, 0)), Vector3(0.24, alt * 0.9, larg + 0.05), FERRO, true, Color.WHITE, 0.02)


# postes entalhados nas pontas (com lanterna) e no meio, ligados por um corrimão que encaixa neles
func _guarda(z: float, comp: float) -> void:
	var n := maxi(1, roundi((comp - 1.0) / 3.2))
	var passo := (comp - 0.9) / n
	for i in range(n + 1):
		var x := -(comp - 0.9) * 0.5 + i * passo
		var ponta := i == 0 or i == n
		var alt := ALTURA_POSTE_M * (1.0 if ponta else 0.82)
		var t := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05)), Vector3(x, alt, z))
		_poste(t, POSTE_M * (1.0 if ponta else 0.86), alt + 0.75)
		if ponta:
			_lanterna(Vector3(x, alt + 0.13, z))
	for i in range(n):
		var x := -(comp - 0.9) * 0.5 + (i + 0.5) * passo
		_caixa(Transform3D(Basis.IDENTITY, Vector3(x, 0.68, z)), Vector3(passo - POSTE_M * 0.8, 0.15, 0.20),
			Rect2(LISA.position + Vector2(0, 40.0 * (i % 4)), Vector2(minf(passo * PX_M, LISA.size.x), 40)), false, Color(1.08, 1.06, 1.02), 0.04)
		# travessa de baixo: liga os pés dos postes do lado de fora, sobre o vazio
		_caixa(Transform3D(Basis.IDENTITY, Vector3(x, -0.42, z)), Vector3(passo - POSTE_M * 0.8, 0.20, 0.24),
			Rect2(LISA.position + Vector2(0, 180), Vector2(256, 40)), false, Color(0.74, 0.72, 0.72), 0.04)


func _poste(t: Transform3D, l: float, alt: float) -> void:
	# as quatro faces mostram o entalhe; o que passa para baixo do chão repete a madeira lisa
	var h := l * 0.5
	var corpo := minf(alt, l * 2.0)
	for k in range(4):
		var b := t.basis * Basis(Vector3.UP, k * PI * 0.5)
		var n := b * Vector3(0, 0, 1)
		var v := func(x: float, y: float) -> Vector3: return t.origin + b * Vector3(x, y, h)
		_quad([v.call(-h, 0.0), v.call(h, 0.0), v.call(h, -corpo), v.call(-h, -corpo)], n, POSTE, [1.05, 1.05, 0.72, 0.72])
		if alt > corpo:
			_quad([v.call(-h, -corpo), v.call(h, -corpo), v.call(h, -alt), v.call(-h, -alt)], n,
				Rect2(LISA.position, Vector2(64, 128)), [0.72, 0.72, 0.4, 0.4])
	# cinta de ferro e chapéu, um pouco mais largos que o corpo
	_caixa(t.translated_local(Vector3(0, -l * 0.02, 0)), Vector3(l + 0.06, 0.10, l + 0.06), FERRO, false, Color.WHITE, 0.02)
	_caixa(t.translated_local(Vector3(0, 0.10, 0)), Vector3(l + 0.12, 0.10, l + 0.12), TOPO, false, Color(1.1, 1.08, 1.04), 0.05)


# lanterna de cristal âmbar: acende pela cor do vértice, sem luz da cena
func _lanterna(p: Vector3) -> void:
	var raio := 0.15
	var topo := p + Vector3(0, 0.34, 0)
	for k in range(6):
		var a := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * raio
		var b := Vector3(cos(TAU * (k + 1) / 6.0), 0, sin(TAU * (k + 1) / 6.0)) * raio
		var meio := Vector3(0, 0.15, 0)
		var n := (a + b).normalized()
		_tri([p + a * 0.6, p + a + meio, p + b + meio], n, Color(0.90, 0.26, 0.04, LUZ))
		_tri([p + a * 0.6, p + b + meio, p + b * 0.6], n, Color(0.90, 0.26, 0.04, LUZ))
		_tri([p + a + meio, topo, p + b + meio], (n + Vector3.UP).normalized(), Color(1.0, 0.48, 0.12, LUZ))


# caixa com quina chanfrada, sem o fundo. A origem de t é o MEIO DO TOPO. O desenho corre no x, ou no z quando ao_longo_z.
func _caixa(t: Transform3D, tam: Vector3, uv: Rect2, ao_longo_z: bool, tom: Color, quina: float) -> void:
	var hx := tam.x * 0.5
	var hz := tam.z * 0.5
	var fora := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var para_uv := func(p: Vector3) -> Vector2:
		var f := Vector2(p.x / tam.x + 0.5, p.z / tam.z + 0.5)
		if ao_longo_z:
			f = Vector2(f.y, f.x)
		return (uv.position + f * uv.size) / FOLHA
	for k in range(4):
		var a: Vector3 = fora[k]
		var b: Vector3 = fora[(k + 1) % 4]
		var qa := a - Vector3(signf(a.x), 0, signf(a.z)) * quina
		var qb := b - Vector3(signf(b.x), 0, signf(b.z)) * quina
		var desce := Vector3(0, -quina, 0)
		var fundo := Vector3(0, -tam.y, 0)
		var n := ((a + b) * Vector3(absf(b.z - a.z), 0, absf(b.x - a.x))).normalized()
		var claro := Color(tom.r * 1.16, tom.g * 1.14, tom.b * 1.10)
		# quina: pega a luz
		_vert4(t, [qa, qb, b + desce, a + desce], (n + Vector3.UP).normalized(),
			[para_uv.call(qa), para_uv.call(qb), para_uv.call(b), para_uv.call(a)], [claro, claro, tom, tom])
		# lado: o mesmo desenho escorrido, escurecendo para baixo
		var dobra := minf(tam.y, tam.z * 0.9 if absf(n.z) > 0.5 else tam.x * 0.9)
		var ia := a - n * dobra
		var ib := b - n * dobra
		var pe := Color(tom.r * 0.42, tom.g * 0.42, tom.b * 0.48)
		_vert4(t, [a + desce, b + desce, b + fundo, a + fundo], n,
			[para_uv.call(a), para_uv.call(b), para_uv.call(ib), para_uv.call(ia)], [tom, tom, pe, pe])
		fora[k] = a
	var q := Vector3(quina, 0, quina)
	_vert4(t, [fora[0] + q, fora[1] + Vector3(-quina, 0, quina), fora[2] - q, fora[3] + Vector3(quina, 0, -quina)], Vector3.UP,
		[para_uv.call(fora[0] + q), para_uv.call(fora[1] + Vector3(-quina, 0, quina)), para_uv.call(fora[2] - q), para_uv.call(fora[3] + Vector3(quina, 0, -quina))],
		[tom, tom, tom, tom])


func _vert4(t: Transform3D, p: Array, n: Vector3, uv: Array, c: Array) -> void:
	var nn := (t.basis * n).normalized()
	for k in _ordem(t * (p[0] as Vector3), t * (p[1] as Vector3), t * (p[2] as Vector3), nn):
		_st.set_normal(nn)
		_st.set_uv(uv[k])
		_st.set_color(c[k])
		_st.add_vertex(t * (p[k] as Vector3))


func _quad(p: Array, n: Vector3, uv: Rect2, tons: Array) -> void:
	var o := uv.position / FOLHA
	var s := uv.size / FOLHA
	_vert4(Transform3D.IDENTITY, p, n, [o, o + Vector2(s.x, 0), o + s, o + Vector2(0, s.y)],
		tons.map(func(v: float) -> Color: return Color(v, v, v)))


func _tri(p: Array, n: Vector3, c: Color) -> void:
	var ordem := [0, 1, 2] if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) < 0.0 else [0, 2, 1]
	for k in ordem:
		_st.set_normal(n)
		_st.set_uv(Vector2.ZERO)
		_st.set_color(c)
		_st.add_vertex(p[k])


# a face da frente, no Godot, é a que gira no sentido do relógio
static func _ordem(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> Array:
	return [0, 1, 2, 0, 2, 3] if (b - a).cross(c - a).dot(n) < 0.0 else [0, 2, 1, 0, 3, 2]
