extends RefCounted
# A névoa é medida por um caminho rápido e repartido entre os quadros (arena3d/jogo_base.gd). Aqui ela é
# comparada, célula por célula, com a conta simples e lenta, nos dois formatos de mapa. A luta é de mentira: hoje a
# Disputa das Runas joga sem névoa (main.gd, MODOS_SEM_NEVOA) e isso é testado em teste_runas.gd.

const CONTAS := preload("res://nucleo/contas.gd")
const JOGO := preload("res://arena3d/jogo_base.gd")
const MAPAS := {"Ilhas Partidas": "res://arena3d/mapa_runas.gd", "Ascensão": "res://arena3d/mapa_modular.gd"}


class Luta:
	var P: Array = []
	var mode := "ffa"
	func visao_time() -> int:
		return 0
	func modo_sem_nevoa() -> bool:
		return false


class Alguem:
	var team := 0
	var hp := 1.0
	var x := 0.0
	var y := 0.0


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var nativa = CONTAS.nevoa
	if nativa == null and OS.get_name() in ["Windows", "Linux"]:
		problemas.append("Névoa: a biblioteca nativa não abriu")
	_conferir("GDScript", null, problemas)
	if nativa != null:
		_conferir("C++", nativa, problemas)
		_mesmos_bytes(nativa, problemas)
	CONTAS.nevoa = nativa
	return problemas


# as duas versões mandam para a placa a mesma máscara, byte a byte
static func _mesmos_bytes(nativa, problemas: Array) -> void:
	for nome in MAPAS:
		var fotos: Array = []
		for versao in [nativa, null]:
			CONTAS.nevoa = versao
			var cena = JOGO.new()
			cena.mapa = load(MAPAS[nome]).new()
			cena._tem_mirante = cena.mapa.has_method("revela_mirante")
			cena.sim = Luta.new()
			for i in range(5):
				cena.sim.P.append(Alguem.new())
			cena._criar_fog()
			var serie: Array = []
			for passo in range(25):
				for i in range(5):
					var ang := passo * 0.21 + i * 1.3
					cena.sim.P[i].x = cena.CENTRO.x + cos(ang) * 0.33 * cena.mapa.larg * cena.PPM
					cena.sim.P[i].y = cena.CENTRO.y + sin(ang * 1.4) * 0.33 * cena.mapa.prof * cena.PPM
				cena._passo_fog()
				var mudou: bool = cena._suavizar_fog(0.06)
				serie.append([mudou, cena._fog_bytes.duplicate(), cena._fog_fila.duplicate(), cena._fog_visto.duplicate(), cena._fog_marca.duplicate()])
			fotos.append(serie)
			cena.mapa.free()
			cena.free()
		for passo in range(fotos[0].size()):
			if fotos[0][passo] != fotos[1][passo]:
				var quais := range(5).filter(func(k): return fotos[0][passo][k] != fotos[1][passo][k])
				problemas.append("Névoa (%s): C++ e GDScript dão resultados diferentes no passo %d, campos %s" % [nome, passo, quais])
				break


static func _conferir(versao: String, conta, problemas: Array) -> void:
	CONTAS.nevoa = conta
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	for mapa in MAPAS:
		var nome := "%s, %s" % [mapa, versao]
		var cena = JOGO.new()
		cena.mapa = load(MAPAS[mapa]).new()
		cena._tem_mirante = cena.mapa.has_method("revela_mirante")
		cena.sim = Luta.new()
		for i in range(5):
			cena.sim.P.append(Alguem.new())
		cena._criar_fog()
		for volta in range(3):
			for m in cena.sim.P:
				m.x = cena.CENTRO.x + sorte.randf_range(-0.4, 0.4) * cena.mapa.larg * cena.PPM
				m.y = cena.CENTRO.y + sorte.randf_range(-0.4, 0.4) * cena.mapa.prof * cena.PPM
			if volta == 2 and cena._tem_mirante:   # um deles em cima do Mirante
				var a: Array = cena.mapa.layout.get("mecanicas", {}).get("mirante", {}).get("area", [0, 0, 0, 0])
				cena.sim.P[0].x = cena.CENTRO.x + (a[0] + a[2] * 0.5) * cena.PPM
				cena.sim.P[0].y = cena.CENTRO.y + (a[1] + a[3] * 0.5) * cena.PPM
			var visto: PackedByteArray = cena._fog_visto.duplicate()
			if volta == 0:
				visto.fill(0)
				cena._passo_fog()
			else:
				cena._fog_t = 1.0
				for quadro in range(40):   # o caminho da partida: um pedaço por quadro
					var dt := 1.0 / 60.0
					var lote = cena._fog_agendar(dt) if volta == 2 else null
					var referencia = null
					if lote != null:
						referencia = cena._fog_lote(cena._fog_olhos.slice(0, cena._fog_quantidade(dt)))
						referencia.medir()
					cena._fog_por_quadro(dt, lote)
					if lote != null and (referencia.perto != lote.perto or referencia.marca != lote.marca
							or referencia.dist_vis != lote.dist_vis or referencia.dist_olho != lote.dist_olho):
						problemas.append("Névoa (%s): lote paralelo diferente do sequencial" % nome)
					if quadro > 1 and cena._fog_etapa == 0:
						break
			var certo := _conta_lenta(cena, visto)
			var diferentes := 0
			for i in range(certo.size()):
				if absf(certo[i] - cena._fog_alvo[i]) > 0.0005:
					diferentes += 1
			if diferentes > 0:
				problemas.append("Névoa (%s, volta %d): %d células diferentes da conta simples" % [nome, volta, diferentes])
		if cena._fog_visto.count(1) == 0:
			problemas.append("Névoa (%s): nenhuma célula foi vista, o teste não testou nada" % nome)
		for i in range(80):
			cena._suavizar_fog(0.1)
		if cena._fog_alfa != cena._fog_alvo or not cena._fog_fila.is_empty():
			problemas.append("Névoa (%s): o véu não chega no alvo" % nome)
		cena.mapa.free()
		cena.free()


static func _conta_lenta(cena, visto: PackedByteArray) -> PackedFloat32Array:
	var raio: float = cena.raio_visao_m()
	var fade: float = cena._vis_num("fade_borda_m", 5.5)
	var explorado: float = cena.alfa_explorado()
	var certo := PackedFloat32Array()
	for i in range(cena._fog_alvo.size()):
		var celula := Vector2(-cena.mapa.larg * 0.5 + (i % cena._fog_cols + 0.5) * cena.CELULA_FOG,
			-cena.mapa.prof * 0.5 + (i / cena._fog_cols + 0.5) * cena.CELULA_FOG)
		var enxerga := INF
		var perto := INF
		var mirante := false
		for m in cena.sim.P:
			var olho: Vector2 = cena._metros(m)
			var d := olho.distance_to(celula)
			perto = minf(perto, d)
			if d < cena.VISAO_PERTO or (d <= raio and cena.mapa.linha_visao_livre(olho, celula)):
				enxerga = minf(enxerga, d)
			elif cena._tem_mirante and cena.mapa.revela_mirante(olho, celula):
				mirante = true
		var veu: float = explorado if visto[i] == 1 else cena.alfa_nunca()
		if enxerga < INF:
			veu = explorado * cena.forca_fog(enxerga, raio, fade)
		elif mirante:
			veu = 0.0
		elif perto > raio:
			veu = lerpf(explorado, veu, smoothstep(raio, raio + fade * 0.5, perto))
		certo.append(veu)
	return certo
