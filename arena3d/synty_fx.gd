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
# - Projéteis são responsabilidade exclusiva de nucleo/projeteis.gd.
# - Poeira (FX_Dust_01) no começo de cada dash, de qualquer herói.
# - Ambiente: folhas caindo nos jardins de grama e vaga-lumes perto dos canais de água.
#   (O facho de sol do pack foi testado e saiu: tapava o centro da arena.)

const FX := "res://Assets/Particle_FX/Prefabs/FX/"

var jogo                 # arena3d/jogo_base.gd
var cenas := {}          # nome -> PackedScene
var dash_ant := {}       # lutador -> dash do quadro anterior
var contagem := {"flechas": 0, "poeira_dash": 0, "ambiente": 0}


static var _disponivel := -1   # -1 = ainda não olhou no disco


static func disponivel() -> bool:
	if _disponivel < 0:
		_disponivel = int(ResourceLoader.exists(FX + "FX_Dust_01.tscn"))
	return _disponivel == 1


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
