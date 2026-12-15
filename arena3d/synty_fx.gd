extends Node3D
# PACKS SYNTY COMPRADOS (Particle FX genérico e POLYGON Pride Weapons), no jogo 3D.
#
# Licença: a Synty deixa usar os packs dentro do jogo distribuído (o .exe/.pck da Release),
# mas não deixa publicar os ficheiros-fonte. Por isso eles ficam fora do repositório público:
# vivem só em res://Assets/ (no .gitignore) na máquina que monta a build completa.
# Sem a pasta, este script não faz nada e o jogo usa os efeitos próprios de sempre.
# Montar a build completa: docs/BUILD_COMPLETA.md.
#
# O que liga:
# - Flechas da Lyra (básico e Flecha Perfurante): modelo 3D SM_Wep_Arrow_01 no lugar do
#   desenho 2D, apontado para onde a flecha voa.
# - Poeira (FX_Dust_01) no começo de cada dash, de qualquer herói.
# - Ambiente: folhas caindo nos jardins de grama e vaga-lumes perto dos canais de água.
#   (O facho de sol do pack foi testado e saiu: tapava o centro da arena.)

const FLECHA := "res://Assets/Synty/PolygonPrideWeapons/Prefabs/SM_Wep_Arrow_01.tscn"
const FX := "res://Assets/Particle_FX/Prefabs/FX/"
const FLECHA_COMPRIMENTO_M := 1.3
const FLECHA_GROSSURA := 2.2   # mais grossa que a escala real, para ler de cima

var jogo                 # arena3d/jogo_base.gd
var cenas := {}          # nome -> PackedScene
var flechas: Array = []  # pool de flechas 3D
var dash_ant := {}       # lutador -> dash do quadro anterior
var contagem := {"flechas": 0, "poeira_dash": 0, "ambiente": 0}


static func disponivel() -> bool:
	return ResourceLoader.exists(FLECHA) and ResourceLoader.exists(FX + "FX_Dust_01.tscn")


func _cena(caminho: String) -> PackedScene:
	if not cenas.has(caminho):
		cenas[caminho] = load(caminho) if ResourceLoader.exists(caminho) else null
	return cenas[caminho]


func preparar(j) -> bool:
	jogo = j
	if not disponivel():
		return false
	_ambiente()
	return true


func _fx(nome: String, pos: Vector3, escala := 1.0) -> Node3D:
	var c := _cena(FX + nome + ".tscn")
	if c == null:
		return null
	var n: Node3D = c.instantiate()
	n.position = pos
	n.scale = Vector3.ONE * escala
	add_child(n)
	return n


# ------------------------------------------------------------------ ambiente
func _ambiente() -> void:
	var mapa = jogo.mapa
	if mapa == null or not mapa.has_method("celula"):
		return
	var jardins: Array = []
	var agua: Array = []
	var z: float = -mapa.prof * 0.5 + 1.0
	while z < mapa.prof * 0.5:
		var x: float = -mapa.larg * 0.5 + 1.0
		while x < mapa.larg * 0.5:
			var c: String = mapa.celula(x, z)
			if c == ",":
				jardins.append(Vector3(x, 0.0, z))
			elif c == "~":
				agua.append(Vector3(x, 0.0, z))
			x += 2.0
		z += 2.0
	for p in _espalhados(jardins, 12.0, 4):
		if _fx("FX_Leaves_01", p + Vector3(0, 2.0, 0), 0.5) != null:
			contagem["ambiente"] += 1
	for p in _espalhados(agua, 10.0, 4):
		if _fx("FX_Flies_01", p + Vector3(0, 0.8, 0), 0.4) != null:
			contagem["ambiente"] += 1


func _espalhados(pontos: Array, dist: float, maximo: int) -> Array:
	var r: Array = []
	for p in pontos:
		var longe := true
		for e in r:
			if (e as Vector3).distance_to(p) < dist:
				longe = false
				break
		if longe:
			r.append(p)
		if r.size() >= maximo:
			break
	return r


# ------------------------------------------------------------------ a cada quadro
func atualizar(sim) -> void:
	if not disponivel() or sim == null:
		return
	_flechas(sim)
	for m in sim.P:
		var d0 := float(dash_ant.get(m, 0.0))
		if m.dash > 0.0 and d0 <= 0.0 and m.hp > 0.0 and sim.seen_by(sim.visao_time(), m):   # poeira não entrega quem está escondido
			if _fx("FX_Dust_01", jogo._mundo(m.x, m.y) + Vector3(0, 0.2, 0), 0.12) != null:
				contagem["poeira_dash"] += 1
				_apagar_depois(get_child(get_child_count() - 1), 1.2)
		dash_ant[m] = m.dash


func _apagar_depois(n: Node, s: float) -> void:
	var t := get_tree().create_timer(s)
	t.timeout.connect(func():
		if is_instance_valid(n):
			n.queue_free())


func _flechas(sim) -> void:
	var c := _cena(FLECHA)
	if c == null:
		return
	var usadas := 0
	for p in sim.proj:
		var o = p.get("o")
		if o == null or not is_instance_valid(o) or str(o.cls) != "arc" or not str(p.get("src", "")) in ["b", "q"]:
			continue
		p["modelo3d"] = true   # main.gd não desenha o sprite 2D desta flecha
		if usadas >= flechas.size():
			var f: Node3D = c.instantiate()
			for corpo in f.find_children("*", "CollisionObject3D", true, false):
				corpo.queue_free()   # o prefab traz colisor de física: a flecha é só desenho
			add_child(f)
			flechas.append(f)
			contagem["flechas"] += 1
		var fl: Node3D = flechas[usadas]
		usadas += 1
		fl.visible = true
		# mesma altura dos tiros desenhados (jogo_base.ALTURA_TIRO_M): sai do peito, como os outros
		var pos: Vector3 = jogo._mundo(p["x"], p["y"]) + Vector3(0, jogo.ALTURA_TIRO_M * jogo.escala_heroi(), 0)
		var dir := Vector3(float(p["vx"]), 0.0, float(p["vy"])).normalized()
		if dir.length() < 0.01:
			dir = Vector3.RIGHT
		# o modelo da Synty é comprido em Y (ponta em +Y): o eixo Y vira a direção do voo
		var x := Vector3.UP.cross(dir).normalized()
		var z := x.cross(dir).normalized()
		var e := _escala_flecha(fl)
		fl.transform = Transform3D(Basis(x * e * FLECHA_GROSSURA, dir * e, z * e * FLECHA_GROSSURA), pos)
	for i in range(usadas, flechas.size()):
		(flechas[i] as Node3D).visible = false


var _esc_flecha := -1.0
func _escala_flecha(f: Node3D) -> float:
	if _esc_flecha > 0.0:
		return _esc_flecha
	var comp := 0.0
	var malhas: Array = f.find_children("*", "MeshInstance3D", true, false)
	if f is MeshInstance3D:
		malhas.append(f)
	for mi in malhas:
		var m := mi as MeshInstance3D
		if m.mesh != null:
			var s := m.mesh.get_aabb().size
			comp = maxf(comp, maxf(s.x, maxf(s.y, s.z)))
	_esc_flecha = FLECHA_COMPRIMENTO_M / maxf(0.01, comp)
	return _esc_flecha
