extends "res://arena3d/mapa_base.gd"
# MAPA 3D — Ilha-Templo v2 (66 x 54 m), desenhada pelas regras do doc "Mapas estilo BAPBAP"
# (câmera alta e larga, salas de 8 a 14 m, passagens de 3 a 5 m, nenhuma linha reta que
# cruze o mapa, cobertura a no máximo 5 m de qualquer ponto, borda caindo no vazio).
#
#   centro ....... Santuário: círculo de 16 m, Fonte Rúnica (bloqueia a visão) e 4 tocos
#   NO ........... Bosque: campo de cobertura (troncos, pedras, 3 moitas)
#   NE ........... Geleira: platô aberto com cristais baixos
#   SO ........... Ruínas: labirinto de paredes de arenito
#   SE ........... Forja: vila de forjas pequenas, braseiros, fendas de lava (só pintura)
#   N / S ........ Pátio do Mirante / Cais das Comportas (entre os canais)
#   2 canais ..... curvos, de norte a sul, cruzados por 6 pontes desencontradas
#
# Para mudar o mapa, edite as tabelas abaixo (metros; x = leste, z = sul, câmera ao sul).
# Sólido = [x, z, largura, profundidade, altura, tipo] (altura >= 2,2 bloqueia a visão).
# Os canais são gerados a partir de CANAIS (pontos do traçado) e PONTES.
# Ainda não feito (precisa de regra na simulação): a água dos canais subir e descer,
# a lava dar dano, o Mirante revelar e a alavanca do Cais. Hoje são cenário.

const ILHA_LARG := 66.0
const ILHA_PROF := 54.0
const CANAL_LARG := 5.0      # largura da água (m)
const CANAL_PASSO := 2.5     # comprimento de cada trecho de canal (m)
const PONTE_COMP := 4.2      # comprimento da ponte ao longo do canal (m)

# traçado de cada canal: pontos [x, z] de norte a sul (a água cai da ilha nas duas pontas)
const CANAIS := [
	[[-9.4, -27.5], [-12.7, -18.7], [-14.1, -11.7], [-13.8, -3.1], [-13.0, 0.0], [-9.2, 12.1], [-7.7, 18.9], [-9.4, 27.5]],
	[[9.4, -27.5], [13.3, -16.7], [15.5, -7.8], [13.3, 0.0], [11.8, 4.7], [7.8, 20.6], [8.3, 27.5]],
]
# pontes [canal, z]: as do oeste e do leste ficam em alturas diferentes (sem corredor reto)
const PONTES := [[0, -18.7], [0, -3.1], [0, 18.9], [1, -16.7], [1, 4.7], [1, 20.6]]

