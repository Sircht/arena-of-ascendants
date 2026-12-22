extends RefCounted
# Asas e halo modulares do Atlas Alpha (arena3d/pecas_atlas.gd): só a Alpha tem, saem apagando o campo
# do JSON, seguem o torso, nunca passam do limite medido e somem na morte. A prova completa, triângulo
# por triângulo, é ferramentas/atlas/medir_pecas.py; aqui fica a guarda rápida. Devolve problemas.

const Pecas := preload("res://arena3d/pecas_atlas.gd")
const Skins := preload("res://nucleo/skins_atlas.gd")
const BRACOS := ["ombro_dir", "ombro_esq", "cotovelo_dir", "cotovelo_esq", "punho_dir", "punho_esq", "cabeca"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Peças do Atlas: " + s)
	for skin in ["", "beta", "alpha"]:
		var v = load("res://arena3d/heroi_visual_3d.gd").new()
		sim.add_child(v)
		v.configurar("atlas", "", skin)
		if (v._pecas_atlas != null) != (skin == "alpha"):
			falha.call("só a Alpha usa asas e halo, veio errado em '%s'" % skin)
		if skin == "alpha" and v._pecas_atlas != null:
			_alpha(v, falha)
		v.free()
	# modular: sem os campos no JSON a Alpha é exatamente o corpo aprovado
	var limpa: Dictionary = Skins.skin("alpha").duplicate()
	limpa.erase("asas")
	limpa.erase("halo")
	var corpo: Node = load(Skins.modelo("alpha")).instantiate()
	var esq: Skeleton3D = corpo.find_children("*", "Skeleton3D", true, false)[0]
	if Pecas.new().montar(limpa, esq):
		falha.call("sem os campos asas e halo ainda prendeu peça")
	corpo.free()
	return problemas


static func _alpha(v, falha: Callable) -> void:
	var p = v._pecas_atlas
	var esq: Skeleton3D = v.esqueleto
	var h: Dictionary = Pecas.config()["halo"]
	if p._anexo.bone_name != "torso" or p.malhas.size() != 2:
		falha.call("devia ter duas malhas presas ao osso torso")
	for mi in p.malhas:
		if not mi in v.malhas:
			falha.call("peça fora da lista do herói: não pisca nem fica transparente junto")
	# limites: mola com alvo absurdo e quadro longo não passa de 0..1
	for i in range(40):
		p._vel = 90.0 if i % 2 == 0 else -90.0
		p.passo(0.05, "golpe:ult", true)
		if p.abertura < 0.0 or p.abertura > 1.0 or p.recuo < 0.0 or p.recuo > 1.0:
			falha.call("abertura ou recuo passou do limite medido")
			break
	for clipe in ["idle", "run", "attack_dir", "attack_esq", "attack_marretada", "q", "e", "ult", "dash", "dash_fim", "parar", "hurt", "stun"]:
		v.ap.play(clipe)
		for k in range(9):
			v.ap.seek(v.ap.get_animation(clipe).length * k / 8.0, true)
			for ab in [0.0, 0.5, 1.0]:
				p.abertura = ab
				p.recuo = 1.0
				p.aplicar()
				var tronco: Transform3D = esq.get_bone_global_pose(esq.find_bone("torso")).affine_inverse()
				var globo: Vector3 = tronco * esq.get_bone_global_pose(p._osso_globo).origin
				if p._halo.position.distance_to(globo) < float(h["raio_globo_m"]) - 0.001:
					falha.call("halo encosta no globo em " + clipe)
				for b in range(p._esq.get_bone_count()):
					if not p._esq.get_bone_name(b).begins_with("pena"):
						continue
					var pena: Vector3 = p._esq.get_bone_global_pose(b).origin
					for osso in BRACOS:
						if pena.distance_to(tronco * esq.get_bone_global_pose(esq.find_bone(osso)).origin) < 0.45:
							falha.call("asa perto demais de %s em %s" % [osso, clipe])
							return
	for i in range(20):
		p.passo(0.05, "die", false)
	if p._anexo.visible:
		falha.call("asas e halo continuam depois da morte")
	p.passo(0.5, "idle", true)
	if not p._anexo.visible:
		falha.call("asas e halo não voltam ao renascer")
