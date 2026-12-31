extends Node3D
# EFEITOS COM "JUICE" NA PARTIDA 3D: escudo, cura e buff próprios do jogo, e fogo / acerto /
# fumaça / brilhos do Crisp Juice Particles quando o pack estiver presente.
#
# Crisp Juice Particles (Free Sampler): a licença deixa usar os efeitos no jogo, mas proíbe
# redistribuir os arquivos do pack. Como o repositório é público, o pack NÃO é versionado:
# fica só local em addons/crisp_juice_fx/ (no .gitignore). Sem o pack, este arquivo usa
# versões próprias (mais simples) do fogo, acerto, fumaça e brilhos: nada quebra.
#
# Escudo, buff e cura são feitos aqui, do zero (shader + partículas), sem copiar o pack.
# Tudo é só visual: lê o estado dos lutadores (escudo, vida, buffs) e não mexe na regra.

const AURELIA := preload("res://herois/skills_aurelia.gd")
const Skins := preload("res://nucleo/skins_heroi.gd")
const CRISP := "res://addons/crisp_juice_fx/fx3d/"
const CRISP_CENAS := {"fogo": "elements/fire_3d.tscn", "acerto": "combat/hit_impact_3d.tscn",
	"fumaca": "elements/smoke_puff_3d.tscn", "brilhos": "magic/magic_sparkles_3d.tscn"}
const COR_BUFF := {"dano": Color(1.0, 0.5, 0.18), "vel": Color(0.35, 0.85, 1.0), "regen": Color(0.4, 1.0, 0.5)}
const COR_ESCUDO := Color(0.45, 0.78, 1.0)
const REGEN := preload("res://shaders/regeneracao.gdshader")
const COR_CURA := Color(0.45, 1.0, 0.55)

var crisp := {}          # nome -> PackedScene (vazio = pack ausente)
var _estado := {}        # lutador (id do objeto) -> {hp, escudo, buffs, bolha, aura, regeneracao, opacidade, pulso}
var pele := Callable()   # lutador -> skin que este PC mostra (jogo_base.gd)
var _sh_escudo: Shader
var _sh_runa: Shader
var _sh_coluna: Shader
var contagem := {}       # teste/print: quantos efeitos de cada tipo nasceram


func _ready() -> void:
	for k in CRISP_CENAS:
		var p: String = CRISP + str(CRISP_CENAS[k])
		if ResourceLoader.exists(p):
			var cena = load(p)
			if cena is PackedScene:
				crisp[k] = cena
	_sh_escudo = _shader(SHADER_ESCUDO)
	_sh_runa = _shader(SHADER_RUNA)
	_sh_coluna = _shader(SHADER_COLUNA)


func tem_crisp() -> bool:
	return crisp.size() == CRISP_CENAS.size()


func _shader(codigo: String) -> Shader:
	var s := Shader.new()
	s.code = codigo
	return s


func _conta(k: String) -> void:
	contagem[k] = int(contagem.get(k, 0)) + 1


# ------------------------------------------------------------------ Crisp (ou reserva própria)
func _crisp(nome: String, pos: Vector3, escala := 1.0, recolor := Color(0, 0, 0, 0)) -> Node3D:
	if not crisp.has(nome):
		return null
	var fx: Node3D = crisp[nome].instantiate()
	fx.position = pos
	add_child(fx)
	if "fx_scale" in fx:
		fx.fx_scale = escala
	if recolor.a > 0.0 and "recolor" in fx:
		fx.recolor = recolor
	return fx


func fogo(pos: Vector3, escala := 1.0) -> Node3D:
	_conta("fogo")
	var fx := _crisp("fogo", pos, escala)
	if fx != null:
		return fx
	return _fogo_proprio(pos, escala)


func acerto(pos: Vector3, cor := Color(0, 0, 0, 0), escala := 1.0) -> void:
	_conta("acerto")
	if _crisp("acerto", pos, escala, cor) == null:
		_estouro(pos, Color(1.0, 0.85, 0.5) if cor.a == 0.0 else cor, 18, 5.0, 0.28, 0.09 * escala)


func fumaca(pos: Vector3, escala := 1.0) -> void:
	_conta("fumaca")
	if _crisp("fumaca", pos, escala) == null:
		var p := _estouro(pos, Color(0.55, 0.52, 0.5, 0.6), 12, 1.2, 0.9, 0.35 * escala)
		p.gravity = Vector3(0, 1.2, 0)


