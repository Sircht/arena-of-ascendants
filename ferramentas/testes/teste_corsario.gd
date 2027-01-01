extends SceneTree
## godot --headless --script res://ferramentas/testes/teste_corsario.gd
const Visual := preload("res://arena3d/heroi_visual_3d.gd")
const Skins := preload("res://nucleo/skins_heroi.gd")
const Lutador := preload("res://nucleo/lutador.gd")

func _initialize():
	_verificar.call_deferred()

func _verificar():
	var v := Visual.new()
	root.add_child(v)
	var m := Lutador.new()
	m.cls = "brom"
	assert(Skins.equipada("brom", {}) == "")
	assert(Skins.equipada("brom", {"equip":{"skin_brom":"skin_brom_corsario"}}) == "corsario")
	assert(v.configurar("brom", "", "corsario"))
	assert(v._mare != null and v._aura == null)
	assert(v.esqueleto.get_bone_count() == 34 and v._colosso_no_glb())
	for seq in ["atk1", "atk3", "q1", "roar1", "ult1"]:
		if seq == "ult1":
			m.rage_t = 8.0
		m.seq = [seq]
		m.seq_t = 0.6
		m.seq_left = m.seq_t
		m.seq_hit = {"atk1":0.10, "atk3":0.14, "q1":0.35, "roar1":-1.0, "ult1":0.45}[seq]
		for i in range(31):
			v.sincronizar(m, null, 1.0/60)
			m.seq_left -= 1.0/60
		assert(v._mare.eventos[-1][0] == {"atk1":"b","atk3":"b2","q1":"q","roar1":"e","ult1":"r"}[seq])
		print(seq, " OK ", v.clipe)
	assert(v._mare._corpo.get_blend_shape_value(1) > 0.95)
	m.seq_left = 0.0
	m.dash = 0.2
	m.dvx = 560.0
	v.sincronizar(m, null, 1.0/60)
	assert(v._mare.eventos[-1][0] == "s")
	m.dash = 0.0
	m.rage_t = 0.0
	for i in range(140):
		v.sincronizar(m, null, 1.0/60)
	assert(v._mare.mesh.get_surface_count() == 0)
	assert(v.configurar("brom"))
	assert(v._mare == null and v._aura != null)
	v.free()
	Visual.limpar_cache()
	print("OK Corsário, Colosso, volta e troca de skin")
	quit()
