extends SceneTree
const HV = preload("res://arena3d/heroi_visual_3d.gd")
func _initialize():
	validar.call_deferred()

func validar():
	var v = HV.new()
	root.add_child(v)
	assert(v.configurar("war"))
	print("escala ",v.modelo.scale," pivot ",v.modelo.position," yaw ",v.cfg.giro_graus)
	print("passada ",load("res://ferramentas/testes/teste_passada.gd").medir_passada(v))
	var sk = v.esqueleto
	var espada = sk.find_bone("Espada")
	var mao = sk.find_bone("hand.R")
	assert(sk.get_bone_parent(espada)==mao)
	for n in v.ap.get_animation_list():
		v.ap.play(n)
		var dur = v.ap.get_animation(n).length
		for i in range(61):
			v.ap.seek(dur*i/60.0,true)
			for b in sk.get_bone_count():
				var t = sk.get_bone_global_pose(b)
				assert(t.is_finite() and abs(t.basis.determinant()-1)<0.001)
			assert(sk.get_bone_global_pose(espada).origin.distance_to(sk.get_bone_global_pose(mao).origin)<0.0001)
		print(n," ",dur," OK")
	var m = load("res://nucleo/lutador.gd").new()
	m.hp = 100
	for caso in [["atk1",0.30,0.1],["atk3",0.30,0.1],["atk5",0.42,0.1],["q1",0.75,0.4],["ult1",0.95,0.5]]:
		m.seq = [caso[0]]
		m.seq_t = caso[1]
		m.seq_left = m.seq_t
		m.seq_hit = caso[2]
		m.dash = 0.5 if caso[0]=="ult1" else 0.0
		v.sincronizar(m,null,0.001)
		print(caso[0]," ",v.clipe," impacto ",v.impacto_do_clipe(v.clipe))
		assert(v.clipe==v.cfg.golpes[caso[0]].clipe)
		assert(abs(v.impacto_do_clipe(v.clipe)/v.velocidade-caso[2])<0.001)
	m.seq_left = 0
	m.dash = 0
	m.blk = true
	v.sincronizar(m,null,0.001)
	assert(v.clipe=="guarda")
	m.blk = false
	m.dash = 0.18
	v.sincronizar(m,null,0.001)
	assert(v.clipe=="dash")
	assert(v.get_node("FX_Investida").visible)
	v._risco_investida(false)
	assert(not v.get_node("FX_Investida").visible)
	print("OK IMPERIAL")
	for mi in v.malhas:
		mi.material_overlay = null
	v.free()
	HV.limpar_cache()
	# A cena de origem da biblioteca fica fora da árvore do teste.
	var biblioteca = load("res://arena3d/kaykit_retarget.gd")
	if biblioteca._origem.has("sk"):
		biblioteca._origem.sk.free()
		biblioteca._origem.clear()
	biblioteca._feitas.clear()
	quit()
