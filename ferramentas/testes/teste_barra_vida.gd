extends RefCounted
# Barra de vida (interface/barra_vida.gd) e altura medida no modelo
# (arena3d/topo_heroi.gd), pedidos de Christopher em 23/12/2026:
# 1) a barra inteira fica acima da cabeça de QUALQUER herói, forma e skin, olhando para qualquer lado;
# 2) não flutua longe; 3) a faixa de baixo acompanha as passivas que enchem.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const TOPO := preload("res://arena3d/topo_heroi.gd")
const BARRA := preload("res://interface/barra_vida.gd")
const CASOS := [["arc", ""], ["dk", ""], ["war", ""], ["war", "alpha"], ["brom", ""], ["mag", ""], ["ves", ""],
	["aion", ""], ["atlas", ""], ["atlas", "alpha"], ["atlas", "beta"], ["daiken", ""], ["vorana", ""], ["mori", ""], ["aurelia", ""], ["gravion", ""], ["anthares", ""], ["solenne", ""], ["tekton", ""], ["sirius", ""]]
const INCLINACOES := [60.0]   # câmera única do jogo, 60 graus, decisão de Christopher em 28/12/2026
const FOLGA_MAX_M := 0.60   # sobra máxima, na tela, no lado em que a cabeça aparece mais baixa


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Barra de vida: " + s)
	var cam := Camera3D.new()
	sim.add_child(cam)
	for caso in CASOS:
		if not HV.tem_modelo(caso[0]):
			continue
		var hv = HV.new()
		sim.add_child(hv)
		if hv.configurar(caso[0], "", caso[1]):
			var nome := "%s %s" % caso
			if hv._topo_normal.is_empty():
				falha.call(nome + ": cabeça não foi achada no modelo")
			else:
				_conferir(hv, cam, nome, falha)
			if caso[0] == "brom":
				var normal: float = TOPO.escolher(hv._topo_normal, 60.0).y
				if hv._topo_colosso.is_empty() or TOPO.escolher(hv._topo_colosso, 60.0).y <= normal + 0.1:
					falha.call("Colosso deveria ter a cabeça mais alta que o Brom normal")
		for mi in hv.malhas:
			(mi as MeshInstance3D).material_overlay = null
		sim.remove_child(hv)
		hv.free()
	sim.remove_child(cam)
	cam.free()
	_passivas(sim, falha)
	_topo(sim, falha)
	return problemas


# Gira o herói parado em 8 direções e compara o ponto da barra com a cabeça vista pela câmera.
static func _conferir(hv, cam: Camera3D, nome: String, falha: Callable) -> void:
	hv.ap.play(hv._nome_clipe("idle"), 0.0)
	hv.ap.seek(0.0, true)
	for graus in INCLINACOES:
		cam.rotation = Vector3(-deg_to_rad(graus), 0, 0)
		var cima: Vector3 = cam.global_transform.basis.y
		hv.rotation.y = 0.0
		var barra: float = hv.topo_cabeca_global(cam).dot(cima)
		var osso: int = hv.esqueleto.find_bone("head")
		if osso < 0:
			osso = maxi(hv.esqueleto.find_bone("cabeca"), hv.esqueleto.find_bone("Cabeca"))
		hv.esqueleto.force_update_all_bone_transforms()
		for lado in range(8):
			hv.rotation.y = TAU * lado / 8.0
			if absf(hv.topo_cabeca_global(cam).dot(cima) - barra) > 0.001:
				falha.call("%s: barra muda de altura quando o herói gira" % nome)
			var cabeca: Vector3 = hv.esqueleto.global_transform * hv.esqueleto.get_bone_global_pose(osso).origin
			var sobra := barra - cabeca.dot(cima)
			if sobra < 0.05:
				falha.call("%s: barra em cima da cabeça (lado %d, câmera %d graus)" % [nome, lado, graus])
			if sobra > FOLGA_MAX_M + 0.45 * hv.modelo.scale.y * hv.altura_placa_alvo_m():
				falha.call("%s: barra flutuando %.2f m acima (lado %d)" % [nome, sobra, lado])


static func _passivas(sim, falha: Callable) -> void:
	var c: Dictionary = BARRA.cfg(sim.UI.nome_cfg())
	var campos: Array = sim.net.fields() if sim.net != null else []
	for cls in ["aion", "mag", "atlas"]:
		var m = sim.Fighter.new()
		m.cls = cls
		var p: Dictionary = c.get("passivas", {}).get(cls, {})
		if p.is_empty() or m.get(str(p.get("campo", ""))) == null:
			falha.call("passiva de %s sem campo válido em data/nome_jogador.json" % cls)
			continue
		if not sim.BAL[cls]["skills"]["b"].has(p["maximo"]):
			falha.call("limite da passiva de %s não existe no balance.json" % cls)
		if not campos.is_empty() and not p["campo"] in campos:
			falha.call("passiva de %s não vai pela rede" % cls)
		m.set(p["campo"], 99)
		var r := BARRA.passiva(sim, m, c)
		if r["atual"] != r["maximo"]:
			falha.call("passiva de %s passa do limite" % cls)
		var sem = sim.Fighter.new()
		sem.cls = "war"
		if not BARRA.passiva(sim, sem, c).is_empty() or BARRA.altura_total(m, c) <= BARRA.altura_total(sem, c):
			falha.call("espaço da faixa da passiva errado")


# Barras do topo da partida, pedido de Christopher em 24/12/2026: mesma barra de cima do herói,
# e a do lado direito esvazia para o centro da tela, encostada no retrato.
static func _topo(sim, falha: Callable) -> void:
	var r := Rect2(100, 10, 70, 9)
	if BARRA._fatia(r, 0.0, 0.5) != Rect2(100, 10, 35, 9) or BARRA._fatia(r, 0.0, 0.5, true) != Rect2(135, 10, 35, 9):
		falha.call("barra espelhada do topo não encosta no retrato")
	var c: Dictionary = sim.UI.nome_cfg().get("barra_topo", {})
	if c.is_empty():
		falha.call("bloco barra_topo ausente em data/nome_jogador.json")
	if not FileAccess.get_file_as_string("res://interface/ui_board.gd").contains("BARRA_VIDA.desenhar_painel"):
		falha.call("topo da partida deixou de usar a barra padrão")
