extends RefCounted
# NOCTHAR: modelo próprio, clipes, pé no chão, orbe preso na mão e corrente do Q só no acerto.
# Também trava os números das skills: o pacote é visual e não pode mexer em regra.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const VISUAL := preload("res://arena3d/nocthar_visual.gd")
const CLIPES := ["idle", "run", "attack", "q_corrente", "q_puxao", "e_marca", "e_chegada", "ult_eclipse", "dash", "hurt", "stun", "die"]
const NUMEROS := {"b": {"dano": 95.0, "recarga": 0.64}, "q": {"dano": 100.0, "recarga": 5.5, "alcance": 270.0, "velocidade": 500.0, "atordoa": 1.2, "forca_puxao": 800.0},
	"e": {"dano": 120.0, "recarga": 9.0, "raio": 65.0, "alcance": 280.0}, "r": {"dano": 40.0, "dano_final": 220.0, "raio": 101.0, "atraso": 0.78, "duracao": 1.4},
	"s": {"recarga": 7.0, "velocidade": 2400.0, "duracao": 0.05}}


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Nocthar: " + s)
	_corpo(sim, falha)
	_corrente(sim, falha)
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	for k in NUMEROS:
		for n in NUMEROS[k]:
			if not is_equal_approx(float(bal["dk"]["skills"][k].get(n, -1.0)), NUMEROS[k][n]):
				falha.call("%s de %s mudou no balance.json" % [n, k])
	return problemas


static func _corpo(sim, falha: Callable) -> void:
	var v := HV.new()
	sim.add_child(v)
	if not v.configurar("dk") or v.esqueleto == null:
		falha.call("modelo não carregou")
		v.free()
		return
	for c in CLIPES:
		if not v.ap.has_animation(c):
			falha.call("sem o clipe " + c)
	for par in [["atk1", "b", "attack"], ["q1", "q", "q_corrente"], ["step4", "e", "e_marca"], ["step1", "e", "e_chegada"], ["ult1", "r", "ult_eclipse"]]:
		if v.clipe_do_golpe([par[0]], par[1]) != par[2]:
			falha.call("%s não toca %s" % [par[0], par[2]])
	if v._nome_clipe("run") != "run" or v._nome_clipe("walk") == "walk":
		falha.call("locomoção tem que ser só corrida")
	var sk: Skeleton3D = v.esqueleto
	var orbe := sk.find_bone("cetro")
	var mao := sk.find_bone("hand.L")
	var pes := [sk.find_bone("foot.L"), sk.find_bone("foot.R")]
	if orbe < 0 or mao < 0 or -1 in pes:
		falha.call("faltam ossos de mão, orbe ou pé")
		v.free()
		return
	var pe_rest := sk.get_bone_global_rest(pes[0]).origin.y
	var pegada := sk.get_bone_global_rest(orbe).origin.distance_to(sk.get_bone_global_rest(mao).origin)
	for c in CLIPES:
		if not v.ap.has_animation(c):
			continue
		var dur: float = v.ap.get_animation(c).length
		v.ap.play(c, 0.0)
		for i in 13:
			v.ap.seek(dur * i / 12.0, true)
			if c != "die":
				# morto, a mão abre e o orbe cai: só vale em vida
				var d := sk.get_bone_global_pose(orbe).origin.distance_to(sk.get_bone_global_pose(mao).origin)
				if absf(d - pegada) > 0.01:
					falha.call("orbe saiu da mão em %s (%.3f m)" % [c, absf(d - pegada)])
					break
			var baixo := minf(sk.get_bone_global_pose(pes[0]).origin.y, sk.get_bone_global_pose(pes[1]).origin.y)
			if baixo < pe_rest - 0.03 and c != "die":
				falha.call("pé atravessa o chão em %s" % c)
				break
	v.free()
	HV.limpar_cache()


# Voando não há corrente. Acertou e atordoou: liga ao alvo. Errou, ou o tiro foi bloqueado: nada.
static func _corrente(sim, falha: Callable) -> void:
	var vis = VISUAL.new()
	sim.add_child(vis)
	if vis.cfg.is_empty():
		vis._ready()
	var dono = sim.Fighter.new()
	var alvo = sim.Fighter.new()
	dono.cls = "dk"
	dono.team = 0
	dono.hp = 100.0
	alvo.cls = "war"
	alvo.team = 1
	alvo.hp = 100.0
	alvo.x = 200.0
	alvo.stun = 1.2
	if not vis.detectar([dono, alvo], 0.9).is_empty():
		falha.call("stun alheio criou corrente")
	dono.chg_t["dk_fisgou"] = 1.0
	dono.chg_t["dk_alvo"] = 1
	var pares: Array = vis.detectar([dono, alvo], 1.04)
	if pares.size() != 1 or pares[0][0] != dono or pares[0][1] != alvo:
		falha.call("Q acertou e a corrente não ligou no alvo")
	if not vis.detectar([dono, alvo], 1.06).is_empty():
		falha.call("snapshot repetido duplicou corrente")
	dono.chg_t["dk_fisgou"] = 2.0
	if not vis.detectar([dono, alvo], 3.0).is_empty():
		falha.call("evento antigo criou corrente")
	var e: Dictionary = vis._criar_eclipse(Vector3.ZERO, 4.0)
	e["carga"] = 0.8
	vis._por_eclipse(e, 1.0, 1.0, 0.0, 0.016)
	if e["chao"].mesh.size != Vector2(8, 8) or not is_equal_approx(e["chao"].material_override.get_shader_parameter("carga"), 0.8):
		falha.call("aviso do Eclipse perdeu raio ou progresso")
	vis.free()
	for lado in ["aliado", "inimigo"]:
		var tex = load("res://assets/vfx/projeteis/dk_q_%s.png" % lado)
		if tex == null or tex.get_width() != 1024 or tex.get_height() != 72:
			falha.call("atlas do Q %s fora do formato 1024 x 72" % lado)