func brilhos(pos: Vector3, cor := Color(0, 0, 0, 0), escala := 1.0) -> void:
	_conta("brilhos")
	if _crisp("brilhos", pos, escala, cor) == null:
		_estouro(pos + Vector3.UP * 0.8, Color(1, 0.95, 0.6) if cor.a == 0.0 else cor, 16, 1.6, 0.8, 0.07 * escala)


# fogos acesos no quadrante de lava da Arena (tochas de lava): pontos na beira da lava
func acender_lava(mapa) -> void:
	if mapa == null or not mapa.has_method("celula"):
		return
	var pontos: Array = []
	var meio_x: float = mapa.larg * 0.5
	var meio_z: float = mapa.prof * 0.5
	var z := -meio_z + 1.0
	while z < meio_z:
		var x := 1.0
		while x < meio_x:
			if mapa.celula(x, z) == ";" and (mapa.celula(x - 2.0, z) != ";" or mapa.celula(x, z - 2.0) != ";"):
				pontos.append(Vector3(x, 0.0, z))
			x += 2.0
		z += 2.0
	# até 5 fogos, espalhados
	var escolhidos: Array = []
	for p in pontos:
		var longe := true
		for e in escolhidos:
			if (e as Vector3).distance_to(p) < 6.0:
				longe = false
				break
		if longe:
			escolhidos.append(p)
		if escolhidos.size() >= 5:
			break
	for p in escolhidos:
		var no := fogo(p, 0.9)
		if no != null and no.get_parent() != null:
			no.reparent(mapa)      # é do mapa: some junto com ele no Duelo Real


# ------------------------------------------------------------------ acompanhar os lutadores
# chamado a cada quadro pelo jogo 3D: lutadores da simulação e a posição 3D do pé de cada um
func acompanhar(lutadores: Array, pes: Array, dt: float, agora := 0.0) -> void:
	var vivos := {}
	for i in range(lutadores.size()):
		var m = lutadores[i]
		var pe: Vector3 = pes[i]
		var id: int = m.get_instance_id()
		vivos[id] = true
		var e: Dictionary = _estado.get(id, {})
		var visivel: bool = pe.is_finite()
		if e.is_empty():
			e = {"hp": float(m.hp), "escudo": float(m.escudo), "buffs": {}, "bolha": null, "aura": null, "regeneracao": null, "opacidade": 0.0, "pulso": 0.0}
			_estado[id] = e
		if visivel and m.hp <= 0.0 and float(e["hp"]) > 0.0:
			fumaca(pe, 1.2)   # caiu: nuvem de fumaça
			acerto(pe + Vector3.UP * 1.0, Color(0, 0, 0, 0), 1.3)
		if not visivel or m.hp <= 0.0:
			_ocultar_regen(e)
			e["pulso"] = m.chg_t.get("fx_cura", 0.0)
			_tirar_bolha(e, false)
			_tirar_aura(e)
			e["hp"] = float(m.hp)
			e["escudo"] = 0.0
			continue
		# ESCUDO: bolha enquanto houver escudo; estala quando acaba
		var esc := float(m.escudo)
		if esc > 0.5 and e["bolha"] == null:
			e["cor_bolha"] = _cor_da_bolha(m, lutadores)
			e["bolha"] = _bolha(pe, e["cor_bolha"])
		elif esc <= 0.5 and e["bolha"] != null:
			_tirar_bolha(e, true)
		if e["bolha"] != null:
			var b: Node3D = e["bolha"]
			b.position = pe
			if esc < float(e["escudo"]) - 0.5:
				_pancada_bolha(b)   # absorveu dano: pisca
		# O ganho efetivo é marcado na simulação, inclusive quando há dano no mesmo quadro.
		var hp := float(m.hp)
		var pulso := float(m.chg_t.get("fx_cura", 0.0))
		if pulso > agora and pulso != e["pulso"]:
			cura(pe, clampf(float(m.chg_t.get("fx_fracao", 0.2)), 0.05, 0.4))
		e["pulso"] = pulso
		var curando: bool = hp < m.maxhp and float(m.chg_t.get("fx_regen", 0.0)) > agora
		_regenerar(e, pe, curando, dt, agora)
		# BUFF: aura no chão com a cor do buff ativo
		var ativo := ""
		if float(m.buff_dano_t) > 0.0:
			ativo = "dano"
		elif float(m.buff_vel_t) > 0.0:
			ativo = "vel"
		var antes: String = str(e["buffs"].get("ativo", ""))
		if ativo != antes:
			_tirar_aura(e)
			if ativo != "":
				e["aura"] = _aura(pe, COR_BUFF[ativo])
				buff_pega(pe, COR_BUFF[ativo])
			e["buffs"]["ativo"] = ativo
		if e["aura"] != null:
			(e["aura"] as Node3D).position = pe
		e["hp"] = hp
		e["escudo"] = esc
	for id in _estado.keys():
		if not vivos.has(id):
			_tirar_bolha(_estado[id], false)
			_tirar_aura(_estado[id])
			if _estado[id]["regeneracao"] != null:
				_estado[id]["regeneracao"].queue_free()
			_estado.erase(id)


