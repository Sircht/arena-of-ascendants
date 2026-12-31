extends RefCounted
# ANIMAÇÕES KAYKIT NOS HERÓIS — reaproveita o anim_geral.glb (KayKit Adventurers 2.0, CC0,
# Rig_Medium_General, o mesmo arquivo que já anima o público) e passa os clipes para o
# esqueleto dos heróis (hips/spine/chest/head/upper_arm/forearm/hand/thigh/shin/foot).
#
# Como funciona: os dois rigs estão em pose T e olham para +Z. Para cada osso mapeado, a
# rotação que o osso do KayKit faz no MUNDO a partir do repouso é aplicada ao osso do herói
# a partir do repouso dele. O comprimento dos ossos do herói não muda; só o quadril ganha
# a descida/subida do KayKit, na escala da altura do quadril de cada um.
# O mapa é por lado do mundo: o KayKit chama de ".l" o braço em +X e os heróis chamam esse
# mesmo braço de ".R". Ossos sem par (capa, corda, flecha) ficam no repouso.
#
# Onde mudar: data/herois_3d.json -> "kaykit": {"die": "Death_A", "hurt": "Hit_A"} por herói,
# e "clipes": {"die": "kaykit/die"} para ligar o nome lógico ao clipe convertido.

const ORIGEM := "res://assets/arena3d/publico_kaykit/anim_geral.glb"
const BIBLIOTECA := "kaykit"
const FPS := 30.0
const MAPA := {
	"hips": "hips", "spine": "spine", "chest": "chest", "head": "head",
	"upperarm.l": "upper_arm.R", "lowerarm.l": "forearm.R", "wrist.l": "hand.R",
	"upperarm.r": "upper_arm.L", "lowerarm.r": "forearm.L", "wrist.r": "hand.L",
	"upperleg.l": "thigh.R", "lowerleg.l": "shin.R", "foot.l": "foot.R",
	"upperleg.r": "thigh.L", "lowerleg.r": "shin.L", "foot.r": "foot.L",
}

static var _origem := {}          # {"rig": PackedScene sem malhas, "anims": {nome: Animation}}
static var _feitas := {}          # "caminho do glb|clipe" -> Animation convertida


static func limpar_cache() -> void:
	_origem.clear()
	_feitas.clear()


static func _achar(n: Node, tipo: String) -> Node:
	if n.is_class(tipo):
		return n
	for c in n.get_children():
		var r := _achar(c, tipo)
		if r != null:
			return r
	return null


static func _carregar_origem() -> bool:
	if not _origem.is_empty():
		return true
	if not ResourceLoader.exists(ORIGEM):
		return false
	var cena = load(ORIGEM)
	if cena == null:
		return false
	var raiz: Node = cena.instantiate()
	var sk := _achar(raiz, "Skeleton3D") as Skeleton3D
	var ap := _achar(raiz, "AnimationPlayer") as AnimationPlayer
	if sk == null or ap == null:
		raiz.free()
		return false
	var anims := {}
	for n in ap.get_animation_list():
		anims[str(n)] = ap.get_animation(n)
	# A conversão só lê os ossos. O cache não deve manter nós órfãos nem
	# as malhas do público durante toda a sessão.
	for filho in sk.get_children():
		filho.free()
	var rig := PackedScene.new()
	var erro := rig.pack(sk)
	raiz.free()
	if erro != OK:
		return false
	_origem = {"rig": rig, "anims": anims}
	return true


## Converte os clipes pedidos e põe na biblioteca "kaykit" do AnimationPlayer do herói.
## pedidos = {"die": "Death_A", "hurt": "Hit_A"}; devolve os nomes lógicos que entraram.
static func adicionar(ap: AnimationPlayer, sk: Skeleton3D, pedidos: Dictionary, chave_cache: String) -> Array:
	var feitos: Array = []
	if ap == null or sk == null or pedidos.is_empty() or not _carregar_origem():
		return feitos
	var lib: AnimationLibrary
	if ap.has_animation_library(BIBLIOTECA):
		lib = ap.get_animation_library(BIBLIOTECA)
	else:
		lib = AnimationLibrary.new()
		ap.add_animation_library(BIBLIOTECA, lib)
	var raiz_ap := ap.get_node_or_null(ap.root_node)
	if raiz_ap == null:
		return feitos
	var prefixo := str(raiz_ap.get_path_to(sk))
	var origem: Skeleton3D
	for logico in pedidos:
		var src := str(pedidos[logico])
		var k := chave_cache + "|" + src
		if not _feitas.has(k):
			var an_src: Animation = _origem["anims"].get(src)
			if an_src == null:
				continue
			if origem == null:
				origem = _origem["rig"].instantiate()
			_feitas[k] = converter(an_src, origem, sk, prefixo)
		if not lib.has_animation(logico):
			lib.add_animation(logico, _feitas[k])
		feitos.append(logico)
	if origem != null:
		origem.free()
	return feitos


