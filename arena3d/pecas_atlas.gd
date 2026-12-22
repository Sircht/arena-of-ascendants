extends RefCounted
## Asas e halo das skins Alpha (Atlas e Valeron): peças soltas, em GLB próprio, presas ao tronco do corpo aprovado.
## Só desenho: não muda alcance, dano nem colisão.
## Quais peças cada skin usa: data/skins_atlas.json (campos asas e halo). Sem os campos, nada é preso.
## Ângulos, abertura por ação e posição do halo: data/pecas_atlas.json, ou o arquivo do campo "pecas" da skin
## (Valeron: data/pecas_valeron.json, que também diz o nome dos ossos do corpo dele).

const CONFIG := "res://data/pecas_atlas.json"
const LADOS := {"dir": 1.0, "esq": -1.0}

static var _arquivos: Dictionary = {}   # caminho -> números lidos

var cfg: Dictionary = {}      # números da skin montada

var malhas: Array = []        # entram na lista do herói: piscar, contorno, transparência e sombra
var abertura := 0.35          # 0 fechada, 1 aberta
var recuo := 0.2              # 0 no lugar, 1 asa toda jogada para trás
var afasta := 0.0             # 0 junto do corpo, 1 asa solta para trás (só skins com "afasta_m")
var _vel := 0.0
var _vel_recuo := 0.0
var _t := 0.0
var _vida := 1.0              # some na morte: o corpo desmonta e as peças se apagam
var _anexo: BoneAttachment3D
var _corpo: Skeleton3D
var _osso_tronco := -1
var _osso_cabeca := -1
var _osso_globo := -1
var _esq: Skeleton3D
var _halo: Node3D
var _ossos: Array = []        # [osso, descanso, lado, parte (0 braço 1, 1 braço 2, 2 pena), índice da pena]


static func config(caminho := CONFIG) -> Dictionary:
	if not _arquivos.has(caminho):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
		_arquivos[caminho] = d if d is Dictionary else {}
	return _arquivos[caminho]


## Prende as peças da skin no esqueleto do corpo. Devolve false se a skin não tem peça nenhuma.
func montar(skin: Dictionary, corpo: Skeleton3D) -> bool:
	cfg = config(str(skin.get("pecas", CONFIG)))
	var nomes: Dictionary = cfg.get("ossos", {})
	var tronco := str(nomes.get("tronco", "torso"))
	if corpo == null or corpo.find_bone(tronco) < 0:
		return false
	var asas := _peca(str(skin.get("asas", "")))
	_halo = _peca(str(skin.get("halo", "")))
	if asas == null and _halo == null:
		return false
	_corpo = corpo
	_osso_tronco = corpo.find_bone(tronco)
	_osso_cabeca = corpo.find_bone(str(nomes.get("cabeca", "cabeca")))
	_osso_globo = maxi(corpo.find_bone("esfera"), corpo.find_bone("esfera_2"))   # o importador pode renomear
	_anexo = BoneAttachment3D.new()
	_anexo.name = "PecasAtlas"
	_anexo.bone_name = tronco
	corpo.add_child(_anexo)
	for p in [asas, _halo]:
		if p != null:
			_anexo.add_child(p)
			malhas.append_array((p as Node3D).find_children("*", "MeshInstance3D", true, false))
	if asas != null:
		_esq = asas.find_children("*", "Skeleton3D", true, false)[0]
		_achar_ossos()
	aplicar()
	return true


func _peca(caminho: String) -> Node3D:
	if caminho == "" or not ResourceLoader.exists(caminho):
		return null
	return (load(caminho) as PackedScene).instantiate() as Node3D


func _achar_ossos() -> void:
	for lado in LADOS:
		for par in [["asa_", 0], ["asa2_", 1]]:
			var b := _esq.find_bone(par[0] + lado)
			_ossos.append([b, _esq.get_bone_rest(b).basis.get_rotation_quaternion(), LADOS[lado], par[1], 0])
		var i := 0
		while _esq.find_bone("pena%d_%s" % [i + 1, lado]) >= 0:
			var b := _esq.find_bone("pena%d_%s" % [i + 1, lado])
			var no_braco1 := _esq.get_bone_name(_esq.get_bone_parent(b)).begins_with("asa_")
			_ossos.append([b, _esq.get_bone_rest(b).basis.get_rotation_quaternion(), LADOS[lado], 2 if no_braco1 else 3, i])
			i += 1


## Um quadro: a asa persegue a abertura da ação com mola; parado, respira; o halo flutua e gira.
func passo(dt: float, estado: String, vivo: bool) -> void:
	if _anexo == null or dt <= 0.0:
		return
	_t += dt
	var c: Dictionary = cfg.get("asas", {})
	var alvo := float((c.get("abertura", {}) as Dictionary).get(estado, 0.35))
	var alvo_recuo := float((c.get("recuo", {}) as Dictionary).get(estado, 0.2))
	if estado == "idle" or estado == "run":
		alvo += sin(_t * TAU * float(c.get("respiro_hz", 0.28))) * float(c.get("respiro", 0.07))
	var w := TAU * float(c.get("frequencia_hz", 1.7))
	var z := float(c.get("amortecimento", 0.62))
	var n := maxi(1, ceili(dt / 0.016))
	for k in range(n):
		var h := dt / n
		_vel += ((alvo - abertura) * w * w - 2.0 * z * w * _vel) * h
		_vel_recuo += ((alvo_recuo - recuo) * w * w - 2.0 * z * w * _vel_recuo) * h
		# o limite é a garantia de que nada encosta no corpo (medido em ferramentas/atlas/medir_pecas.py)
		abertura = clampf(abertura + _vel * h, 0.0, 1.0)
		recuo = clampf(recuo + _vel_recuo * h, 0.0, 1.0)
	_vida = move_toward(_vida, 1.0 if vivo else 0.0, dt / maxf(0.05, float(c.get("some_na_morte_s", 0.35))))
	# sem mola: chega suave e nunca passa do ponto, para sair da frente dos braços a tempo
	var alvo_afasta := float((c.get("afasta", {}) as Dictionary).get(estado, 0.0))
	afasta = lerpf(afasta, alvo_afasta, 1.0 - exp(-dt * float(c.get("afasta_hz", 14.0))))
	aplicar()