const ILHA_SOLIDOS := [
	# vazio: cantos e reentrâncias onde a ilha acaba (bloqueia o corpo; nada é desenhado)
	[-30.5, -24.5, 5.0, 5.0, 0.4, "vazio"],
	[30.5, -24.5, 5.0, 5.0, 0.4, "vazio"],
	[-30.5, 24.5, 5.0, 5.0, 0.4, "vazio"],
	[30.5, 24.5, 5.0, 5.0, 0.4, "vazio"],
	[20.0, -26.0, 7.0, 2.0, 0.4, "vazio"],
	[-20.0, 26.0, 7.0, 2.0, 0.4, "vazio"],
	[-32.0, -13.5, 2.0, 6.0, 0.4, "vazio"],
	[32.0, 13.5, 2.0, 6.0, 0.4, "vazio"],
	# Santuário (centro): Fonte Rúnica alta + 4 tocos girados + pedras soltas na borda
	[0.0, 0.0, 2.4, 2.4, 2.6, "fonte_runica"],
	[-4.3, -4.3, 1.0, 1.0, 1.0, "toco"],
	[4.3, -4.3, 1.0, 1.0, 1.0, "toco"],
	[-4.3, 4.3, 1.0, 1.0, 1.0, "toco"],
	[4.3, 4.3, 1.0, 1.0, 1.0, "toco"],
	[7.5, -2.8, 1.4, 1.4, 0.8, "pedra"],
	[-2.8, -7.6, 1.4, 1.4, 0.8, "pedra"],
	[-7.6, 3.0, 1.4, 1.4, 0.8, "pedra"],
	[3.4, 7.5, 1.4, 1.4, 0.8, "pedra"],
	# meio entre canais: cobertura no caminho do Mirante e do Cais
	[-4.5, -12.5, 2.2, 1.2, 1.0, "mureta"],
	[5.5, -11.0, 1.4, 1.4, 0.9, "pedra"],
	[-5.0, 11.5, 1.4, 1.4, 0.9, "pedra"],
	[4.5, 12.5, 2.2, 1.2, 1.0, "mureta"],
	# Pátio do Mirante (norte): torre que bloqueia a visão + muretas
	[0.0, -22.0, 2.4, 2.4, 3.4, "mirante"],
	[-5.0, -18.5, 3.5, 1.0, 1.0, "mureta"],
	[5.0, -18.5, 3.5, 1.0, 1.0, "mureta"],
	# Cais das Comportas (sul): comporta + muretas
	[0.0, 23.0, 4.0, 1.2, 1.2, "comporta"],
	[-5.0, 18.0, 1.0, 3.5, 1.0, "mureta"],
	[5.0, 18.0, 1.0, 3.5, 1.0, "mureta"],
	# Bosque (NO): campo de cobertura — troncos altos (visão) e pedras baixas
	[-26.5, -20.0, 1.2, 1.2, 3.2, "tronco"],
	[-20.0, -19.5, 1.2, 1.2, 3.2, "tronco"],
	[-25.0, -12.0, 1.2, 1.2, 3.2, "tronco"],
	[-18.5, -8.5, 1.2, 1.2, 3.2, "tronco"],
	[-29.5, -6.0, 1.2, 1.2, 3.2, "tronco"],
	[-23.0, -16.0, 1.8, 1.2, 0.9, "pedra"],
	[-29.0, -15.5, 1.4, 1.4, 0.9, "pedra"],
	[-21.5, -5.0, 1.8, 1.2, 0.9, "pedra"],
	[-17.5, -14.0, 1.4, 1.4, 0.9, "pedra"],
	# Geleira (NE): platô aberto, cristais baixos e um bloco alto
	[20.5, -21.0, 1.3, 1.3, 1.1, "cristal"],
	[25.5, -18.0, 1.3, 1.3, 1.1, "cristal"],
	[22.0, -13.0, 1.3, 1.3, 1.1, "cristal"],
	[28.5, -11.5, 1.3, 1.3, 1.1, "cristal"],
	[20.0, -6.5, 1.3, 1.3, 1.1, "cristal"],
	[26.0, -6.0, 1.3, 1.3, 1.1, "cristal"],
	[27.5, -21.5, 2.2, 2.0, 2.8, "cristal_alto"],
	# Ruínas (SO): labirinto — duas salas de paredes de arenito com portas desencontradas
	[-28.5, 6.0, 3.0, 1.0, 2.6, "ruina"],
	[-22.5, 6.0, 3.0, 1.0, 2.6, "ruina"],
	[-21.0, 8.5, 1.0, 4.0, 2.6, "ruina"],
	[-27.5, 14.0, 5.0, 1.0, 2.6, "ruina"],
	[-30.5, 10.0, 1.0, 5.0, 2.6, "ruina"],
	[-21.5, 17.5, 7.0, 1.0, 2.6, "ruina"],
	[-27.5, 20.0, 1.0, 4.0, 2.6, "ruina"],
	[-18.5, 22.0, 1.0, 4.0, 2.6, "ruina"],
	[-25.5, 10.5, 1.6, 1.0, 1.0, "mureta"],
	[-23.0, 22.5, 1.6, 1.0, 1.0, "mureta"],
	[-17.0, 8.0, 1.0, 1.0, 1.0, "barril"],
	[-24.0, 24.5, 1.0, 1.0, 1.0, "barril"],
	# Forja (SE): forjas pequenas (visão), braseiros e barris baixos
	[21.5, 9.5, 5.0, 4.0, 3.2, "forja"],
	[28.0, 15.5, 4.0, 5.0, 3.2, "forja"],
	[20.5, 21.5, 5.0, 4.0, 3.2, "forja"],
	[25.5, 9.0, 1.0, 1.0, 1.0, "braseiro"],
	[24.0, 18.0, 1.0, 1.0, 1.0, "braseiro"],
	[28.5, 21.5, 1.0, 1.0, 1.0, "braseiro"],
	[17.5, 15.0, 1.0, 1.0, 1.0, "barril"],
	# rotas de fora (oeste e leste): cobertura perto dos spawns de time
	[-25.0, 1.5, 2.2, 1.2, 1.0, "mureta"],
	[24.5, -1.5, 2.2, 1.2, 1.0, "mureta"],
	[-19.0, -1.5, 1.4, 1.4, 0.9, "pedra"],
	[19.0, 2.0, 1.4, 1.4, 0.9, "pedra"],
]
const ILHA_MOITAS := [
	[-24.0, -22.5, 3.6, 2.6],
	[-20.0, -13.0, 3.4, 2.6],
	[-27.0, -9.5, 3.6, 2.6],
	[-12.5, 9.0, 3.0, 2.4],
	[12.0, -9.5, 3.0, 2.4],
	[29.0, 4.0, 3.0, 2.4],
	[-29.0, -1.5, 3.0, 2.4],
]
const ILHA_PROPS := [
	[0, 0, "circulo_tinta"],
	[-5.0, -21.0, "lanterna"],
	[5.0, -21.0, "lanterna"],
	[-3.0, 21.0, "lanterna"],
	[3.0, 21.0, "lanterna"],
]
const ILHA_LOOT := [
	[0.0, 5.8],
	[-21.5, -17.8],
	[24.0, -10.0],
	[-24.0, 8.3],
	[24.5, 13.0],
	[0.0, -16.5],
	[0.0, 16.5],
]
# 1x1/3x3 usam os 2 primeiros (time oeste e leste); o FFA usa todos (pares vizinhos p/ duplas)
const ILHA_SPAWNS := [
	[-28.5, 3.5],
	[28.5, -3.5],
	[-23.5, -24.0],
	[23.5, -22.5],
	[-14.0, 24.0],
	[24.5, 24.0],
	[0.0, -14.5],
	[0.0, 14.5],
	[-19.5, 2.5],
	[19.5, -3.5],
	[4.5, -25.0],
	[-4.0, 25.5],
]

static var _chao_cache: Image
static var _bussola_cache: Image
var pontes_m: Array = []     # [x, z] de cada ponte (metros), calculado dos canais
var trechos_canal: Array = []  # Rect2 (metros) de cada trecho de água


func _init() -> void:
	larg = ILHA_LARG
	prof = ILHA_PROF
	props = ILHA_PROPS
	pontos_loot = ILHA_LOOT
	pontos_spawn = ILHA_SPAWNS
	moitas = ILHA_MOITAS
	solidos = ILHA_SOLIDOS.duplicate()
	_gerar_canais()


# x do canal na altura z (interpola o traçado)
func _x_canal(pts: Array, z: float) -> float:
	for i in range(pts.size() - 1):
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		if z >= float(a[1]) and z <= float(b[1]):
			var t := (z - float(a[1])) / maxf(0.001, float(b[1]) - float(a[1]))
			return lerpf(float(a[0]), float(b[0]), t)
	return float(pts[pts.size() - 1][0]) if z > 0.0 else float(pts[0][0])


func _gerar_canais() -> void:
	for p in PONTES:
		pontes_m.append([_x_canal(CANAIS[int(p[0])], float(p[1])), float(p[1]), int(p[0])])
	for ci in range(CANAIS.size()):
		var pts: Array = CANAIS[ci]
		var z := -ILHA_PROF * 0.5
		while z < ILHA_PROF * 0.5:
			var zc := z + CANAL_PASSO * 0.5
			var na_ponte := false
			for p in pontes_m:
				if int(p[2]) == ci and absf(zc - float(p[1])) < PONTE_COMP * 0.5:
					na_ponte = true
			if not na_ponte:
				var xc := _x_canal(pts, zc)
				# água: bloqueia o corpo (baixa: não bloqueia a visão)
				solidos.append([xc, zc, CANAL_LARG, CANAL_PASSO + 0.05, 0.5, "canal"])
				trechos_canal.append(Rect2(xc - CANAL_LARG * 0.5, z, CANAL_LARG, CANAL_PASSO + 0.05))
			z += CANAL_PASSO


# ponto (metros) fora da ilha? (vazio e fora do retângulo)
func _no_vazio(x: float, z: float) -> bool:
	if absf(x) > ILHA_LARG * 0.5 or absf(z) > ILHA_PROF * 0.5:
		return true
	for s in ILHA_SOLIDOS:
		if str(s[5]) == "vazio":
			var r := Rect2(float(s[0]) - float(s[2]) * 0.5, float(s[1]) - float(s[3]) * 0.5, float(s[2]), float(s[3]))
			if r.has_point(Vector2(x, z)):
				return true
	return false