# ------------------------------------------------------------------ ESCUDO (próprio)
# a barreira da Aurelia é de ouro, nela e no aliado que ela protegeu; as outras seguem azuis.
# A skin dela pode ter outra cor: "escudo_cor" em data/skins_aurelia.json
func _cor_da_bolha(m, lutadores: Array) -> Color:
	for a in lutadores:
		if a.cls == "aurelia" and a.team == m.team and AURELIA.com_egide(a) \
				and (a == m or int(AURELIA.tempo(a, "au_eg_n")) == int(m.slot) + 1):
			var d: Dictionary = Skins.dados("aurelia", str(pele.call(a))) if pele.is_valid() else {}
			return Color(str(d["escudo_cor"])) if d.has("escudo_cor") else AURELIA.COL
	return COR_ESCUDO


func _bolha(pe: Vector3, cor: Color) -> Node3D:
	_conta("escudo")
	var raiz := Node3D.new()
	raiz.position = pe
	add_child(raiz)
	var esfera := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.95
	sm.height = 1.9
	sm.radial_segments = 32
	sm.rings = 16
	esfera.mesh = sm
	esfera.position = Vector3.UP * 0.95
	esfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _sh_escudo
	mat.set_shader_parameter("cor", cor)
	esfera.material_override = mat
	esfera.name = "esfera"
	raiz.add_child(esfera)
	# brilho no chão
	raiz.add_child(_disco(1.25, cor, 0.55))
	# entrada com mola: 0 -> 1,18 -> 1
	raiz.scale = Vector3.ONE * 0.05
	var tw := raiz.create_tween()
	tw.tween_property(raiz, "scale", Vector3.ONE * 1.18, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(raiz, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_anel(pe, cor, 1.8, 0.35)
	_estouro(pe + Vector3.UP * 1.0, cor.lightened(0.4), 14, 3.0, 0.35, 0.06)
	_luz(pe + Vector3.UP * 1.0, cor, 2.5, 0.3)
	return raiz


func _pancada_bolha(b: Node3D) -> void:
	var esfera := b.get_node_or_null("esfera") as MeshInstance3D
	if esfera == null:
		return
	var mat := esfera.material_override as ShaderMaterial
	mat.set_shader_parameter("pancada", 1.0)
	var tw := b.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("pancada", v), 1.0, 0.0, 0.25)
	var s := b.create_tween()
	s.tween_property(b, "scale", Vector3(1.08, 0.94, 1.08), 0.05)
	s.tween_property(b, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _tirar_bolha(e: Dictionary, estalo: bool) -> void:
	var b = e.get("bolha")
	if b == null or not is_instance_valid(b):
		e["bolha"] = null
		return
	if estalo:
		_conta("escudo_quebra")
		var cor: Color = e.get("cor_bolha", COR_ESCUDO)
		var pe: Vector3 = (b as Node3D).position
		_estouro(pe + Vector3.UP * 1.0, cor.lightened(0.3), 26, 5.5, 0.45, 0.08, true)
		_anel(pe, cor, 2.2, 0.3)
	var tw := (b as Node3D).create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * (1.3 if estalo else 0.01), 0.12)
	tw.tween_callback((b as Node3D).queue_free)
	e["bolha"] = null


# ------------------------------------------------------------------ CURA (própria)
func _ocultar_regen(e: Dictionary) -> void:
	e["opacidade"] = 0.0
	if e["regeneracao"] != null:
		e["regeneracao"].hide()
		e["regeneracao"].get_node("Cruzes").emitting = false


func _regenerar(e: Dictionary, pe: Vector3, ativa: bool, dt: float, agora: float) -> void:
	if not ativa and e["opacidade"] <= 0.0:
		return
	var no: MeshInstance3D = e["regeneracao"]
	if no == null:
		_conta("regeneracao")
		no = MeshInstance3D.new()
		no.name = "Regeneracao"
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.custom_aabb = AABB(Vector3(-0.9, -0.3, -0.9), Vector3(1.8, 2.7, 1.8))
		no.mesh = QuadMesh.new()
		# Mesmo emissor, textura, material e curva da poção. Só muda a distribuição.
		var cruzes := _cruzes(COR_CURA, 8, 1.1)
		cruzes.name = "Cruzes"
		cruzes.one_shot = false
		cruzes.explosiveness = 0.0
		cruzes.local_coords = true
		cruzes.emission_ring_radius = 0.58
		cruzes.emission_ring_inner_radius = 0.42
		cruzes.position = Vector3.UP * 0.18
		no.add_child(cruzes)
		var mat := ShaderMaterial.new()
		mat.shader = REGEN
		no.material_override = mat
		add_child(no)
		e["regeneracao"] = no
	e["opacidade"] = move_toward(e["opacidade"], 1.0 if ativa else 0.0, dt * 6.0)
	var particulas := no.get_node("Cruzes") as CPUParticles3D
	if ativa and not particulas.emitting:
		particulas.restart()
		particulas.emitting = true
	elif not ativa and particulas.emitting:
		particulas.emitting = false
	no.visible = e["opacidade"] > 0.0
	no.position = pe
	no.material_override.set_shader_parameter("tempo", agora)
	no.material_override.set_shader_parameter("intensidade", e["opacidade"])


func cura(pe: Vector3, forca := 0.2) -> void:
	_conta("cura")
	var n := int(lerpf(6.0, 16.0, clampf(forca / 0.3, 0.0, 1.0)))
	_mais(pe, COR_CURA, n, 1.1)
	# coluna de luz subindo
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.34
	cm.bottom_radius = 0.46
	cm.height = 2.6
	cm.cap_top = false
	cm.cap_bottom = false
	col.mesh = cm
	col.position = pe + Vector3.UP * 1.3
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _sh_coluna
	mat.set_shader_parameter("cor", COR_CURA)
	col.material_override = mat
	add_child(col)
	col.scale = Vector3(0.6, 0.2, 0.6)
	var tw := col.create_tween().set_parallel()
	tw.tween_property(col, "scale", Vector3(1.0, 1.0, 1.0), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): mat.set_shader_parameter("vida", v), 1.0, 0.0, 0.8)
	tw.chain().tween_callback(col.queue_free)
	_anel(pe, COR_CURA, 0.85, 0.45)
	_luz(pe + Vector3.UP * 1.2, COR_CURA, 3.0, 0.45)
	_estouro(pe + Vector3.UP * 0.3, Color(1.0, 1.0, 0.75), 10, 2.2, 0.6, 0.05)