## Põe os ossos na pose de abertura e recuo atuais.
func aplicar() -> void:
	if _anexo == null:
		return
	_anexo.visible = _vida > 0.01
	_anexo_escala()
	if _esq != null:
		var c: Dictionary = cfg["asas"]
		var f: Dictionary = c["fechada"]
		var a: Dictionary = c["aberta"]
		# diferença entre a pose de agora e a aberta (o descanso do GLB)
		var k := 1.0 - abertura
		var d1 := k * (float(f["braco1"]) - float(a["braco1"]))
		var d2 := k * (float(f["braco2"]) - float(a["braco2"]))
		var tras := deg_to_rad(float(c.get("batida_graus", 9.0)) * recuo)
		var solta := _quanto_afasta(c)
		for o in _ossos:
			var g := d1
			match int(o[3]):
				1: g = d2 - d1
				2, 3:
					var i := int(o[4])
					g = k * (float(f["penas"][i]) - float(a["penas"][i])) - (d1 if int(o[3]) == 2 else d2)
			var q: Quaternion = o[1] * Quaternion(Vector3.BACK, deg_to_rad(g))
			if int(o[3]) == 0:
				q = Quaternion(Vector3.UP, tras * float(o[2])) * q
				if c.has("afasta_m"):
					var m: Array = c["afasta_m"]
					_esq.set_bone_pose_position(int(o[0]), _esq.get_bone_rest(int(o[0])).origin + Vector3(float(m[0]) * float(o[2]), float(m[1]), float(m[2])) * solta)
			_esq.set_bone_pose_rotation(int(o[0]), q)
	if _halo != null:
		var h: Dictionary = cfg["halo"]
		var tronco := _corpo.get_bone_global_pose(_osso_tronco).affine_inverse()
		var cabeca := tronco * _corpo.get_bone_global_pose(_osso_cabeca)
		var lugar := Transform3D(cabeca.basis.orthonormalized(), cabeca * Vector3(0.0, float(h["acima_m"]), float(h["frente_m"])))
		if _osso_globo >= 0:   # só o Atlas carrega o globo: o aro desvia dele
			lugar = _lugar_do_halo(cabeca, tronco * _corpo.get_bone_global_pose(_osso_globo).origin, h)
		lugar.origin += lugar.basis.y * (0.5 + 0.5 * sin(_t * TAU * float(h["flutua_hz"]))) * float(h["flutua_m"])
		_halo.transform = Transform3D(lugar.basis * Basis(Vector3.UP, fmod(deg_to_rad(float(h["giro_graus_s"])) * _t, TAU)) \
			* Basis.from_scale(Vector3.ONE * maxf(_vida, 0.01)), lugar.origin)


## A asa sai da frente quando a ação pede ou quando a cabeça tomba para trás (Q, R e Shift do Valeron).
## A conta usa a pose do quadro, então vale também na mistura entre dois clipes.
func _quanto_afasta(c: Dictionary) -> float:
	if not c.has("afasta_m") or _osso_cabeca < 0:
		return 0.0
	var faixa: Array = c["afasta_cabeca"]
	var tomba := -(_corpo.get_bone_global_pose(_osso_tronco).basis.inverse() * _corpo.get_bone_global_pose(_osso_cabeca).basis.y).normalized().z
	return maxf(afasta, smoothstep(float(faixa[0]), float(faixa[1]), tomba))


## Acima da cabeça. Se o globo chega perto, o aro inclina na direção dele até passar por fora.
static func _lugar_do_halo(cabeca: Transform3D, globo: Vector3, h: Dictionary) -> Transform3D:
	var c := cabeca * Vector3(0.0, float(h["acima_m"]), float(h["frente_m"]))
	var raio := float(h["raio_m"])
	var folga := float(h["raio_globo_m"])
	var cima := cabeca.basis.y.normalized()
	var fora := (c - globo).normalized()
	if (c - globo).length() < folga:
		c = globo + fora * folga
	var livre := func(n: Vector3) -> bool:
		var v := c - globo
		var a := n.dot(v)
		return Vector2(a, (v - n * a).length() - raio).length() >= folga
	var n := cima
	if not livre.call(cima):
		var de := 0.0
		var ate := 1.0
		for i in range(12):
			var meio := (de + ate) * 0.5
			if livre.call(cima.lerp(fora, meio).normalized()):
				ate = meio
			else:
				de = meio
		n = cima.lerp(fora, ate).normalized()
	var x := cabeca.basis.x.normalized()
	var z := x.cross(n).normalized()
	return Transform3D(Basis(n.cross(z), n, z), c)


func _anexo_escala() -> void:
	# na morte cada lâmina encolhe para dentro da junta dela, sem varrer o corpo que cai
	if _esq == null:
		return
	for o in _ossos:
		if int(o[3]) >= 2:
			_esq.set_bone_pose_scale(int(o[0]), Vector3.ONE * maxf(_vida, 0.01))