func _na_agua(x: float, z: float) -> bool:
	for r in trechos_canal:
		if (r as Rect2).has_point(Vector2(x, z)):
			return true
	return false


# bioma de cada ponto: 0 meio (templo), 1 bosque, 2 geleira, 3 ruínas, 4 forja
func _bioma(x: float, z: float) -> int:
	if absf(x) < 15.0:
		return 0
	if z < 0.0:
		return 1 if x < 0.0 else 2
	return 3 if x < 0.0 else 4


# ------------------------------------------------------------------ construção
func construir_async() -> void:
	var _t0 := Time.get_ticks_msec()
	_ambiente()
	print("[loading-mapa] ambiente: %d ms" % (Time.get_ticks_msec() - _t0))
	await get_tree().process_frame
	_t0 = Time.get_ticks_msec()
	await _chao_unificado_async()
	print("[loading-mapa] chao: %d ms" % (Time.get_ticks_msec() - _t0))
	await get_tree().process_frame
	_t0 = Time.get_ticks_msec()
	_agua_e_pontes()
	print("[loading-mapa] agua: %d ms" % (Time.get_ticks_msec() - _t0))
	_t0 = Time.get_ticks_msec()
	for sol in solidos:
		if str(sol[5]) != "canal":
			_solido(sol)
	for prop in props:
		_prop(float(prop[0]), float(prop[1]), str(prop[2]))
	for m in moitas:
		_moita(float(m[0]), float(m[1]), float(m[2]), float(m[3]))
	print("[loading-mapa] solidos_props_moitas: %d ms" % (Time.get_ticks_msec() - _t0))


func construir() -> void:
	var _t0 := Time.get_ticks_msec()
	_ambiente()   # chama _nuvens_e_poeira (trocada abaixo pelo vazio da ilha)
	print("[loading-mapa] ambiente: %d ms" % (Time.get_ticks_msec() - _t0))
	_t0 = Time.get_ticks_msec()
	_chao_unificado()
	print("[loading-mapa] chao: %d ms" % (Time.get_ticks_msec() - _t0))
	_t0 = Time.get_ticks_msec()
	_agua_e_pontes()
	print("[loading-mapa] agua: %d ms" % (Time.get_ticks_msec() - _t0))
	_t0 = Time.get_ticks_msec()
	for s in solidos:
		if str(s[5]) != "canal":
			_solido(s)
	for p in props:
		_prop(float(p[0]), float(p[1]), str(p[2]))
	for m in moitas:
		_moita(float(m[0]), float(m[1]), float(m[2]), float(m[3]))
	print("[loading-mapa] solidos_props_moitas: %d ms" % (Time.get_ticks_msec() - _t0))


# chão pintado por bioma, escuro e pouco saturado (o que é jogo fica saturado).
# Fora da ilha e nos canais o chão é transparente (aparece a água ou o vazio).
# chão pintado por bioma com hierarquia tonal: templo de mármore creme com
# juntas e filete de bronze fosco, bosque verde profundo, geleira azul pedra,
# ruínas de arenito e forja de basalto. Santuário com mármore do tar e anéis
# de bronze discretos (antes: amarelo saturado competindo com os heróis).
# Fora da ilha e nos canais o chão é transparente (água ou vazio).
## Cache do chão pintado: a pintura pixel a pixel levava ~4,4 s (78% da abertura do mapa).
## Ela é determinística, então na 1ª vez grava em user://cache e nas próximas só carrega o PNG.
## A chave muda sozinha se mudar este arquivo, os sólidos ou VERSAO_CHAO (suba o número se
## mudar algo que a chave não enxerga, como a imagem do mármore).
const VERSAO_CHAO := 1
const PASTA_CACHE := "user://cache"
static var usar_cache_chao := true   # testes desligam para comparar com a pintura nova
var chao_do_cache := false           # true = esta montagem veio do cache (teste e telemetria)


func chave_chao() -> String:
	var src: String = get_script().source_code if get_script() != null else ""
	return "%d_%s_%s" % [VERSAO_CHAO, str(src.hash()), str(str(ILHA_SOLIDOS).hash())]


func caminho_cache_chao() -> String:
	return "%s/chao_ilha_%s.png" % [PASTA_CACHE, chave_chao()]


func imagem_chao() -> Image:
	var caminho := caminho_cache_chao()
	chao_do_cache = false
	if usar_cache_chao and _chao_cache != null and FileAccess.file_exists(caminho):
		chao_do_cache = true
		var copia := _chao_cache.duplicate()
		copia.clear_mipmaps()
		return copia
	if usar_cache_chao and FileAccess.file_exists(caminho):
		var lida := Image.load_from_file(caminho)
		if lida != null and lida.get_width() == 1584 and lida.get_height() == 1296:
			lida.convert(Image.FORMAT_RGBA8)
			chao_do_cache = true
			return lida
	var img := pintar_chao()
	if usar_cache_chao:
		DirAccess.make_dir_recursive_absolute(PASTA_CACHE)
		# chaves velhas não acumulam: apaga os PNGs de chão anteriores
		var d := DirAccess.open(PASTA_CACHE)
		if d != null:
			for f in d.get_files():
				if f.begins_with("chao_ilha_") and f.ends_with(".png"):
					d.remove(f)
		if img.save_png(caminho) != OK:
			push_warning("Mapa: não consegui gravar o cache do chão em %s" % caminho)
	return img


func _chao_unificado() -> void:
	var img := imagem_chao()
	img.generate_mipmaps()
	_chao_cache = img
	_aplicar_chao(img)


