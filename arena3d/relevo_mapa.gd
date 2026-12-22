extends RefCounted
# RELEVO DO MAPA: platôs, rampas e beiradas, lidos do layout (data/mapas3d/<mapa>.json).
#
#   relevo ....... uma letra por célula: "." chão, "1" platô, "^ v < >" rampa (aponta para onde sobe)
#   relevo_cfg ... altura do platô, grossura da beirada e o quanto se enxerga de baixo para cima
#
# A simulação continua plana (x, y): o relevo entra nela só de dois jeitos, a beirada para o corpo
# (o tiro passa por cima) e quem está embaixo não enxerga quem está longe da beirada no alto.
# O resto é desenho: aqui saem a altura de cada ponto e as malhas do chão, do fog e da zona.

const BEIRADA_MIN := 0.25   # degrau (m) a partir do qual vira beirada que para o corpo

var celula_m := 1.5
var n_col := 0
var n_lin := 0
var plato_m := 1.2
var beirada_m := 0.5
var visao_beirada_m := 2.5
var tem := false                     # o mapa tem algum desnível
var _h := PackedFloat32Array()       # altura no centro de cada célula
var _gx := PackedFloat32Array()      # inclinação para leste (m por m)
var _gz := PackedFloat32Array()      # inclinação para sul


func _init(linhas: Array, cfg: Dictionary, colunas: int, fileiras: int, celula: float) -> void:
	celula_m = celula
	n_col = colunas
	n_lin = fileiras
	plato_m = float(cfg.get("altura_plato_m", 1.2))
	beirada_m = float(cfg.get("beirada_m", 0.5))
	visao_beirada_m = float(cfg.get("visao_beirada_m", 2.5))
	_h.resize(n_col * n_lin)
	_gx.resize(n_col * n_lin)
	_gz.resize(n_col * n_lin)
	if linhas.size() != n_lin:
		return
	var lado := {"^": Vector2i(0, -1), "v": Vector2i(0, 1), "<": Vector2i(-1, 0), ">": Vector2i(1, 0)}
	for j in range(n_lin):
		for i in range(n_col):
			var c: String = linhas[j][i]
			if c == ".":
				continue
			tem = true
			var k := j * n_col + i
			if c == "1":
				_h[k] = plato_m
				continue
			# rampa: conta quantas células iguais há atrás e na frente e reparte a subida
			var d: Vector2i = lado[c]
			var atras := _seguidas(linhas, i, j, -d, c)
			var total := atras + _seguidas(linhas, i, j, d, c) + 1
			_h[k] = plato_m * (atras + 0.5) / total
			_gx[k] = plato_m / (total * celula_m) * d.x
			_gz[k] = plato_m / (total * celula_m) * d.y


func _seguidas(linhas: Array, i: int, j: int, d: Vector2i, c: String) -> int:
	var n := 0
	while true:
		i += d.x
		j += d.y
		if i < 0 or j < 0 or i >= n_col or j >= n_lin or linhas[j][i] != c:
			return n
		n += 1
	return n


# altura do chão (m) no ponto (x, z)
func altura(x: float, z: float) -> float:
	if not tem:
		return 0.0
	var i := floori(x / celula_m + n_col * 0.5)
	var j := floori(z / celula_m + n_lin * 0.5)
	if i < 0 or j < 0 or i >= n_col or j >= n_lin:
		return 0.0
	return _na_celula(i, j, x, z)


func _na_celula(i: int, j: int, x: float, z: float) -> float:
	var k := j * n_col + i
	return _h[k] + _gx[k] * (x - (i + 0.5 - n_col * 0.5) * celula_m) + _gz[k] * (z - (j + 0.5 - n_lin * 0.5) * celula_m)


# maior degrau entre a célula (i, j) e a vizinha do lado d (0 se é liso ou sai do mapa)
func _degrau(i: int, j: int, d: Vector2i) -> float:
	var a := i + d.x
	var b := j + d.y
	if a < 0 or b < 0 or a >= n_col or b >= n_lin:
		return 0.0
	var maior := 0.0
	var meio := Vector2((i + 0.5 - n_col * 0.5) + d.x * 0.5, (j + 0.5 - n_lin * 0.5) + d.y * 0.5) * celula_m
	for s in [-0.47, 0.47]:
		var p: Vector2 = meio + Vector2(d.y, d.x) * celula_m * s
		maior = maxf(maior, absf(_na_celula(i, j, p.x, p.y) - _na_celula(a, b, p.x, p.y)))
	return maior


