extends RefCounted
# Prova de regressão com o GLB real: só troca a malha do fogo, segue a lança e preserva a escala da passiva.
const Visual := preload("res://arena3d/anthares_lamina_3d.gd")


static func rodar(pai: Node) -> Array:
	var erros: Array = []
	var ok := func(c: bool, txt: String) -> void:
		if not c:
			erros.append("Anthares VFX: " + txt)
	var cena := load("res://assets/anthares/3d/anthares.glb") as PackedScene
	if cena == null:
		return ["Anthares VFX: modelo ausente"]
	var corpo := cena.instantiate() as Node3D
	pai.add_child(corpo)
	var esqueletos := corpo.find_children("*", "Skeleton3D", true, false)
	var malhas := corpo.find_children("*", "MeshInstance3D", true, false)
	var aps := corpo.find_children("*", "AnimationPlayer", true, false)
	if esqueletos.is_empty() or aps.is_empty():
		corpo.free()
		return ["Anthares VFX: GLB sem esqueleto ou clipes"]
	var sk := esqueletos[0] as Skeleton3D
	var ap := aps[0] as AnimationPlayer
	var fogo := sk.find_bone("fogo")
	var n := malhas.size()
	var fx := Visual.new()
	corpo.add_child(fx)
	if not fx.montar(sk, malhas):
		corpo.free()
		return ["Anthares VFX: não achou a malha de fogo separada"]
	ok.call(malhas.size() == n - 1, "não removeu apenas o antigo fogo")
	ok.call(corpo.find_child("Anthares_Lanca", true, false) != null, "a lança física sumiu")
	ok.call(corpo.find_child("Anthares_Corpo", true, false) != null, "o corpo sumiu")
	ok.call(not fx.visible, "nasceu aceso")
	var mat := (fx.get_child(0) as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
	var cam := Camera3D.new()
	pai.add_child(cam)
	cam.position = Vector3(0, 9, 8)
	cam.rotation_degrees.x = -50.0
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var antes := 0.0
	for nivel in [1, 2, 3]:
		ap.play("corte_1")
		ap.seek(0.10 * nivel, true)
		sk.set_bone_pose_scale(fogo, Vector3(1.0, 1.0 + 0.32 * nivel, 1.0))
		fx.passo(0.1, float(nivel), 1.0, cam)
		var osso := sk.global_transform * sk.get_bone_global_pose(fogo)
		ok.call(fx.visible, "nível %d invisível" % nivel)
		ok.call(fx.global_position.distance_to(osso.origin) < 0.001, "saiu da base da lança")
		ok.call(fx.global_basis.y.normalized().dot(osso.basis.y.normalized()) > 0.999, "perdeu o eixo da lança")
		ok.call(fx.global_basis.y.length() > antes, "a chama não cresceu")
		antes = fx.global_basis.y.length()
		ok.call(is_equal_approx(float(mat.get_shader_parameter("nivel")), float(nivel)), "nível errado no shader")
	var t := float(mat.get_shader_parameter("relogio"))
	fx.passo(0.0, 3.0, 1.0, cam)
	ok.call(is_equal_approx(float(mat.get_shader_parameter("relogio")), t), "andou durante pausa")
	fx.passo(0.1, 3.0, 0.4, cam)
	ok.call(is_equal_approx(float(mat.get_shader_parameter("forca")), 0.4), "não respeitou opacidade")
	fx.passo(0.1, 3.0, 0.0, cam)
	ok.call(not fx.visible, "apareceu quando oculto")
	fx.passo(0.1, 0.0, 1.0, cam)
	ok.call(not fx.visible, "não apagou no nível zero")
	cam.free()
	corpo.free()
	return erros