func pintar_chao() -> Image:
	if _chao_cache != null:
		var copia := _chao_cache.duplicate()
		copia.clear_mipmaps()
		return copia
	var w := 1584
	var h := 1296
	var img: Image
	var cores_r := [0.62, 0.2, 0.48, 0.55, 0.23]
	var cores_g := [0.58, 0.3, 0.56, 0.42, 0.2]
	var cores_b := [0.5, 0.18, 0.62, 0.28, 0.2]
	var vazios: Array = []
	for sol in ILHA_SOLIDOS:
		if str(sol[5]) == "vazio":
			vazios.append([float(sol[0]) - float(sol[2]) * 0.5, float(sol[1]) - float(sol[3]) * 0.5, float(sol[0]) + float(sol[2]) * 0.5, float(sol[1]) + float(sol[3]) * 0.5])
	var gw := w / 6 + 1
	var gh := h / 6 + 1
	var grade := PackedVector4Array()
	grade.resize(gw * gh)
	var gi := 0
	for gy in range(gh):
		for gx in range(gw):
			var gmx := (float(gx * 6) / w - 0.5) * ILHA_LARG
			var gmz := (float(gy * 6) / h - 0.5) * ILHA_PROF
			grade[gi] = Vector4(_ruido(gmx * 0.5, gmz * 0.5, 5), _ruido(gmx * 0.5, gmz * 0.5, 9), _ruido(gmx * 0.4, gmz * 0.4, 31), _ruido(gmx * 1.7, gmz * 1.7, 47))
			gi += 1
	var agua := PackedByteArray()
	agua.resize(w * h)
	for r in trechos_canal:
		var rr := r as Rect2
		var x0 := clampi(int((rr.position.x / ILHA_LARG + 0.5) * w), 0, w - 1)
		var x1 := clampi(int((rr.end.x / ILHA_LARG + 0.5) * w), 0, w - 1)
		var y0 := clampi(int((rr.position.y / ILHA_PROF + 0.5) * h), 0, h - 1)
		var y1 := clampi(int((rr.end.y / ILHA_PROF + 0.5) * h), 0, h - 1)
		for yy in range(y0, y1 + 1):
			var base := yy * w
			for xx in range(x0, x1 + 1):
				agua[base + xx] = 1
	var dados := PackedByteArray()
	dados.resize(w * h * 4)
	var idx := 0
	var pidx := 0
	for py in range(h):
		var mz := (float(py) / h - 0.5) * ILHA_PROF
		var linha_grade := (py / 6) * gw
		for px in range(w):
			if agua[pidx] == 1:
				idx += 4
				pidx += 1
				continue
			var mx := (float(px) / w - 0.5) * ILHA_LARG
			var g: Vector4 = grade[linha_grade + px / 6]
			var bx := mx + (g.x - 0.5) * 1.4
			var bz := mz + (g.y - 0.5) * 1.4
			var fora := false
			for v in vazios:
				if bx >= v[0] and bz >= v[1] and bx < v[2] and bz < v[3]:
					fora = true
					break
			if fora:
				idx += 4
				pidx += 1
				continue
			var n := g.z
			var n2 := g.w
			var bmx := mx + (n - 0.5) * 4.0
			var bmz := mz + (n2 - 0.5) * 4.0
			var b := 0
			if absf(bmx) >= 15.0:
				b = (1 if bmx < 0.0 else 2) if bmz < 0.0 else (3 if bmx < 0.0 else 4)
			var esc := 1.0 - (n * 0.14 + n2 * 0.07)
			var r: float = cores_r[b] * esc
			var gg: float = cores_g[b] * esc
			var bb: float = cores_b[b] * esc
			match b:
				0:
					esc = 1.0 - (n * 0.1 + n2 * 0.05)
					r = 0.52 * esc
					gg = 0.5 * esc
					bb = 0.45 * esc
					if n2 > 0.88:
						r *= 0.9
						gg *= 0.9
						bb *= 0.9
					if absf(fmod(absf(mx) + 0.1, 2.0)) < 0.05 or absf(fmod(absf(mz) + 0.1, 2.0)) < 0.05:
						r *= 0.8
						gg *= 0.8
						bb *= 0.8
					if absf(fmod(absf(mx) + 0.05, 6.0)) < 0.035 or absf(fmod(absf(mz) + 0.05, 6.0)) < 0.035:
						r = lerpf(r, 0.6, 0.55)
						gg = lerpf(gg, 0.47, 0.55)
						bb = lerpf(bb, 0.26, 0.55)
					if absf(mx) < 1.7 or absf(mz) < 1.7:
						r += (1.0 - r) * 0.07
						gg += (1.0 - gg) * 0.07
						bb += (1.0 - bb) * 0.07
				1:
					if n2 > 0.72:
						r += (1.0 - r) * 0.16
						gg += (1.0 - gg) * 0.16
						bb += (1.0 - bb) * 0.16
					if absf(sin(mx * 0.7 + mz * 0.4 + n * 5.0)) < 0.04:
						r = 0.42
						gg = 0.38
						bb = 0.3
				2:
					if absf(sin(mx * 1.1 - mz * 0.6 + n * 7.0)) < 0.035:
						r = 0.72
						gg = 0.8
						bb = 0.86
					if absf(fmod(absf(mx) + 0.1, 3.0)) < 0.05:
						r *= 0.88
						gg *= 0.88
						bb *= 0.88
				3:
					if absf(fmod(absf(mx) + 0.1, 2.0)) < 0.06 or absf(fmod(absf(mz) + 0.1, 2.0)) < 0.06:
						r *= 0.76
						gg *= 0.76
						bb *= 0.76
				4:
					if absf(fmod(absf(mx) + 0.1, 2.4)) < 0.06 or absf(fmod(absf(mz) + 0.1, 2.4)) < 0.06:
						r *= 0.7
						gg *= 0.7
						bb *= 0.7
					if absf(sin(mx * 0.9 + mz * 0.35 + n * 6.0)) < 0.045 and n2 > 0.45:
						r = 0.8
						gg = 0.34
						bb = 0.1
			var d := sqrt(mx * mx + mz * mz)
			if d < 8.0:
				esc = 1.0 - (n * 0.07 + n2 * 0.04)
				r = 0.58 * esc
				gg = 0.55 * esc
				bb = 0.5 * esc
				if n2 > 0.9:
					r *= 0.92
					gg *= 0.92
					bb *= 0.92
			if absf(d - 7.85) < 0.09 or absf(d - 5.65) < 0.06:
				r = lerpf(r, 0.5, 0.38)
				gg = lerpf(gg, 0.4, 0.38)
				bb = lerpf(bb, 0.24, 0.38)
			dados[idx] = int(clampf(r, 0.0, 1.0) * 255.0)
			dados[idx + 1] = int(clampf(gg, 0.0, 1.0) * 255.0)
			dados[idx + 2] = int(clampf(bb, 0.0, 1.0) * 255.0)
			dados[idx + 3] = 255
			idx += 4
			pidx += 1
	img = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, dados)
	_chao_cache = img
	return img


func _aplicar_chao(img: Image) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.94
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(ILHA_LARG, ILHA_PROF)
	mi.mesh = plano
	mi.material_override = mat
	mi.position = Vector3(0, 0.02, 0)
	add_child(mi)
	_bussola_santuario()

