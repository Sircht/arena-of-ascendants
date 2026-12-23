extends RefCounted
## Mede sozinho onde termina a cabeça de cada herói, para a barra de vida nascer logo acima dela.
## Serve para qualquer tamanho, forma ou skin, inclusive herói novo: ninguém digita altura à mão.
## Como: pega os pontos da malha presos ao osso da cabeça (cabelo, chifre e chapéu entram; arma,
## capa e braço não), com o herói parado, e guarda o ponto que aparece mais alto na tela em cada
## inclinação de câmera. A conta vale para qualquer lado que o herói olhe, então a barra não
## balança quando ele gira. Medido uma vez por modelo e guardado.
## Onde mudar: ajuste fino por herói em data/nome_jogador.json, altura_placa.ajuste_px.

const OSSOS_CABECA := ["head", "cabeca"]
const GRAU_MIN := 30
const GRAU_MAX := 85
const GRAU_PASSO := 5

static var _guardado := {}   # chave do modelo -> lista de Vector2(distância do eixo, altura), em metros


## Lista de pontos por inclinação. Vazia se o modelo não tem osso de cabeça.
## `raiz` é o nó do herói: as medidas saem na escala dele (a do modelo já entra na conta).
static func medir(chave: String, raiz: Node3D, esqueleto: Skeleton3D, malhas: Array) -> PackedVector2Array:
	if _guardado.has(chave):
		return _guardado[chave]
	var out := PackedVector2Array()
	var pontos := _pontos_da_cabeca(raiz, esqueleto, malhas)
	if not pontos.is_empty():
		for g in range(GRAU_MIN, GRAU_MAX + 1, GRAU_PASSO):
			var c := cos(deg_to_rad(g))
			var s := sin(deg_to_rad(g))
			var melhor := pontos[0]
			var valor := -INF
			for p in pontos:
				var v := p.x * s + p.y * c
				if v > valor:
					valor = v
					melhor = p
			out.append(melhor)
	_guardado[chave] = out
	return out


## Ponto do topo para a inclinação atual da câmera, em graus.
static func escolher(medida: PackedVector2Array, inclinacao: float) -> Vector2:
	if medida.is_empty():
		return Vector2.INF
	return medida[clampi(roundi((inclinacao - GRAU_MIN) / float(GRAU_PASSO)), 0, medida.size() - 1)]


static func _pontos_da_cabeca(raiz: Node3D, sk: Skeleton3D, malhas: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	if sk == null:
		return out
	sk.force_update_all_bone_transforms()
	var base := _ate(sk, raiz)
	for mi: MeshInstance3D in malhas:
		if mi.mesh == null or mi.skin == null:
			continue
		var ossos := {}   # índice no skin -> transformação do ponto até a raiz do herói
		for i in mi.skin.get_bind_count():
			var b := mi.skin.get_bind_bone(i)
			if b < 0:
				b = sk.find_bone(mi.skin.get_bind_name(i))
			if b >= 0 and sk.get_bone_name(b).to_lower() in OSSOS_CABECA:
				ossos[i] = base * sk.get_bone_global_pose(b) * mi.skin.get_bind_pose(i)
		if not ossos.is_empty():
			for s in mi.mesh.get_surface_count():
				_somar_superficie(mi, s, ossos, out)
	return out


static func _somar_superficie(mi: MeshInstance3D, s: int, ossos: Dictionary, out: PackedVector2Array) -> void:
	var a := mi.mesh.surface_get_arrays(s)
	if a.is_empty() or a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null:
		return
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if v.is_empty():
		return
	# formas do corpo ligadas agora (Colosso do Brom cresce por morph, não por escala)
	var formas: Array = []
	var am := mi.mesh as ArrayMesh
	if am != null and am.get_blend_shape_count() > 0:
		var lista := am.surface_get_blend_shape_arrays(s)
		for k in lista.size():
			var forca := mi.get_blend_shape_value(k)
			if absf(forca) > 0.001:
				formas.append([forca, lista[k][Mesh.ARRAY_VERTEX]])
	var relativo := am != null and am.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	var n := b.size() / v.size()
	for i in v.size():
		var forte := i * n
		for k in range(i * n + 1, (i + 1) * n):
			if w[k] > w[forte]:
				forte = k
		if not ossos.has(b[forte]):
			continue
		var p := v[i]
		for f in formas:
			p += float(f[0]) * (f[1][i] if relativo else f[1][i] - v[i])
		p = (ossos[b[forte]] as Transform3D) * p
		out.append(Vector2(Vector2(p.x, p.z).length(), p.y))


static func _ate(n: Node3D, raiz: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != raiz:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t