# pose local de cada osso da origem no instante t (trilhas de rotação/posição; sem trilha = repouso)
static func _pose_local(an: Animation, sk: Skeleton3D, t: float, trilhas: Dictionary) -> Array:
	var out: Array = []
	for i in sk.get_bone_count():
		var r := sk.get_bone_rest(i)
		var nome := sk.get_bone_name(i)
		var q := r.basis.get_rotation_quaternion()
		var o := r.origin
		if trilhas.has(nome + "#r"):
			q = an.rotation_track_interpolate(trilhas[nome + "#r"], t)
		if trilhas.has(nome + "#p"):
			o = an.position_track_interpolate(trilhas[nome + "#p"], t)
		out.append(Transform3D(Basis(q), o))
	return out


static func _globais(sk: Skeleton3D, locais: Array) -> Array:
	var g: Array = []
	g.resize(sk.get_bone_count())
	for i in sk.get_bone_count():
		g[i] = _global_de(sk, locais, g, i)
	return g


static func _global_de(sk: Skeleton3D, locais: Array, g: Array, i: int) -> Transform3D:
	if g[i] != null:
		return g[i]
	var pai := sk.get_bone_parent(i)
	var t: Transform3D = locais[i] if pai < 0 else _global_de(sk, locais, g, pai) * locais[i]
	g[i] = t
	return t


static func _repouso_global(sk: Skeleton3D) -> Array:
	var locais: Array = []
	for i in sk.get_bone_count():
		var r := sk.get_bone_rest(i)
		locais.append(Transform3D(Basis(r.basis.get_rotation_quaternion()), r.origin))
	return _globais(sk, locais)


## Clipe do KayKit -> clipe no esqueleto `dst` (trilhas "prefixo:osso").
static func converter(an: Animation, src: Skeleton3D, dst: Skeleton3D, prefixo: String) -> Animation:
	var trilhas := {}
	for t in an.get_track_count():
		var osso := an.track_get_path(t).get_concatenated_subnames()
		match an.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				trilhas[osso + "#r"] = t
			Animation.TYPE_POSITION_3D:
				trilhas[osso + "#p"] = t
	var rep_src := _repouso_global(src)
	var rep_dst := _repouso_global(dst)
	# par destino -> origem
	var par := {}
	for s in MAPA:
		var i_s := src.find_bone(s)
		var i_d := dst.find_bone(MAPA[s])
		if i_s >= 0 and i_d >= 0:
			par[i_d] = i_s
	var hs := src.find_bone("hips")
	var hd := dst.find_bone("hips")
	var escala := 1.0
	if hs >= 0 and hd >= 0:
		escala = (rep_dst[hd] as Transform3D).origin.y / maxf(0.01, (rep_src[hs] as Transform3D).origin.y)

	var out := Animation.new()
	out.length = an.length
	out.loop_mode = Animation.LOOP_NONE
	var trilha_rot := {}
	for i_d in par:
		var tr := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(tr, NodePath(prefixo + ":" + dst.get_bone_name(i_d)))
		trilha_rot[i_d] = tr
	var trilha_quadril := -1
	if hd >= 0 and par.has(hd):
		trilha_quadril = out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(trilha_quadril, NodePath(prefixo + ":hips"))

	var quadros := maxi(1, int(ceil(an.length * FPS)))
	for f in quadros + 1:
		var t := minf(an.length, f / FPS)
		var g_src := _globais(src, _pose_local(an, src, t, trilhas))
		var g_dst: Array = []
		g_dst.resize(dst.get_bone_count())
		for i in dst.get_bone_count():   # pais antes dos filhos (ordem do Skeleton3D)
			var pai := dst.get_bone_parent(i)
			var rl := dst.get_bone_rest(i)
			var local := Transform3D(Basis(rl.basis.get_rotation_quaternion()), rl.origin)
			var g_pai: Transform3D = Transform3D.IDENTITY if pai < 0 else g_dst[pai]
			if par.has(i):
				var s: int = par[i]
				var delta: Quaternion = (g_src[s] as Transform3D).basis.get_rotation_quaternion() \
					* (rep_src[s] as Transform3D).basis.get_rotation_quaternion().inverse()
				var q_global: Quaternion = (delta * (rep_dst[i] as Transform3D).basis.get_rotation_quaternion()).normalized()
				var q_local: Quaternion = (g_pai.basis.get_rotation_quaternion().inverse() * q_global).normalized()
				local.basis = Basis(q_local)
				if i == hd:
					var desl: Vector3 = ((g_src[s] as Transform3D).origin - (rep_src[s] as Transform3D).origin) * escala
					var o_global: Vector3 = (rep_dst[i] as Transform3D).origin + desl
					local.origin = o_global if pai < 0 else g_pai.affine_inverse() * o_global
					out.position_track_insert_key(trilha_quadril, t, local.origin)
				out.rotation_track_insert_key(trilha_rot[i], t, q_local)
			g_dst[i] = g_pai * local
	return out