func _chao_unificado_async() -> void:
	var w := 1584
	var h := 1296
	var img: Image
	if _chao_cache != null:
		img = _chao_cache
	else:
		var cores_r := [0.62, 0.2, 0.48, 0.55, 0.23]
		var cores_g := [0.58, 0.3, 0.56, 0.42, 0.2]
		var cores_b := [0.5, 0.18, 0.62, 0.28, 0.2]
		var vazios: Array = []
		for sol in ILHA_SOLIDOS:
			if str(sol[5]) == "vazio":
				vazios.append([float(sol[0]) - float(sol[2]) * 0.5, float(sol[1]) - float(sol[3]) * 0.5, float(sol[0]) + float(sol[2]) * 0.5, float(sol[1]) + float(sol[3]) * 0.5])
		var gw := w / 6 + 1
		var gh := h / 6 + 1
		var grade := PackedVector4Array()
		grade.resize(gw * gh)
		var gi := 0
		for gy in range(gh):
			for gx in range(gw):
				var gmx := (float(gx * 6) / w - 0.5) * ILHA_LARG
				var gmz := (float(gy * 6) / h - 0.5) * ILHA_PROF
				grade[gi] = Vector4(_ruido(gmx * 0.5, gmz * 0.5, 5), _ruido(gmx * 0.5, gmz * 0.5, 9), _ruido(gmx * 0.4, gmz * 0.4, 31), _ruido(gmx * 1.7, gmz * 1.7, 47))
				gi += 1
		var agua := PackedByteArray()
		agua.resize(w * h)
		for r in trechos_canal:
			var rr := r as Rect2
			var x0 := clampi(int((rr.position.x / ILHA_LARG + 0.5) * w), 0, w - 1)
			var x1 := clampi(int((rr.end.x / ILHA_LARG + 0.5) * w), 0, w - 1)
			var y0 := clampi(int((rr.position.y / ILHA_PROF + 0.5) * h), 0, h - 1)
			var y1 := clampi(int((rr.end.y / ILHA_PROF + 0.5) * h), 0, h - 1)
			for yy in range(y0, y1 + 1):
				var base := yy * w
				for xx in range(x0, x1 + 1):
					agua[base + xx] = 1
		var dados := PackedByteArray()
		dados.resize(w * h * 4)
		var idx := 0
		var pidx := 0
		for py in range(h):
			if py % 96 == 95:
				await get_tree().process_frame
			var mz := (float(py) / h - 0.5) * ILHA_PROF
			var linha_grade := (py / 6) * gw
			for px in range(w):
				if agua[pidx] == 1:
					idx += 4
					pidx += 1
					continue
				var mx := (float(px) / w - 0.5) * ILHA_LARG
				var g: Vector4 = grade[linha_grade + px / 6]
				var bx := mx + (g.x - 0.5) * 1.4
				var bz := mz + (g.y - 0.5) * 1.4
				var fora := false
				for v in vazios:
					if bx >= v[0] and bz >= v[1] and bx < v[2] and bz < v[3]:
						fora = true
						break
				if fora:
					idx += 4
					pidx += 1
					continue
				var n := g.z
				var n2 := g.w
				var bmx := mx + (n - 0.5) * 4.0
				var bmz := mz + (n2 - 0.5) * 4.0
				var b := 0
				if absf(bmx) >= 15.0:
					b = (1 if bmx < 0.0 else 2) if bmz < 0.0 else (3 if bmx < 0.0 else 4)
				var esc := 1.0 - (n * 0.14 + n2 * 0.07)
				var r: float = cores_r[b] * esc
				var gg: float = cores_g[b] * esc
				var bb: float = cores_b[b] * esc
				match b:
					0:
						esc = 1.0 - (n * 0.1 + n2 * 0.05)
						r = 0.52 * esc
						gg = 0.5 * esc
						bb = 0.45 * esc
						if n2 > 0.88:
							r *= 0.9
							gg *= 0.9
							bb *= 0.9
						if absf(fmod(absf(mx) + 0.1, 2.0)) < 0.05 or absf(fmod(absf(mz) + 0.1, 2.0)) < 0.05:
							r *= 0.8
							gg *= 0.8
							bb *= 0.8
						if absf(fmod(absf(mx) + 0.05, 6.0)) < 0.035 or absf(fmod(absf(mz) + 0.05, 6.0)) < 0.035:
							r = lerpf(r, 0.6, 0.55)
							gg = lerpf(gg, 0.47, 0.55)
							bb = lerpf(bb, 0.26, 0.55)
						if absf(mx) < 1.7 or absf(mz) < 1.7:
							r += (1.0 - r) * 0.07
							gg += (1.0 - gg) * 0.07
							bb += (1.0 - bb) * 0.07
					1:
						if n2 > 0.72:
							r += (1.0 - r) * 0.16
							gg += (1.0 - gg) * 0.16
							bb += (1.0 - bb) * 0.16
						if absf(sin(mx * 0.7 + mz * 0.4 + n * 5.0)) < 0.04:
							r = 0.42
							gg = 0.38
							bb = 0.3
					2:
						if absf(sin(mx * 1.1 - mz * 0.6 + n * 7.0)) < 0.035:
							r = 0.72
							gg = 0.8
							bb = 0.86
						if absf(fmod(absf(mx) + 0.1, 3.0)) < 0.05:
							r *= 0.88
							gg *= 0.88
							bb *= 0.88
					3:
						if absf(fmod(absf(mx) + 0.1, 2.0)) < 0.06 or absf(fmod(absf(mz) + 0.1, 2.0)) < 0.06:
							r *= 0.76
							gg *= 0.76
							bb *= 0.76
					4:
						if absf(fmod(absf(mx) + 0.1, 2.4)) < 0.06 or absf(fmod(absf(mz) + 0.1, 2.4)) < 0.06:
							r *= 0.7
							gg *= 0.7
							bb *= 0.7
						if absf(sin(mx * 0.9 + mz * 0.35 + n * 6.0)) < 0.045 and n2 > 0.45:
							r = 0.8
							gg = 0.34
							bb = 0.1
				var d := sqrt(mx * mx + mz * mz)
				if d < 8.0:
					esc = 1.0 - (n * 0.07 + n2 * 0.04)
					r = 0.58 * esc
					gg = 0.55 * esc
					bb = 0.5 * esc
					if n2 > 0.9:
						r *= 0.92
						gg *= 0.92
						bb *= 0.92
				if absf(d - 7.85) < 0.09 or absf(d - 5.65) < 0.06:
					r = lerpf(r, 0.5, 0.38)
					gg = lerpf(gg, 0.4, 0.38)
					bb = lerpf(bb, 0.24, 0.38)
				dados[idx] = int(clampf(r, 0.0, 1.0) * 255.0)
				dados[idx + 1] = int(clampf(gg, 0.0, 1.0) * 255.0)
				dados[idx + 2] = int(clampf(bb, 0.0, 1.0) * 255.0)
				dados[idx + 3] = 255
				idx += 4
				pidx += 1
		img = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, dados)
		img.generate_mipmaps()
		_chao_cache = img
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.94
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(ILHA_LARG, ILHA_PROF)
	mi.mesh = plano
	mi.material_override = mat
	mi.position = Vector3(0, 0.02, 0)
	add_child(mi)
	_bussola_santuario()

