extends RefCounted
# DASH E ANCORAGEM: a barra de vida, o nome e a seta ficam presos na posição da SIMULAÇÃO.
# Se o clipe do GLB também empurra o quadril pra frente (root motion), o boneco visível
# sai do pivô e a barra parece "descentralizada" (bug da referência 1 do Christopher).
# Este teste toca o clipe de dash de cada herói com modelo, quadro a quadro (60 fps), e mede
# o quanto o osso raiz se afasta da origem do nó, convertido em PIXELS numa tela 1080p
# com a câmera padrão (26 m de largura, 50 graus). Critério de aceite: <= 2 px em todo quadro.
# Onde mudar: "travar_raiz" em data/herois_3d.json (padrão true). Desligar volta o bug.
# Sem GLB importado (máquina sem os assets), o herói é pulado sem falhar.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const DT := 1.0 / 60.0
const LARGURA_TELA_PX := 1920.0
const LARGURA_CAMERA_M := 26.0
const INCLINACAO_GRAUS := 50.0
const LIMITE_PX := 2.0
const CLIPES := ["dash", "run"]   # dash é o caso do bug; run confere que andar também não escorrega


## Erro em pixels de um deslocamento horizontal (m) visto pela câmera padrão.
static func px_de(d: Vector3) -> float:
	var ppm := LARGURA_TELA_PX / LARGURA_CAMERA_M
	var dz_tela := d.z * sin(deg_to_rad(INCLINACAO_GRAUS))   # profundidade encolhe pela inclinação
	return Vector2(d.x, dz_tela).length() * ppm


## Maior erro (px) do osso raiz contra a origem do nó, ao longo do clipe inteiro.
static func medir(hv, nome_clipe: String) -> Dictionary:
	var sk: Skeleton3D = hv._achar_esqueleto(hv.modelo)
	if sk == null or not hv.ap.has_animation(nome_clipe):
		return {}
	var raiz := -1
	for b in sk.get_bone_count():
		if sk.get_bone_parent(b) < 0:
			raiz = b
			break
	hv.ap.play(nome_clipe, 0.0)
	hv.ap.seek(0.0, true)
	var dur: float = hv.ap.get_animation(nome_clipe).length
	var origem: Vector3 = hv.global_position
	var pior := 0.0
	var quadros := int(ceil(dur / DT))
	for q in quadros + 1:
		hv.ap.seek(minf(q * DT, dur), true)
		var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(raiz).origin
		var d := p - origem
		d.y = 0.0
		pior = maxf(pior, px_de(d))
	return {"px": pior, "quadros": quadros + 1}


static func rodar(sim) -> Array:
	var problemas: Array = []
	# seta de direção do 3D: colada no anel do pé (raio externo 0,67 m = 16 px), simétrica no pivô
	var lut := preload("res://nucleo/lutador.gd").new()
	lut.x = 300.0
	lut.y = 200.0
	for f in [0.0, 0.6, 2.4, -1.9]:
		lut.f = f
		var pts: PackedVector2Array = sim.seta_direcao(lut)
		var piv := Vector2(lut.x, lut.y)
		for p in pts:
			var dist := p.distance_to(piv)
			if dist < 16.0 or dist > 32.0:
				problemas.append("Seta: ponto a %.1f px do pivô (fora de 16 a 32)" % dist)
		var eixo := ((pts[1] + pts[3]) * 0.5 - piv).normalized()
		if eixo.distance_to(Vector2(cos(f), sin(f))) > 0.001:
			problemas.append("Seta: não está centrada no pivô (f = %.1f)" % f)
	var cfg_todo: Dictionary = HV.config()
	if cfg_todo.is_empty():
		return ["Ancoragem: data/herois_3d.json não abriu (JSON quebrado?)"]
	var medidos := 0
	for cls in ["war", "brom", "dk", "ves"]:
		if not HV.tem_modelo(cls):
			continue
		var hv = HV.new()
		sim.add_child(hv)
		if not hv.configurar(cls):
			hv.queue_free()
			continue
		var bloco: Dictionary = cfg_todo.get(cls, {})
		for logico in CLIPES:
			var n: String = hv._nome_clipe(logico)
			var r := medir(hv, n)
			if r.is_empty():
				continue
			medidos += 1
			print("  ancoragem %s %s: %.2f px (%d quadros)" % [cls, n, r.px, r.quadros])
			if bool(bloco.get("travar_raiz", true)) and r.px > LIMITE_PX:
				problemas.append("Ancoragem: %s/%s sai %.1f px do pivô no 1080p (limite %.0f)"
					% [cls, n, r.px, LIMITE_PX])
		# o renderizador "dummy" do modo headless reclama ao liberar malha com material_overlay
		for mi in hv.malhas:
			(mi as MeshInstance3D).material_overlay = null
		sim.remove_child(hv)
		hv.free()
	# GLB importado na máquina mas nada medido = teste cego, não pode passar calado
	if medidos == 0 and ResourceLoader.exists("res://assets/war/3d/valeron.glb"):
		problemas.append("Ancoragem: Valeron existe mas nenhum clipe foi medido")
	return problemas