# beiradas: Rect2 (m) finos em cima de cada degrau, já emendados. Param o corpo, não o tiro.
func beiradas() -> Array:
	var saida: Array = []
	if not tem:
		return saida
	for em_pe in [true, false]:
		var fora := n_col if em_pe else n_lin
		var dentro := n_lin if em_pe else n_col
		for k in range(fora - 1):
			var ini := -1
			for q in range(dentro + 1):
				var ha := false
				if q < dentro:
					ha = (_degrau(k, q, Vector2i(1, 0)) if em_pe else _degrau(q, k, Vector2i(0, 1))) > BEIRADA_MIN
				if ha and ini < 0:
					ini = q
				elif not ha and ini >= 0:
					var linha := (k + 1 - fora * 0.5) * celula_m - beirada_m * 0.5
					var de := (ini - dentro * 0.5) * celula_m
					var comp := (q - ini) * celula_m
					saida.append(Rect2(linha, de, beirada_m, comp) if em_pe else Rect2(de, linha, comp, beirada_m))
					ini = -1
	return saida


# de baixo não se enxerga quem está no alto longe da beirada (o topo tapa); de cima se vê tudo
func visao_livre(de: Vector2, alvo: Vector2) -> bool:
	if not tem or altura(alvo.x, alvo.y) - altura(de.x, de.y) < plato_m * 0.5:
		return true
	var perto := alvo + (de - alvo).limit_length(visao_beirada_m)
	return altura(alvo.x, alvo.y) - altura(perto.x, perto.y) > plato_m * 0.25


# ------------------------------------------------------------------ malhas
# Chão das células que passam em `usa(i, j)`: um quadrado por célula, com paredes de rocha nos
# degraus e na costa. UV cobre o mapa todo (0 a 1); a cor vermelha marca a parede (1) para o shader.
# `fundo(i, j)` diz até onde desce a parede quando a vizinha não é chão desta malha.
func malha(usa: Callable, sobe: float, com_paredes: bool, fundo: Callable) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var cor := PackedColorArray()
	var tam := Vector2(n_col, n_lin) * celula_m
	for j in range(n_lin):
		for i in range(n_col):
			if not usa.call(i, j):
				continue
			var x0 := (i - n_col * 0.5) * celula_m
			var z0 := (j - n_lin * 0.5) * celula_m
			var x1 := x0 + celula_m
			var z1 := z0 + celula_m
			var q := [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]
			var p: Array = []
			for c: Vector2 in q:
				p.append(Vector3(c.x, _na_celula(i, j, c.x, c.y) + sobe, c.y))
			var k := j * n_col + i
			var cima := Vector3(-_gx[k], 1.0, -_gz[k]).normalized()
			for a in [0, 1, 2, 0, 2, 3]:
				v.append(p[a])
				n.append(cima)
				uv.append(q[a] / tam + Vector2(0.5, 0.5))
				cor.append(Color(0, 0, 0))
			for lado in [[Vector2i(0, -1), 1, 0], [Vector2i(1, 0), 2, 1], [Vector2i(0, 1), 3, 2], [Vector2i(-1, 0), 0, 3]]:
				var d: Vector2i = lado[0]
				var a := i + d.x
				var b := j + d.y
				var e: Vector3 = p[lado[1]]
				var f: Vector3 = p[lado[2]]
				var be := 0.0
				var bf := 0.0
				if a >= 0 and b >= 0 and a < n_col and b < n_lin and usa.call(a, b):
					be = _na_celula(a, b, e.x, e.z) + sobe
					bf = _na_celula(a, b, f.x, f.z) + sobe
				elif com_paredes:
					be = float(fundo.call(a, b))
					bf = be
				else:
					continue
				if e.y - be < 0.01 and f.y - bf < 0.01:
					continue
				var baixo_e := Vector3(e.x, minf(be, e.y), e.z)
				var baixo_f := Vector3(f.x, minf(bf, f.y), f.z)
				for ponto: Vector3 in [e, f, baixo_f, e, baixo_f, baixo_e]:
					v.append(ponto)
					n.append(Vector3(d.x, 0, d.y))
					uv.append(Vector2(ponto.x, ponto.z) / tam + Vector2(0.5, 0.5))
					cor.append(Color(1, 0, 0))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = cor
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# manto: o mapa inteiro coberto por uma pele que segue o relevo, `y` metros acima do chão.
# É o que o fog e o escurecimento da zona usam no lugar de um plano reto.
func malha_manto(y: float) -> ArrayMesh:
	return malha(func(_i: int, _j: int) -> bool: return true, y, false, func(_i: int, _j: int) -> float: return 0.0)