# bússola celestial do tar como medalhão do Santuário, recortada em círculo
# e apagada para assentar no mármore sem competir com os heróis
func _bussola_santuario() -> void:
	var fonte := _imagem_importada("bussola")
	if fonte == null:
		return
	var img: Image
	if _bussola_cache != null:
		img = _bussola_cache
	else:
		img = fonte.duplicate() as Image
		img.convert(Image.FORMAT_RGBA8)
		var n := img.get_width()
		var dados := img.get_data()
		for y in range(n):
			var dy := float(y) / n - 0.5
			for x in range(n):
				var dx := float(x) / n - 0.5
				var d := sqrt(dx * dx + dy * dy)
				dados[(y * n + x) * 4 + 3] = int(clampf((0.5 - d) * 24.0, 0.0, 1.0) * 255.0)
		img = Image.create_from_data(n, img.get_height(), false, Image.FORMAT_RGBA8, dados)
		img.generate_mipmaps()
		_bussola_cache = img
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.albedo_color = Color(0.48, 0.46, 0.43)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.9
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(11.2, 11.2)
	mi.mesh = plano
	mi.material_override = mat
	mi.position = Vector3(0, 0.045, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# água dos canais (mais baixa que o chão), beiradas de pedra e as pontes
# vazio em volta da ilha (substitui a rocha e as nuvens da Pedraluz): um poço
# escuro bem abaixo do chão, para a borda ler como "queda" (regra R15), com um
# véu de nuvem bem fraco lá embaixo. Onde mudar: a cor está em _mat("abismo").
func _nuvens_e_poeira() -> void:
	_caixa(Vector3(400.0, 0.2, 400.0), Vector3(0.0, -12.0, 0.0), "abismo")
	# saia de rocha logo abaixo da borda da ilha (dá espessura ao penhasco)
	_caixa(Vector3(larg - 1.0, 2.5, prof - 1.0), Vector3(0.0, -2.0, 0.0), "basalto")
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(300.0, 220.0)
	mi.mesh = plano
	var nm := StandardMaterial3D.new()
	nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nm.albedo_texture = _tex_nuvens()
	nm.albedo_color = Color(0.55, 0.5, 0.75, 0.35)
	nm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = nm
	mi.position = Vector3(0.0, -7.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _agua_e_pontes() -> void:
	for r in trechos_canal:
		var c: Vector2 = (r as Rect2).get_center()
		_caixa(Vector3(r.size.x, 0.12, r.size.y), Vector3(c.x, -0.55, c.y), "agua_ilha")
		_caixa(Vector3(r.size.x + 0.7, 0.95, r.size.y), Vector3(c.x, -1.08, c.y), "pedra_mural_escura")
		# beirada clara dos dois lados: a margem lê como pedra trabalhada e
		# marca onde o corpo para, sem linha de cor de jogo
		_caixa(Vector3(0.35, 0.28, r.size.y), Vector3(c.x - r.size.x * 0.5 - 0.12, -0.12, c.y), "marmore_ilha")
		_caixa(Vector3(0.35, 0.28, r.size.y), Vector3(c.x + r.size.x * 0.5 + 0.12, -0.12, c.y), "marmore_ilha")
	for p in pontes_m:
		var x := float(p[0])
		var z := float(p[1])
		# ponte de pedra: tabuleiro de mármore, laterais de pedra mural,
		# filete de bronze e postes baixos com chama nas quatro pontas
		_caixa(Vector3(CANAL_LARG + 1.8, 0.32, PONTE_COMP), Vector3(x, -0.08, z), "marmore_ilha")
		_caixa(Vector3(0.34, 0.55, PONTE_COMP), Vector3(x - CANAL_LARG * 0.5 - 0.72, 0.22, z), "pedra_mural")
		_caixa(Vector3(0.34, 0.55, PONTE_COMP), Vector3(x + CANAL_LARG * 0.5 + 0.72, 0.22, z), "pedra_mural")
		_caixa(Vector3(0.4, 0.1, PONTE_COMP), Vector3(x - CANAL_LARG * 0.5 - 0.72, 0.55, z), "bronze")
		_caixa(Vector3(0.4, 0.1, PONTE_COMP), Vector3(x + CANAL_LARG * 0.5 + 0.72, 0.55, z), "bronze")
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var px: float = x + sx * (CANAL_LARG * 0.5 + 0.72)
				var pz: float = z + sz * (PONTE_COMP * 0.5 - 0.25)
				_caixa(Vector3(0.3, 0.85, 0.3), Vector3(px, 0.42, pz), "pedra_mural")
				_chama(px, 1.05, pz)


func _moita(x: float, z: float, l: float, p: float) -> void:
	# moita de bosque profundo: verde escuro dessaturado em massas variadas,
	# longe do verde-limão fluorescente anterior. Continua legível como
	# esconderijo pelo volume e pela sombra, não pela cor de jogo.
	var mat := _mat("moita")
	var mat2 := _mat("moita_clara")
	for k in range(7):
		var ang := k * 0.95
		var raio := minf(l, p) * (0.34 + 0.1 * sin(k * 2.7))
		var off := Vector3(cos(ang) * l * 0.26, 0.0, sin(ang) * p * 0.24)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = raio
		sm.height = raio * 1.25
		sm.radial_segments = 10
		sm.rings = 5
		mi.mesh = sm
		mi.material_override = mat2 if k % 3 == 0 else mat
		mi.position = Vector3(x, 0.42 + 0.08 * sin(k * 1.9), z) + off
		mi.scale = Vector3(1.15, 0.78, 1.15)
		add_child(mi)


func _solido(s: Array) -> void:
	var x := float(s[0])
	var z := float(s[1])
	var lg := float(s[2])
	var pf := float(s[3])
	var alt := float(s[4])
	var tipo := str(s[5])
	var rect := Rect2(x - lg * 0.5, z - pf * 0.5, lg, pf)
	match tipo:
		"vazio":
			return
		"fonte_runica":
			altos.append(rect)
			_caixa(Vector3(lg + 1.4, 0.45, pf + 1.4), Vector3(x, 0.22, z), "pedra_mural", rect)
			var fuste := MeshInstance3D.new()
			var fc := CylinderMesh.new()
			fc.top_radius = lg * 0.38
			fc.bottom_radius = lg * 0.52
			fc.height = alt
			fc.radial_segments = 18
			fuste.mesh = fc
			var fm := _mat("marmore_ilha").duplicate() as StandardMaterial3D
			fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH   # dither opaco, sem quebrar ordenacao nem sombra
			fuste.material_override = fm
			_fade.append({"mat": fm, "rect": rect, "alfa": 1.0})
			fuste.position = Vector3(x, alt * 0.5, z)
			add_child(fuste)
			var anel_f := MeshInstance3D.new()
			var acf := CylinderMesh.new()
			acf.top_radius = lg * 0.42
			acf.bottom_radius = lg * 0.44
			acf.height = 0.14
			acf.radial_segments = 18
			anel_f.mesh = acf
			anel_f.material_override = _mat("bronze")
			anel_f.position = Vector3(x, alt + 0.08, z)
			add_child(anel_f)
			# cristal celeste contido no lugar do bloco ciano: pequeno,
			# emissão baixa, cor de céu e não de interface
			var cr := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.04
			cc.bottom_radius = 0.3
			cc.height = 0.8
			cc.radial_segments = 6
			cr.mesh = cc
			cr.material_override = _mat("runa")
			cr.position = Vector3(x, alt + 0.7, z)
			cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(cr)
			_estandarte_ilha(x - lg * 0.72, alt - 0.35, z + pf * 0.42)
			_estandarte_ilha(x + lg * 0.72, alt - 0.35, z + pf * 0.42)
		"mirante":
			altos.append(rect)
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "pedra_mural", rect)
			_caixa(Vector3(lg + 0.45, 0.28, pf + 0.45), Vector3(x, alt + 0.14, z), "marmore_ilha", rect)
			_telhado(x, z, lg, pf, alt + 0.28, rect, "telha_ilha", 34.0)
			_estandarte_ilha(x, alt - 0.15, z + pf * 0.5 + 0.06)
			_chama(x, alt + 1.55, z)
		"tronco":
			altos.append(rect)
			var tr := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = lg * 0.32
			cil.bottom_radius = lg * 0.45
			cil.height = alt
			cil.radial_segments = 8
			tr.mesh = cil
			tr.material_override = _mat("madeira")
			tr.position = Vector3(x, alt * 0.5, z)
			add_child(tr)
			_copa(x, alt + 0.3, z, 1.7)
		"cristal", "cristal_alto":
			if alt >= ALTURA_VISAO:
				altos.append(rect)
			var cr := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.05
			cc.bottom_radius = minf(lg, pf) * 0.55
			cc.height = alt
			cc.radial_segments = 5
			cr.mesh = cc
			cr.material_override = _mat("cristal")
			cr.position = Vector3(x, alt * 0.5, z)
			cr.rotation_degrees.y = x * 17.0
			add_child(cr)
		"ruina":
			altos.append(rect)
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "arenito", rect)
			# topo claro de mármore com filete de bronze: a parede lê como
			# obstáculo de visão pelo contraste do topo contra o chão
			_caixa(Vector3(lg + 0.24, 0.24, pf + 0.24), Vector3(x, alt + 0.12, z), "arenito_topo", rect)
			_caixa(Vector3(lg + 0.3, 0.09, pf + 0.3), Vector3(x, alt + 0.28, z), "bronze", rect)
		"forja":
			altos.append(rect)
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "basalto", rect)
			_telhado(x, z, lg, pf, alt, rect, "telha_ilha", 30.0)
			_chama(x + lg * 0.3, 0.6, z + pf * 0.5 + 0.2)
		"braseiro":
			_caixa(Vector3(lg, alt * 0.7, pf), Vector3(x, alt * 0.35, z), "basalto")
			_chama(x, alt * 0.7 + 0.2, z)
		"barril":
			var br := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = lg * 0.45
			bc.bottom_radius = lg * 0.45
			bc.height = alt
			bc.radial_segments = 10
			br.mesh = bc
			br.material_override = _mat("barril")
			br.position = Vector3(x, alt * 0.5, z)
			add_child(br)
		"toco":
			# pilar baixo do Santuário: pedra mural, capitel de mármore e chama
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "pedra_mural")
			_caixa(Vector3(lg + 0.28, 0.2, pf + 0.28), Vector3(x, alt + 0.1, z), "marmore_ilha")
			_chama(x, alt + 0.5, z)
		"pedra":
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "pedra_mural")
			_caixa(Vector3(lg + 0.16, 0.16, pf + 0.16), Vector3(x, alt + 0.08, z), "marmore_ilha")
		"mureta":
			# cobertura baixa com topo claro: lê como proteção sem virar parede
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "pedra_mural")
			_caixa(Vector3(lg + 0.18, 0.18, pf + 0.18), Vector3(x, alt + 0.09, z), "marmore_ilha")
		"comporta":
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "madeira")
			_caixa(Vector3(0.4, alt + 0.8, 0.4), Vector3(x - lg * 0.5, (alt + 0.8) * 0.5, z), "pedra_mural")
			_caixa(Vector3(0.4, alt + 0.8, 0.4), Vector3(x + lg * 0.5, (alt + 0.8) * 0.5, z), "pedra_mural")
			_caixa(Vector3(lg + 0.5, 0.22, 0.5), Vector3(x, alt + 0.9, z), "bronze")
			_estandarte_ilha(x, alt + 0.75, z + pf * 0.5 + 0.35)
		_:
			super._solido(s)