# "+" verdes subindo (quads com shader de cruz)
func _mais(pe: Vector3, cor: Color, n: int, vida: float) -> void:
	var p := _cruzes(cor, n, vida)
	p.position = pe + Vector3.UP * 0.4
	add_child(p)
	p.emitting = true
	_auto_apagar(p, vida + 0.2)


func _cruzes(cor: Color, n: int, vida: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.55
	p.amount = maxi(1, n)
	p.lifetime = vida
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.6
	p.emission_ring_inner_radius = 0.1
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.4
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 0.8
	p.damping_max = 1.4
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.2))
	curva.add_point(Vector2(0.15, 1.15))
	curva.add_point(Vector2(0.35, 1.0))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var q := QuadMesh.new()
	q.size = Vector2(0.32, 0.32)
	var mat := _brilho(cor.lightened(0.2), BaseMaterial3D.BILLBOARD_PARTICLES, true, _tex_mais())
	q.material = mat
	p.mesh = q
	return p


# ------------------------------------------------------------------ BUFF (próprio)
func _aura(pe: Vector3, cor: Color) -> Node3D:
	_conta("buff")
	var raiz := Node3D.new()
	raiz.position = pe
	add_child(raiz)
	var runa := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.4, 2.4)
	runa.mesh = pm
	runa.position = Vector3.UP * 0.04
	runa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _sh_runa
	mat.set_shader_parameter("cor", cor)
	runa.material_override = mat
	raiz.add_child(runa)
	# faíscas subindo em volta (contínuas)
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.85
	p.emission_ring_inner_radius = 0.7
	p.emission_ring_height = 0.05
	p.direction = Vector3.UP
	p.spread = 4.0
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 3.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.45)
	var qm := _brilho(cor.lightened(0.25), BaseMaterial3D.BILLBOARD_FIXED_Y, true)
	q.material = qm
	p.mesh = q
	raiz.add_child(p)
	p.emitting = true
	raiz.scale = Vector3.ONE * 0.2
	var tw := raiz.create_tween()
	tw.tween_property(raiz, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return raiz


func buff_pega(pe: Vector3, cor: Color) -> void:
	_anel(pe, cor, 2.4, 0.4)
	_luz(pe + Vector3.UP * 1.0, cor, 3.0, 0.35)
	_estouro(pe + Vector3.UP * 0.9, cor.lightened(0.35), 20, 3.6, 0.5, 0.07)
	brilhos(pe, cor, 0.8)


func _tirar_aura(e: Dictionary) -> void:
	var a = e.get("aura")
	if a != null and is_instance_valid(a):
		var tw := (a as Node3D).create_tween()
		tw.tween_property(a, "scale", Vector3.ONE * 0.01, 0.15)
		tw.tween_callback((a as Node3D).queue_free)
	e["aura"] = null


# ------------------------------------------------------------------ peças comuns
# Material das partículas que somam luz, guardado por receita. Um novo a cada golpe fazia o Godot refazer o shader
# sempre que o anterior já tinha sumido da tela. Ninguém muda estes materiais depois de prontos.
var _brilhos := {}
func _brilho(cor: Color, vira: BaseMaterial3D.BillboardMode, cor_por_ponto: bool, textura: Texture2D = null) -> StandardMaterial3D:
	var chave := [cor, vira, cor_por_ponto, textura]
	if not _brilhos.has(chave):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = vira
		m.vertex_color_use_as_albedo = cor_por_ponto
		m.albedo_color = cor
		m.albedo_texture = textura
		_brilhos[chave] = m
	return _brilhos[chave]


func _estouro(pos: Vector3, cor: Color, n: int, vel: float, vida: float, tam: float, gravidade := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(1, n)
	p.lifetime = vida
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = vel * 0.5
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, -9.0, 0) if gravidade else Vector3.ZERO
	p.damping_min = vel * 1.2
	p.damping_max = vel * 2.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var esf := SphereMesh.new()
	esf.radius = tam
	esf.height = tam * 2.0
	esf.radial_segments = 6
	esf.rings = 3
	var m := _brilho(cor, BaseMaterial3D.BILLBOARD_DISABLED, false)
	esf.material = m
	p.mesh = esf
	p.position = pos
	add_child(p)
	p.emitting = true
	_auto_apagar(p, vida + 0.2)
	return p


func _anel(pe: Vector3, cor: Color, raio: float, vida: float) -> void:
	var d := _disco(raio, cor, 1.0, true)
	d.position = pe + Vector3.UP * 0.05
	add_child(d)
	var mat := d.material_override as ShaderMaterial
	d.scale = Vector3.ONE * 0.25
	var tw := d.create_tween().set_parallel()
	tw.tween_property(d, "scale", Vector3.ONE, vida).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): mat.set_shader_parameter("vida", v), 1.0, 0.0, vida)
	tw.chain().tween_callback(d.queue_free)


