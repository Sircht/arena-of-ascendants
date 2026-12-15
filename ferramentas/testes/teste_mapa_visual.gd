extends RefCounted
# MAPA VISUAL 15/12: texturas pintadas, transição de biomas, variação das
# construções, contorno bloqueado e selo central esculpido. Só desenho:
# confere que entrou e que colisão e instâncias não mudaram de lugar.

const MAPA := preload("res://arena3d/mapa_modular.gd")
const TEXTURAS := ["praca", "caminho_pedra", "pedra_mural", "gelo", "lava",
	"areia", "grama", "agua", "madeira", "telha", "piso_selo", "mancha_transicao"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Mapa visual: " + s)
	for nome in TEXTURAS:
		if not ResourceLoader.exists("res://assets/arena3d/%s.png" % nome):
			falha.call("textura pintada faltando: %s.png" % nome)
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapa_visual.json"))
	if not cfg is Dictionary:
		falha.call("data/mapa_visual.json ilegível")
		return problemas
	var m = MAPA.new()
	sim.add_child(m)
	var solidos_antes: int = m.solidos.size()
	var instancias_antes: int = m.instancias.size()
	m.construir()
	if m.erro != "":
		falha.call(m.erro)
	if m.solidos.size() != solidos_antes:
		falha.call("visual mexeu na colisão (%d -> %d sólidos)" % [solidos_antes, m.solidos.size()])
	if m.instancias.size() != instancias_antes:
		falha.call("visual mexeu nas instâncias do layout")
	# itens 1, 2, 3 e 6: cenário vivo entrou sem mexer no jogo, sem treco voando
	var cv = m.cenario_vivo
	if cv == null:
		falha.call("cenário vivo não montou")
	else:
		if cv.astrolabio_aneis < 8:
			falha.call("astrolábio fragmentado fraco: %d arcos" % cv.astrolabio_aneis)
		if cv.pedras_suspensas < 10:
			falha.call("poucas pedras suspensas: %d" % cv.pedras_suspensas)
		if cv.falesias_extras < 30:
			falha.call("falésias blending fracas: %d rochas" % cv.falesias_extras)
		if cv.props_biomas < 12:
			falha.call("biomas sem personalidade: %d marcos" % cv.props_biomas)
	# variação determinística: mesma posição, mesmo giro; casas vizinhas diferem
	var a := Node3D.new()
	var b := Node3D.new()
	var c := Node3D.new()
	a.position = Vector3(-28, 0, 23)
	m._variar_construcao(a, "casa_grande", false)
	b.position = Vector3(-28, 0, 23)
	m._variar_construcao(b, "casa_grande", false)
	c.position = Vector3(28, 0, 23)
	m._variar_construcao(c, "casa_grande", false)
	if a.rotation_degrees.y != b.rotation_degrees.y or a.scale != b.scale:
		falha.call("variação das construções não é determinística")
	if a.scale == c.scale and a.rotation_degrees.y == c.rotation_degrees.y:
		falha.call("construções espelhadas saíram idênticas, sem variação")
	if a.scale.x > 1.0 or a.scale.z > 1.0:
		falha.call("variação no jogável passou da colisão (escala no plano > 1)")
	a.free()
	b.free()
	c.free()
	sim.remove_child(m)
	m.free()
	return problemas