# luz da ilha: sol menos quente e saturação contida, para o cabelo preto do
# Valeron continuar preto e a Vesper separar capa, capuz e corpo. Céu azul
# profundo com horizonte dourado suave, identidade celestial da Ilha 8,5.
func _ambiente() -> void:
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color(0.14, 0.28, 0.58)
	ceu.sky_horizon_color = Color(0.92, 0.74, 0.52)
	ceu.sky_curve = 0.09
	ceu.ground_bottom_color = Color(0.3, 0.28, 0.42)
	ceu.ground_horizon_color = Color(0.88, 0.7, 0.5)
	ceu.sun_angle_max = 18.0
	ceu.sun_curve = 0.06
	var sky := Sky.new()
	sky.sky_material = ceu
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.36
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.05
	env.adjustment_brightness = 0.98
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.06
	env.fog_enabled = true
	env.fog_light_color = Color(0.84, 0.78, 0.7)
	env.fog_density = 0.0012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.97, 0.92)   # luz principal quase neutra, calor fica no ambiente
	sol.light_energy = 1.04
	sol.shadow_enabled = true
	sol.shadow_opacity = 0.62
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 160.0
	sol.rotation_degrees = Vector3(-50, -35, 0)
	add_child(sol)
	_nuvens_e_poeira()