func _disco(raio: float, cor: Color, forca: float, so_borda := false) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(raio * 2.0, raio * 2.0)
	d.mesh = pm
	d.position = Vector3.UP * 0.03
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _sh_runa
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("forca", forca)
	mat.set_shader_parameter("so_borda", so_borda)
	d.material_override = mat
	return d


func _luz(pos: Vector3, cor: Color, energia: float, vida: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = 4.0
	l.shadow_enabled = false
	l.position = pos
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, vida)
	tw.tween_callback(l.queue_free)


# fogo aceso no mapa: três tufos de chama parados, sem partícula
const CHAMA := preload("res://shaders/anthares_labareda.gdshader")
static var _mat_fogo: ShaderMaterial
static var _quad_fogo: QuadMesh

func _fogo_proprio(pos: Vector3, escala: float) -> Node3D:
	if _mat_fogo == null:
		_mat_fogo = ShaderMaterial.new()
		_mat_fogo.shader = CHAMA
		_quad_fogo = QuadMesh.new()
		_quad_fogo.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad_fogo
	mm.instance_count = 3
	for i in 3:
		var alto: float = [1.7, 1.1, 1.0][i] * escala
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(alto * 0.95, alto, 1.0)), Vector3([0.0, -0.32, 0.34][i], 0.0, [0.0, 0.12, 0.10][i]) * escala))
		mm.set_instance_custom_data(i, Color(fposmod(pos.x * 0.37 + i * 0.31, 1.0), 1.0, 0.0))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = _mat_fogo
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.position = pos
	add_child(no)
	return no


