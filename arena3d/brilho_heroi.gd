extends RefCounted
## Chamas acesas no corpo do herói (velas e lanterna do Mori): um halo pintado preso ao osso.
## Só desenho, sem luz de verdade na cena. Quais, onde, cor e tamanho: data/herois_3d.json, lista "brilhos" do herói:
##   osso, pos_m [x, y, z] no modelo em pé, raio_m, cor (com opacidade), pulso, papel ("" sempre, "chama" apaga
##   enquanto a passiva recarrega, "lanterna" apaga quando ela está no chão)

const SHADER := preload("res://shaders/brilho_vela.gdshader")

static var _quadro: QuadMesh

var _acesos: Array = []   # {mat, no, papel, forca}


## Um halo solto (o corpo prende no osso; a lanterna no chão usa o mesmo).
static func criar(cor: Color, raio_m: float, pulso := 0.12) -> MeshInstance3D:
	if _quadro == null:
		_quadro = QuadMesh.new()
		_quadro.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("pulso", pulso)
	mat.set_shader_parameter("fase", raio_m * 37.0)
	mat.render_priority = 2
	var mi := MeshInstance3D.new()
	mi.mesh = _quadro
	mi.material_override = mat
	mi.scale = Vector3.ONE * raio_m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func montar(lista: Array, esqueleto: Skeleton3D) -> void:
	_acesos.clear()
	if esqueleto == null:
		return
	for b in lista:
		var osso := esqueleto.find_bone(str(b.get("osso", "")))
		if osso < 0:
			push_warning("brilhos: osso que não existe: " + str(b.get("osso", "")))
			continue
		var anexo := BoneAttachment3D.new()
		anexo.bone_name = str(b["osso"])
		esqueleto.add_child(anexo)
		var p: Array = b.get("pos_m", [0, 0, 0])
		var halo := criar(Color(str(b.get("cor", "ffb452cc"))), float(b.get("raio_m", 0.5)), float(b.get("pulso", 0.12)))
		halo.position = esqueleto.get_bone_global_rest(osso).affine_inverse() * Vector3(p[0], p[1], p[2])
		anexo.add_child(halo)
		_acesos.append({"mat": halo.material_override, "no": halo, "papel": str(b.get("papel", "")), "forca": -1.0})


## `opacidade` 0..1 acompanha a transparência do corpo; `papeis` = papel -> força.
func passo(opacidade: float, papeis: Dictionary, dt: float) -> void:
	for a in _acesos:
		var alvo := opacidade * float(papeis.get(a["papel"], 1.0))
		var f: float = alvo if a["forca"] < 0.0 else move_toward(a["forca"], alvo, dt * 3.0)
		if f == a["forca"]:
			continue
		a["forca"] = f
		(a["no"] as Node3D).visible = f > 0.01
		(a["mat"] as ShaderMaterial).set_shader_parameter("forca", f)