# círculo do centro sem enso (pincelada aposentada): estrado baixo de
# mármore em dois degraus sob a bússola pintada no chão
func _prop(x: float, z: float, tipo: String) -> void:
	if tipo == "circulo_tinta":
		for i in range(2):
			var degrau := MeshInstance3D.new()
			var dc := CylinderMesh.new()
			dc.top_radius = 3.4 - i * 0.55
			dc.bottom_radius = 3.5 - i * 0.55
			dc.height = 0.14
			dc.radial_segments = 36
			degrau.mesh = dc
			degrau.material_override = _mat("marmore_ilha" if i == 0 else "pedra_mural")
			degrau.position = Vector3(x, 0.07 + i * 0.13, z)
			add_child(degrau)
		return
	super._prop(x, z, tipo)


# copa em massas sobrepostas de verde profundo com flores douradas da
# textura copa, no lugar da esfera única
func _copa(x: float, y: float, z: float, raio: float) -> void:
	for k in range(4):
		var ang := k * 1.7
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := raio * (0.72 if k == 0 else 0.52)
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 12
		sm.rings = 7
		mi.mesh = sm
		mi.material_override = _mat("copa_ilha")
		mi.position = Vector3(x + cos(ang) * raio * 0.42, y + (0.35 if k == 0 else 0.0),
			z + sin(ang) * raio * 0.42)
		mi.scale = Vector3(1.12, 0.74, 1.12)
		add_child(mi)


# estandarte do tar pendurado numa face sul, tecido vermelho com sol dourado
func _estandarte_ilha(x: float, y_topo: float, z: float) -> void:
	_caixa(Vector3(0.9, 0.07, 0.07), Vector3(x, y_topo, z), "bronze")
	var pano := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.72, 1.4)
	pano.mesh = quad
	pano.material_override = _mat("estandarte_ilha")
	pano.position = Vector3(x, y_topo - 0.72, z)
	pano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pano)


func _imagem_importada(nome: String) -> Image:
	var chave := "img_" + nome
	if _tex.has(chave):
		return _tex[chave]
	var tex := load("res://assets/arena3d/%s.png" % nome) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	_tex[chave] = img
	return img


func _mat_textura(nome: String, escala: float, tinta: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/arena3d/%s.png" % nome)
	m.albedo_color = tinta
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(escala, escala, escala)
	m.roughness = 0.88
	return m


func _mat(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var m: StandardMaterial3D
	match kind:
		"abismo":
			m = StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.08, 0.08, 0.16)
		"marmore_ilha":
			m = _mat_textura("marmore_chao", 0.0469, Color(0.58, 0.55, 0.5))
		"pedra_mural":
			m = _mat_textura("pedra_mural", 0.0469, Color(0.6, 0.56, 0.5))
		"pedra_mural_escura":
			m = _mat_textura("pedra_mural", 0.0469, Color(0.42, 0.4, 0.42))
		"arenito":
			# parede das ruínas: pedra mural tingida de arenito quente,
			# escura o bastante para o topo claro marcar o obstáculo
			m = _mat_textura("pedra_mural", 0.0469, Color(0.66, 0.52, 0.38))
		"arenito_topo":
			m = _mat_textura("marmore_chao", 0.0469, Color(0.92, 0.88, 0.8))
		"basalto":
			m = _mat_textura("pedra_mural", 0.0469, Color(0.34, 0.32, 0.36))
		"telha_ilha":
			m = _mat_textura("telha", 0.0469, Color(0.78, 0.66, 0.6))
		"estandarte_ilha":
			m = StandardMaterial3D.new()
			m.albedo_texture = load("res://assets/arena3d/estandarte.png")
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m.roughness = 0.92
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"bronze":
			m = StandardMaterial3D.new()
			m.albedo_color = Color(0.62, 0.48, 0.26)
			m.metallic = 0.55
			m.roughness = 0.42
		"agua_ilha":
			# água profunda de canal celestial: azul petróleo, brilho contido,
			# sem o azul claro chapado com emissão de interface
			m = StandardMaterial3D.new()
			m.albedo_color = Color(0.02, 0.1, 0.22)
			m.roughness = 0.9
			m.metallic = 0.0
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		"moita", "moita_clara", "copa_ilha", "cristal", "runa", "barril":
			m = StandardMaterial3D.new()
			m.roughness = 0.92
			match kind:
				"moita":
					m.albedo_color = Color(0.07, 0.18, 0.09)
				"moita_clara":
					m.albedo_color = Color(0.11, 0.26, 0.12)
				"copa_ilha":
					m.albedo_texture = _tex_pixel("copa")
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
					m.uv1_triplanar = true
					m.uv1_world_triplanar = true
					m.uv1_scale = Vector3(0.375, 0.375, 0.375)   # textura de 64 px a 24 texels por metro
					m.albedo_color = Color(0.82, 0.88, 0.8)
				"cristal":
					m.albedo_color = Color(0.55, 0.76, 0.9)
					m.emission_enabled = true
					m.emission = Color(0.3, 0.55, 0.85)
					m.emission_energy_multiplier = 0.3
					m.roughness = 0.3
				"runa":
					m.albedo_color = Color(0.3, 0.62, 0.72)
					m.emission_enabled = true
					m.emission = Color(0.25, 0.6, 0.72)
					m.emission_energy_multiplier = 0.5
					m.roughness = 0.3
				"barril":
					m.albedo_color = Color(0.45, 0.17, 0.13)
		_:
			return super._mat(kind)
	m.next_pass = _zona_superficie()
	_mats[kind] = m
	return m