var _mais_tex: ImageTexture
# textura do "+" gerada na hora (cruz com halo), sem arquivo
func _tex_mais() -> ImageTexture:
	if _mais_tex != null:
		return _mais_tex
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in range(n):
		for x in range(n):
			var px := absf((x + 0.5) / n * 2.0 - 1.0)
			var py := absf((y + 0.5) / n * 2.0 - 1.0)
			var cruz := 1.0 if ((px < 0.24 and py < 0.82) or (py < 0.24 and px < 0.82)) else 0.0
			var halo := clampf(1.0 - Vector2(px, py).length(), 0.0, 1.0) * 0.35
			var a := clampf(cruz + halo, 0.0, 1.0)
			var b := lerpf(0.75, 1.0, cruz)
			img.set_pixel(x, y, Color(b, b, b, a))
	_mais_tex = ImageTexture.create_from_image(img)
	return _mais_tex


func _auto_apagar(n: Node, t: float) -> void:
	get_tree().create_timer(t, false).timeout.connect(func():
		if is_instance_valid(n):
			n.queue_free())


# ------------------------------------------------------------------ shaders próprios
const SHADER_ESCUDO := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec4 cor : source_color = vec4(0.45, 0.78, 1.0, 1.0);
uniform float pancada = 0.0;
float hexa(vec2 p) {
	p *= vec2(1.0, 1.1547);
	p.x += mod(floor(p.y), 2.0) * 0.5;
	vec2 f = abs(fract(p) - 0.5);
	return max(f.x * 1.5 + f.y, f.y * 2.0);
}
void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec2 uv = UV * vec2(14.0, 7.0) + vec2(TIME * 0.15, -TIME * 0.25);
	float h = smoothstep(0.42, 0.5, hexa(uv));
	float varre = smoothstep(0.0, 0.08, 0.08 - abs(fract(UV.y * 1.0 - TIME * 0.6) - 0.5) * 0.16);
	float a = fres * 0.95 + h * 0.18 * (0.4 + fres) + varre * 0.25 + pancada * 0.6;
	ALBEDO = mix(cor.rgb, vec3(1.0), fres * 0.5 + pancada * 0.5);
	ALPHA = clamp(a, 0.0, 1.0) * cor.a;
}
"""

const SHADER_RUNA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 cor : source_color = vec4(1.0);
uniform float forca = 1.0;
uniform float vida = 1.0;
uniform bool so_borda = false;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float a;
	if (so_borda) {
		a = smoothstep(0.82, 0.95, r) * (1.0 - smoothstep(0.95, 1.0, r));
	} else {
		float aro = smoothstep(0.86, 0.92, r) * (1.0 - smoothstep(0.95, 1.0, r));
		float aro2 = smoothstep(0.58, 0.62, r) * (1.0 - smoothstep(0.64, 0.68, r));
		float tracos = step(0.5, fract((ang + TIME * 1.2) * 12.0 / 6.2832)) * smoothstep(0.7, 0.74, r) * (1.0 - smoothstep(0.8, 0.84, r));
		float miolo = (1.0 - smoothstep(0.0, 0.9, r)) * 0.22;
		a = aro + aro2 * 0.7 + tracos * 0.8 + miolo;
		a *= 0.75 + 0.25 * sin(TIME * 5.0);
	}
	ALBEDO = mix(cor.rgb, vec3(1.0), a * 0.25);
	ALPHA = clamp(a * forca * vida, 0.0, 1.0);
}
"""

const SHADER_COLUNA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 cor : source_color = vec4(0.45, 1.0, 0.55, 1.0);
uniform float vida = 1.0;
void fragment() {
	float alto = 1.0 - UV.y;
	float faixas = 0.6 + 0.4 * sin(UV.y * 18.0 + TIME * 10.0);
	float borda = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
	float a = (1.0 - alto) * faixas * (0.35 + borda * 0.65) * vida;
	ALBEDO = mix(cor.rgb, vec3(1.0), 0.3);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
