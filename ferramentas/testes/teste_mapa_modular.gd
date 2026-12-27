extends RefCounted
# MAPA MODULAR (arena3d/mapa_modular.gd + data/mapas3d/): confere o kit, o layout e a planta.
# Critérios de aceitação (ver arena3d/MAPA_DEFINITIVO.md):
#   A. dados: kit e layout lidos, toda peça existe, rotação 0/90/180/270, posição no snap de 0,5 m
#   B. peça apoiada: todos os cantos da pegada sobre chão andável (nada flutuando no vazio/água/ponte)
#   C. colisões de peças não se sobrepõem (nem peça encaixada em peça: z-fighting)
#   D. visual = colisão: parte que toca o chão está dentro da colisão; colisão tem parte que a desenhe
#   E. pontes bem formadas: água dos 2 lados, terra nas 2 pontas, passagem >= 4 m
#   F. navegação: todo chão livre alcançável do centro; spawns e loot livres; caminho do bot (A*) existe
#   G. justiça: caminho spawn->centro igual para os 2 times (<= 3%), <= 10 s a 5 m/s; os 8 primeiros
#      spawns do FFA a >= 20 m entre si e os 60 a >= 4 m; um spawn de time não vê o outro
#   H. cobertura a no máximo 8 m de qualquer ponto andável
#   I. simetria de espelho (x -> -x) no terreno e nas peças
#   J. nenhuma linha reta livre de mais de 50 m passa a 10 m do centro (o mapa tem 105 m;
#      a visão alcança 13 m, então isto só evita corredor reto de ponta a ponta)
#   K. becos: nenhum bolsão de >= 20 m2 atrás de um estrangulamento de <= 3 m
#   L. grafo de zonas: toda zona com 2+ ligações e nenhuma ligação que, cortada, separe o grafo
#   M. câmera: peça alta (>= 2,2 m) com mais de 2 m no sentido L-O tem fade; parede alta só N-S;
#      muro de corredor vai nos dois sentidos, mas com 2,4 m no máximo
#   N. fade: herói logo ao norte de peça alta é tapado; longe, não
#   O. desempenho: monta em < 1,5 s (headless), < 800 malhas, < 320 retângulos de colisão
# Devolve a lista de problemas.

const MAPA := preload("res://arena3d/mapa_modular.gd")
const JOGO := preload("res://arena3d/jogo_base.gd")
const PASSO := 0.5        # grade de navegação do teste (m)
const RAIO := 0.6         # corpo do herói (14 px / 24 px por m)
const VEL := 5.0          # m/s de referência (herói médio, ~120 px/s)


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Mapa modular: " + s)
	var t0 := Time.get_ticks_msec()
	var m = MAPA.new()
	sim.add_child(m)
	m.construir()
	var ms_montar := Time.get_ticks_msec() - t0
	if m.erro != "":
		falha.call(m.erro)
		sim.remove_child(m)
		m.free()
		return problemas
	var kit: Dictionary = m.kit
	var lay: Dictionary = m.layout
	# Parâmetros de pintura sem valor padrão precisam vir do arquivo de biomas.
	var piso: ShaderMaterial = m.piso_pintado
	for linha in piso.shader.code.split("\n"):
		if not linha.begins_with("uniform ") or "=" in linha or "sampler" in linha:
			continue
		# No checkout CRLF o retorno de carro vem depois do ponto e vírgula.
		var nome := str(linha.get_slice(" ", 2)).strip_edges().trim_suffix(";")
		var valor = piso.get_shader_parameter(nome)
		if valor == null:
			falha.call("parâmetro do piso sem dado: " + nome)
		elif (nome.begins_with("limites_") or nome.begins_with("transicao_") or nome in ["largura_ronda", "largura_desvio", "largura_ramal"]) and valor.x >= valor.y:
			falha.call("intervalo de pintura invertido ou vazio: " + nome)
	# A. dados
	if float(kit["grade"]["celula_terreno_m"]) != m.CELULA:
		falha.call("célula do kit (%s) diferente da do código (%s)" % [kit["grade"]["celula_terreno_m"], m.CELULA])
	for p in lay["pecas"]:
		if not kit["pecas"].has(str(p[0])):
			falha.call("peça %s não existe no kit" % p[0])
		if not int(p[3]) in [0, 90, 180, 270]:
			falha.call("peça %s com rotação %s (só 0/90/180/270)" % [p[0], p[3]])
		if absf(fmod(float(p[1]) * 2.0, 1.0)) > 0.001 or absf(fmod(float(p[2]) * 2.0, 1.0)) > 0.001:
			falha.call("peça %s fora do snap de 0,5 m em (%s, %s)" % [p[0], p[1], p[2]])
	for linha in m.terreno:
		if linha.length() != m.n_col:
			falha.call("terreno com linhas de tamanhos diferentes")
			break
		for ch in linha:
			if not kit["terreno"].has(ch):
				falha.call("caractere de terreno sem legenda: '%s'" % ch)
	# cada quadrante responde pelo bioma certo (chão, props e som dos passos usam esta mesma conta)
	for par in [["jardim", -30, -30], ["gelo", 30, -30], ["deserto", -30, 30], ["lava", 30, 30], ["centro", 0, 3]]:
		if m.props_biomas.bioma_em(par[1], par[2]) != par[0]:
			falha.call("bioma errado em (%d, %d): %s, era para ser %s" % [par[1], par[2], m.props_biomas.bioma_em(par[1], par[2]), par[0]])
	# B. apoiada
	for inst in m.instancias:
		var t: Array = kit["pecas"][inst["id"]]["tam"]
		var g: Array = m.girar_rect([0, 0, t[0], t[2]], inst["rot"])
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var c: String = m.celula(inst["x"] + sx * (float(g[2]) * 0.5 - 0.01), inst["z"] + sz * (float(g[3]) * 0.5 - 0.01))
				if not m.anda(c) or c == "=":
					falha.call("%s em (%s, %s) com canto fora do chão ('%s')" % [inst["id"], inst["x"], inst["z"], c])
	# Peças pequenas ficam fora das rotas da arena, inclusive nas novas alas.
	for inst in m.instancias:
		if inst["id"] in ["lanterna", "alavanca", "pedestal", "caixote"] and not inst["rects"].is_empty():
			falha.call("obstáculo pequeno na rota: %s" % inst["id"])
	for x in [-36.0, 36.0]:
		for z in [-36.0, 36.0]:
			if not m.anda(m.celula(x, z)):
				falha.call("canto do mapa sem chão em (%s, %s)" % [x, z])
	# C. sobreposição
	var todos: Array = []
	for inst in m.instancias:
		for r in inst["rects"]:
			todos.append([r, inst["id"]])
	for a in range(todos.size()):
		for b in range(a + 1, todos.size()):
			var ra: Rect2 = todos[a][0]
			var rb: Rect2 = todos[b][0]
			if ra.grow(-0.001).intersects(rb.grow(-0.001)):
				falha.call("colisão de %s sobrepõe %s em %s" % [todos[a][1], todos[b][1], ra.position])
	# D. visual = colisão (por peça do kit, na rotação 0)
	for id in kit["pecas"].keys():
		var pc: Dictionary = kit["pecas"][id]
		var cols: Array = pc.get("colisao", [])
		var chao: Array = []   # Rect2 das partes que tocam o chão
		for parte in pc.get("partes", []):
			var pos: Array = parte.get("pos", [0, 0, 0])
			var forma := str(parte.get("forma", ""))
			var base := 99.0
			var r := Rect2()
			if forma == "caixa":
				var tm: Array = parte["tam"]
				base = float(pos[1]) - float(tm[1]) * 0.5
				r = Rect2(float(pos[0]) - float(tm[0]) * 0.5, float(pos[2]) - float(tm[2]) * 0.5, float(tm[0]), float(tm[2]))
			elif forma == "cilindro":
				var rr := maxf(float(parte["raio"][0]), float(parte["raio"][1]))
				base = float(pos[1]) - float(parte["alt"]) * 0.5
				r = Rect2(float(pos[0]) - rr, float(pos[2]) - rr, rr * 2.0, rr * 2.0)
			if base > 0.05 or forma == "":
				continue
			chao.append(r)
		if pc.has("bioma"):
			_conferir_peca_de_bioma(str(id), pc, falha)
			continue
		if pc.has("modelo"):
			# peça modelada: cada vértice do GLB rente ao chão (y < 0,05) tem que estar dentro de
			# uma colisão (folga 0,16 m) e cada colisão tem que ter chão desenhado (>= 60 por cento)
			var arquivos: Array = [pc["modelo"]] + pc.get("variantes", [])
			for arq in arquivos:
				var pts := _pontos_chao(str(arq))
				if pts.is_empty():
					if not cols.is_empty():
						falha.call("%s: modelo %s sem nada no chão (flutua?)" % [id, arq])
					continue
				if cols.is_empty():
					if not str(pc.get("categoria", "")) in ["natureza", "decor", "mecanica"]:
						falha.call("%s: modelo no chão sem colisão" % id)
					continue
				var rcs: Array = []
				for c in cols:
					rcs.append(Rect2(float(c[0]) - float(c[2]) * 0.5, float(c[1]) - float(c[3]) * 0.5, float(c[2]), float(c[3])))
				var fora := 0
				var caixas: Array = []
				for r in rcs:
					caixas.append(Rect2())
				var tem: Array = []
				tem.resize(rcs.size())
				tem.fill(false)
				for q in pts:
					var achou := false
					for k in range(rcs.size()):
						if (rcs[k] as Rect2).grow(0.16).has_point(q):
							achou = true
							if not tem[k]:
								caixas[k] = Rect2(q, Vector2.ZERO)
								tem[k] = true
							else:
								caixas[k] = (caixas[k] as Rect2).expand(q)
					if not achou:
						fora += 1
				if fora > 0:
					falha.call("%s (%s): %d vértices no chão fora da colisão (dá para atravessar o desenho)" % [id, arq.get_file(), fora])
				for k in range(rcs.size()):
					var cob := (rcs[k] as Rect2).intersection(caixas[k]).get_area() if tem[k] else 0.0
					if cob < (rcs[k] as Rect2).get_area() * 0.6:
						falha.call("%s (%s): colisão %s sem desenho no chão (parede invisível)" % [id, arq.get_file(), (rcs[k] as Rect2).get_center()])
			continue
		if cols.is_empty():
			continue   # sem colisão (moita, degraus): nada para conferir
		for r in chao:
			var dentro := false
			for c in cols:
				var rc := Rect2(float(c[0]) - float(c[2]) * 0.5, float(c[1]) - float(c[3]) * 0.5, float(c[2]), float(c[3]))
				if rc.grow(0.16).encloses(r):
					dentro = true
			if not dentro:
				falha.call("%s: parte no chão %s fora da colisão (dá para atravessar o desenho)" % [id, r])
		for c in cols:
			# pelo menos 60 por cento da colisão tem desenho no chão por cima
			var rc := Rect2(float(c[0]) - float(c[2]) * 0.5, float(c[1]) - float(c[3]) * 0.5, float(c[2]), float(c[3]))
			var coberta := 0.0
			for r in chao:
				var inter := rc.intersection(r)
				coberta += inter.get_area()
			if coberta < rc.get_area() * 0.6:
				falha.call("%s: colisão em %s sem desenho no chão (parede invisível)" % [id, rc.get_center()])
	# E. pontes
	for j in range(m.n_lin):
		for i in range(m.n_col):
			if m.terreno[j][i] != "=":
				continue
			var hz: bool = i > 0 and i < m.n_col - 1 and m.terreno[j][i - 1] in ["=", "~"] and m.terreno[j][i + 1] in ["=", "~"]
			var vt: bool = j > 0 and j < m.n_lin - 1 and m.terreno[j - 1][i] in ["=", "~"] and m.terreno[j + 1][i] in ["=", "~"]
			if not (hz or vt):
				falha.call("ponte na célula (%d, %d) sem água dos dois lados" % [i, j])
	_conferir_largura_pontes(m, falha)
	# grade de navegação do teste
	var nav := _grade(m)
	var g_w: int = nav["w"]
	var livre: PackedByteArray = nav["livre"]
	var centro: Vector2 = m.zona_centro_m
	var origem := _achar_livre(nav, Vector2(lay["loot"][0][0], lay["loot"][0][1]))
	var dist := _dijkstra(nav, origem)
	# F. alcance
	var n_livre := 0
	var n_alc := 0
	for k in range(livre.size()):
		if livre[k] == 1:
			n_livre += 1
			if dist[k] < INF:
				n_alc += 1
	if n_alc != n_livre:
		falha.call("%d de %d pontos andáveis não alcançam o centro (bolsão fechado)" % [n_livre - n_alc, n_livre])
	var custo := func(p: Array) -> float:
		var k := _indice(nav, Vector2(float(p[0]), float(p[1])))
		return dist[k] if k >= 0 and livre[k] == 1 else -1.0
	for nome in ["spawns_times", "spawns_ffa", "loot"]:
		for p in lay[nome]:
			if custo.call(p) < 0.0:
				falha.call("%s %s não está em chão livre" % [nome, p])
	# As 3 pontes (oeste, leste e sul) dão passagem, e os dois lados de cada canal também.
	for lado in [-1, 1]:
		for x in range(30, 39):
			if custo.call([lado * x, 0]) < 0.0:
				falha.call("ponte de flanco bloqueada em x=%d" % (lado * x))
		if m.celula(lado * 33.75, 0) != "=":
			falha.call("ponte de flanco sem tabuleiro em x=%.1f" % (lado * 33.75))
		for z in [-14.0, 14.0]:
			if custo.call([lado * 33.75, z]) < 0.0:
				falha.call("volta do canal bloqueada em (%.1f, %.1f)" % [lado * 33.75, z])
		if custo.call([lado * 15.5, 36.75]) < 0.0:
			falha.call("volta do canal sul bloqueada em x=%.1f" % (lado * 15.5))
	if m.celula(0, 36.75) != "=" or custo.call([0, 36.75]) < 0.0:
		falha.call("ponte sul incompleta")
	# G. justiça
	var st: Array = lay["spawns_times"]
	var c0: float = custo.call(st[0])
	var c1: float = custo.call(st[1])
	if c0 > 0.0 and c1 > 0.0:
		if absf(c0 - c1) / maxf(c0, c1) > 0.03:
			falha.call("caminho até o centro desigual entre os times: %.1f m x %.1f m" % [c0, c1])
		if maxf(c0, c1) / VEL > 10.0:
			falha.call("spawn de time a %.1f s do centro (máximo 10 s)" % (maxf(c0, c1) / VEL))
	# 3x3: os 3 do time nascem em volta do ponto (main.gd place_at_spawn: 30 px e 110 px por slot)
	for t in range(2):
		var lado := -1.0 if t == 0 else 1.0
		for slot in range(3):
			var q := Vector2(float(st[t][0]) - lado * absf(slot - 1) * 30.0 / JOGO.PPM, float(st[t][1]) + (slot - 1) * 110.0 / JOGO.PPM)
			if custo.call([q.x, q.y]) < 0.0:
				falha.call("slot %d do time %d no 3x3 nasce fora do chão livre (%s)" % [slot, t, q])
	if m.linha_visao_livre(Vector2(st[0][0], st[0][1]), Vector2(st[1][0], st[1][1])):
		falha.call("um spawn de time enxerga o outro")
	var ffa: Array = lay["spawns_ffa"]
	var menor := INF
	for a in range(mini(8, ffa.size())):
		for b in range(a + 1, mini(8, ffa.size())):
			menor = minf(menor, Vector2(ffa[a][0], ffa[a][1]).distance_to(Vector2(ffa[b][0], ffa[b][1])))
	if menor < 20.0:
		falha.call("2 dos 8 primeiros spawns do FFA a %.1f m (mínimo 20 m)" % menor)
	if ffa.size() < 60:
		falha.call("só %d nascimentos (o mapa tem que caber 60)" % ffa.size())
	menor = INF
	for a in range(ffa.size()):
		for b in range(a + 1, ffa.size()):
			menor = minf(menor, Vector2(ffa[a][0], ffa[a][1]).distance_to(Vector2(ffa[b][0], ffa[b][1])))
	if menor < 4.0:
		falha.call("2 nascimentos a %.1f m um do outro (mínimo 4 m)" % menor)
	# H. cobertura
	var longe := 0.0
	var onde := Vector2.ZERO
	for k in range(livre.size()):
		if livre[k] != 1:
			continue
		var p := _ponto(nav, k)
		var melhor := INF
		for inst in m.instancias:
			for r in inst["rects"]:
				var rr: Rect2 = r
				var dx := maxf(maxf(rr.position.x - p.x, 0.0), p.x - rr.end.x)
				var dz := maxf(maxf(rr.position.y - p.y, 0.0), p.y - rr.end.y)
				melhor = minf(melhor, sqrt(dx * dx + dz * dz))
		if melhor > longe:
			longe = melhor
			onde = p
	if longe > 8.0:
		falha.call("ponto %s a %.1f m da cobertura mais perto (máximo 8 m)" % [onde, longe])
	# I. simetria
	if str(lay.get("simetria", "")) == "espelho_x":
		for linha in m.terreno:
			var inv := ""
			for k in range(linha.length() - 1, -1, -1):
				inv += linha[k]
			if inv != linha:
				falha.call("terreno sem simetria de espelho")
				break
		var chaves := {}
		for p in lay["pecas"]:
			chaves["%s|%.2f|%.2f" % [p[0], float(p[1]) + 0.0, float(p[2])]] = true
		for p in lay["pecas"]:
			if not chaves.has("%s|%.2f|%.2f" % [p[0], -float(p[1]) + 0.0, float(p[2])]):
				falha.call("peça %s em (%s, %s) sem par espelhado" % [p[0], p[1], p[2]])
	# J. linhas retas pelo centro
	var maior := 0.0
	for k in range(0, livre.size(), 7):
		if livre[k] != 1:
			continue
		var p := _ponto(nav, k)
		for d in range(24):
			var ang := d * PI / 24.0
			var v := Vector2(cos(ang), sin(ang))
			var ext: Array = []
			for s in [1.0, -1.0]:
				var t := 0.0
				while _livre_em(nav, p + v * s * (t + 0.25)):
					t += 0.25
				ext.append(p + v * s * t)
			var seg_a: Vector2 = ext[0]
			var seg_b: Vector2 = ext[1]
			var perto := Geometry2D.get_closest_point_to_segment(centro, seg_a, seg_b).distance_to(centro)
			if perto <= 10.0:
				maior = maxf(maior, seg_a.distance_to(seg_b))
	if maior > 50.0:
		falha.call("linha reta livre de %.1f m passando pelo centro (máximo 50 m)" % maior)
	# K. becos
	for b in _becos(nav):
		falha.call("bolsão de %d m2 atrás de estrangulamento de <= 3 m perto de %s" % [b[0], b[1]])
	# L. grafo de zonas
	var zonas: Dictionary = lay["zonas"]
	var lig: Array = lay["ligacoes"]
	var grau := {}
	for l in lig:
		for z in [l[0], l[1]]:
			if not zonas.has(z):
				falha.call("ligação cita zona inexistente: %s" % z)
			grau[z] = int(grau.get(z, 0)) + 1
	for z in zonas.keys():
		if int(grau.get(z, 0)) < 2:
			falha.call("zona %s com %d ligação (beco sem saída de zona)" % [z, int(grau.get(z, 0))])
	for corte in range(lig.size()):
		if not _conexo(zonas.keys(), lig, corte):
			falha.call("ligação %s-%s é ponte única do grafo (sem rota alternativa)" % [lig[corte][0], lig[corte][1]])
	for z in zonas.keys():
		var r: Array = zonas[z]["rect"]
		var c := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).get_center()
		if _achar_livre(nav, c) < 0:
			falha.call("zona %s sem chão livre perto do centro dela" % z)
	# M. câmera
	for inst in m.instancias:
		var pc: Dictionary = kit["pecas"][inst["id"]]
		if float(pc.get("altura", 0.0)) < m.ALTURA_VISAO:
			continue
		var tem_fade := bool(pc.get("fade_modelo", false)) or pc.has("bioma")   # bioma: janela no shader
		for parte in pc.get("partes", []):
			if bool(parte.get("fade", false)):
				tem_fade = true
		for r in inst["rects"]:
			if (r as Rect2).size.x > 2.01 and not tem_fade:
				falha.call("%s alta com %.1f m no sentido L-O e sem fade" % [inst["id"], (r as Rect2).size.x])
		# muro de corredor pode ir de L a O porque é baixo: cobre só 1,3 m atrás dele e o herói abre a janela
		if str(pc.get("categoria", "")) == "muro" and float(pc["altura"]) > 2.4:
			falha.call("muro de corredor %s com %.1f m (máximo 2,4 m)" % [inst["id"], float(pc["altura"])])
		if str(pc.get("categoria", "")) == "parede" and (inst["rects"][0] as Rect2).size.x > 2.01:
			falha.call("parede alta %s em (%s, %s) no sentido L-O (só N-S)" % [inst["id"], inst["x"], inst["z"]])
	# N. fade
	var f_alto: Dictionary = {}
	for f in m.fade_kit():
		if float(f["alt"]) >= 3.0:
			f_alto = f
			break
	if f_alto.is_empty():
		falha.call("nenhuma peça alta com fade")
	else:
		var r: Rect2 = f_alto["rect"]
		var atras := Vector2(r.get_center().x, r.position.y - 1.0)
		var longe_p := Vector2(r.get_center().x, r.position.y - 9.0)
		if not m.tapa(f_alto, atras):
			falha.call("herói 1 m ao norte de peça alta não aciona o fade")
		if m.tapa(f_alto, longe_p):
			falha.call("herói 9 m ao norte de peça alta aciona o fade")
	# R. Mirante: de dentro da moldura vê 15 m ao sul através da torre/muros; de fora, não
	var mir: Dictionary = lay.get("mecanicas", {}).get("mirante", {})
	if bool(mir.get("ativo", false)):
		var ar: Array = mir["area"]
		var dentro_m := Rect2(float(ar[0]), float(ar[1]), float(ar[2]), float(ar[3])).get_center() + Vector2(0, 2.5)
		if not m.revela_mirante(dentro_m, dentro_m + Vector2(0, 15)):
			falha.call("Mirante não revela a 15 m de dentro da área")
		if m.revela_mirante(dentro_m + Vector2(0, 8), dentro_m + Vector2(0, 15)):
			falha.call("Mirante revela de fora da área")
		for p in lay["spawns_ffa"] + lay["spawns_times"]:
			if Rect2(float(ar[0]), float(ar[1]), float(ar[2]), float(ar[3])).has_point(Vector2(p[0], p[1])):
				falha.call("spawn %s dentro do Mirante (revela ao nascer)" % [p])
	# O. desempenho
	if ms_montar > 5000:
		falha.call("montagem levou %d ms (máximo 5000)" % ms_montar)
	if m.custo_malhas > 800:
		falha.call("%d malhas (máximo 800)" % m.custo_malhas)
	if m.solidos.size() > 320:
		falha.call("%d retângulos de colisão (máximo 320)" % m.solidos.size())
	# P. bot: caminho A* do spawn de cada time até o centro com a grade real dos bots
	_conferir_bot(sim, m, falha)
	# Q. sem flag abre a Arena dos Anéis (padrão desde 14/12); "-- --ilha" abre a Ilha-Templo da build-60
	var padrao = JOGO.criar_mapa(PackedStringArray([]))
	if padrao == null or padrao.get_script() != JOGO.MAPA_MODULAR:
		falha.call("sem flag o jogo não abre a Arena dos Anéis (mapa_modular.gd)")
	if padrao != null:
		padrao.free()
	var ilha = JOGO.criar_mapa(PackedStringArray(["--ilha"]))
	if ilha == null or ilha.get_script() != JOGO.MAPA_ILHA:
		falha.call("-- --ilha não abre a Ilha-Templo (mapa_ilha.gd)")
	if ilha != null:
		ilha.free()
	var aneis = JOGO.criar_mapa(PackedStringArray(["--aneis"]))
	if aneis == null or aneis.get_script() != JOGO.MAPA_MODULAR:
		falha.call("-- --aneis não abre a Arena dos Anéis (mapa_modular.gd)")
	if aneis != null:
		aneis.free()
	print("   mapa modular: %d peças, %d malhas, %d colisões, montagem %d ms, time %.1f/%.1f m do centro, cobertura máx %.1f m, linha pelo centro %.1f m, ok = %s" % [
		m.instancias.size(), m.custo_malhas, m.solidos.size(), ms_montar, c0, c1, longe, maior, problemas.is_empty()])
	sim.remove_child(m)
	m.free()
	return problemas


# peça que troca de desenho por bioma: em cada bioma, o que encosta no chão fica dentro da colisão
# e cobre pelo menos 60 por cento dela
static func _conferir_peca_de_bioma(id: String, pc: Dictionary, falha: Callable) -> void:
	var cols: Array = pc.get("colisao", [])
	if cols.is_empty():
		return   # moita: não para o corpo
	var props = MAPA.PropsBiomas.new()
	for bioma: String in props.BIOMAS + ["centro"]:
		var pts := PackedVector2Array()
		var malha: Mesh = props.malha(bioma, id)
		if malha != null:
			for i in range(malha.get_surface_count()):
				for v: Vector3 in malha.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					if v.y < 0.05:
						pts.append(Vector2(v.x, v.z))
		if pts.is_empty():
			falha.call("%s: sem desenho no chão no bioma %s" % [id, bioma])
			continue
		for c in cols:
			var rc := Rect2(float(c[0]) - float(c[2]) * 0.5, float(c[1]) - float(c[3]) * 0.5, float(c[2]), float(c[3]))
			var dentro := Array(pts).filter(func(q: Vector2) -> bool: return rc.grow(0.16).has_point(q))
			var caixa := Rect2(dentro[0], Vector2.ZERO) if not dentro.is_empty() else Rect2()
			for q: Vector2 in dentro:
				caixa = caixa.expand(q)
			if rc.intersection(caixa).get_area() < rc.get_area() * 0.6:
				falha.call("%s no bioma %s: colisão %s sem desenho no chão (parede invisível)" % [id, bioma, rc])
		var fora := 0
		for q in pts:
			if not cols.any(func(c) -> bool: return Rect2(float(c[0]) - float(c[2]) * 0.5, float(c[1]) - float(c[3]) * 0.5, float(c[2]), float(c[3])).grow(0.16).has_point(q)):
				fora += 1
		if fora > 0:
			falha.call("%s no bioma %s: %d vértices no chão fora da colisão (dá para atravessar o desenho)" % [id, bioma, fora])
	props.free()


# pontos (x, z) dos vértices de um GLB com y < 0,05 m (o que encosta no chão)
static func _pontos_chao(caminho: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not ResourceLoader.exists(caminho):
		return out
	var cena: PackedScene = load(caminho)
	var no := cena.instantiate()
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		pilha.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var tr := mi.transform
		for i in range(mi.mesh.get_surface_count()):
			var vs: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for v in vs:
				var w: Vector3 = tr * v
				if w.y < 0.05:
					out.append(Vector2(w.x, w.z))
	no.free()
	return out


static func _conferir_largura_pontes(m, falha: Callable) -> void:
	# cada faixa contínua de ponte tem que ter >= 2 células (4 m) na largura
	for j in range(m.n_lin):
		for i in range(m.n_col):
			if m.terreno[j][i] != "=":
				continue
			var hz: bool = i > 0 and m.terreno[j][i - 1] == "~"
			var conta := 0
			if hz or (i < m.n_col - 1 and m.terreno[j][i + 1] == "~"):
				var k := j
				while k > 0 and m.terreno[k - 1][i] == "=":
					k -= 1
				while k < m.n_lin and m.terreno[k][i] == "=":
					conta += 1
					k += 1
			else:
				var k := i
				while k > 0 and m.terreno[j][k - 1] == "=":
					k -= 1
				while k < m.n_col and m.terreno[j][k] == "=":
					conta += 1
					k += 1
			if conta * m.CELULA < 4.0:
				falha.call("ponte na célula (%d, %d) com %.0f m de passagem (mínimo 4 m)" % [i, j, conta * m.CELULA])


static func _grade(m) -> Dictionary:
	var w := int(m.larg / PASSO)
	var h := int(m.prof / PASSO)
	var livre := PackedByteArray()
	livre.resize(w * h)
	var rects: Array = []
	for inst in m.instancias:
		for r in inst["rects"]:
			rects.append((r as Rect2).grow(RAIO))
	for r in m.relevo.beiradas():
		rects.append((r as Rect2).grow(RAIO))
	for j in range(h):
		for i in range(w):
			var p := Vector2(-m.larg * 0.5 + (i + 0.5) * PASSO, -m.prof * 0.5 + (j + 0.5) * PASSO)
			var ok: bool = m.anda(m.celula(p.x, p.y))
			if ok:
				for d in [Vector2(RAIO, 0), Vector2(-RAIO, 0), Vector2(0, RAIO), Vector2(0, -RAIO)]:
					if not m.anda(m.celula(p.x + d.x, p.y + d.y)):
						ok = false
			if ok:
				for r in rects:
					if (r as Rect2).has_point(p):
						ok = false
						break
			livre[j * w + i] = 1 if ok else 0
	return {"w": w, "h": h, "livre": livre, "larg": m.larg, "prof": m.prof}


static func _indice(nav: Dictionary, p: Vector2) -> int:
	var i := floori((p.x + float(nav["larg"]) * 0.5) / PASSO)
	var j := floori((p.y + float(nav["prof"]) * 0.5) / PASSO)
	if i < 0 or j < 0 or i >= int(nav["w"]) or j >= int(nav["h"]):
		return -1
	return j * int(nav["w"]) + i


static func _ponto(nav: Dictionary, k: int) -> Vector2:
	var w: int = nav["w"]
	return Vector2(-float(nav["larg"]) * 0.5 + (k % w + 0.5) * PASSO, -float(nav["prof"]) * 0.5 + (k / w + 0.5) * PASSO)


static func _livre_em(nav: Dictionary, p: Vector2) -> bool:
	var k := _indice(nav, p)
	return k >= 0 and (nav["livre"] as PackedByteArray)[k] == 1


static func _achar_livre(nav: Dictionary, p: Vector2) -> int:
	for raio in range(0, 6):
		for dj in range(-raio, raio + 1):
			for di in range(-raio, raio + 1):
				var k := _indice(nav, p + Vector2(di, dj) * PASSO)
				if k >= 0 and (nav["livre"] as PackedByteArray)[k] == 1:
					return k
	return -1


static func _dijkstra(nav: Dictionary, origem: int) -> PackedFloat32Array:
	var w: int = nav["w"]
	var h: int = nav["h"]
	var livre: PackedByteArray = nav["livre"]
	var dist := PackedFloat32Array()
	dist.resize(w * h)
	dist.fill(INF)
	if origem < 0:
		return dist
	# A* sem heurística com fila em baldes de 0,1 m (rápido em GDScript)
	var baldes := {}
	dist[origem] = 0.0
	baldes[0] = [origem]
	var atual := 0
	var restantes := 1
	var viz := [[1, 0, 1.0], [-1, 0, 1.0], [0, 1, 1.0], [0, -1, 1.0], [1, 1, 1.4142], [1, -1, 1.4142], [-1, 1, 1.4142], [-1, -1, 1.4142]]
	while restantes > 0:
		if not baldes.has(atual):
			atual += 1
			continue
		var lista: Array = baldes[atual]
		baldes.erase(atual)
		restantes -= lista.size()
		for k in lista:
			var d: float = dist[k]
			if int(d * 10.0) != atual:
				continue
			var i: int = k % w
			var j: int = k / w
			for v in viz:
				var a: int = i + v[0]
				var b: int = j + v[1]
				if a < 0 or b < 0 or a >= w or b >= h or livre[b * w + a] != 1:
					continue
				if v[2] > 1.0 and (livre[j * w + a] != 1 or livre[b * w + i] != 1):
					continue
				var nd: float = d + PASSO * v[2]
				if nd < dist[b * w + a]:
					dist[b * w + a] = nd
					var chave := int(nd * 10.0)
					if not baldes.has(chave):
						baldes[chave] = []
					baldes[chave].append(b * w + a)
					restantes += 1
		atual += 0
	return dist


# bolsões: em células de 1 m, bloqueia 3 x 3 m em volta de cada célula e vê se sobra pedaço
# separado de >= 20 m2. Só testa células estreitas (corredor de <= 3 m), que são os candidatos.
static func _becos(nav: Dictionary) -> Array:
	var w: int = nav["w"] / 2
	var h: int = nav["h"] / 2
	var lv: PackedByteArray = nav["livre"]
	var W: int = nav["w"]
	var c1 := PackedByteArray()
	c1.resize(w * h)
	for j in range(h):
		for i in range(w):
			var k := (j * 2) * W + i * 2
			c1[j * w + i] = 1 if lv[k] == 1 and lv[k + 1] == 1 and lv[k + W] == 1 and lv[k + W + 1] == 1 else 0
	var achados: Array = []
	var vistos := {}
	for j in range(h):
		for i in range(w):
			if c1[j * w + i] != 1:
				continue
			# estreito na horizontal ou na vertical?
			var lx := 0
			var a := i
			while a >= 0 and c1[j * w + a] == 1 and lx < 5:
				a -= 1
				lx += 1
			a = i + 1
			while a < w and c1[j * w + a] == 1 and lx < 5:
				a += 1
				lx += 1
			var lz := 0
			var b := j
			while b >= 0 and c1[b * w + i] == 1 and lz < 5:
				b -= 1
				lz += 1
			b = j + 1
			while b < h and c1[b * w + i] == 1 and lz < 5:
				b += 1
				lz += 1
			if lx > 3 and lz > 3:
				continue
			var bloq := c1.duplicate()
			for dj in range(-1, 2):
				for di in range(-1, 2):
					if i + di >= 0 and i + di < w and j + dj >= 0 and j + dj < h:
						bloq[(j + dj) * w + i + di] = 0
			var tamanhos: Array = []
			var marca := PackedInt32Array()
			marca.resize(w * h)
			for k in range(w * h):
				if bloq[k] != 1 or marca[k] != 0:
					continue
				var pilha := [k]
				marca[k] = 1
				var n := 0
				while not pilha.is_empty():
					var q: int = pilha.pop_back()
					n += 1
					for d in [1, -1, w, -w]:
						var r: int = q + d
						if r < 0 or r >= w * h or (absi(d) == 1 and r / w != q / w):
							continue
						if bloq[r] == 1 and marca[r] == 0:
							marca[r] = 1
							pilha.append(r)
				tamanhos.append(n)
			tamanhos.sort()
			tamanhos.reverse()
			for t in range(1, tamanhos.size()):
				if tamanhos[t] >= 20:
					var chave := "%d,%d" % [i / 4, j / 4]
					if not vistos.has(chave):
						vistos[chave] = true
						achados.append([tamanhos[t], Vector2(-float(nav["larg"]) * 0.5 + i + 0.5, -float(nav["prof"]) * 0.5 + j + 0.5)])
	return achados


static func _conexo(nos: Array, lig: Array, sem: int) -> bool:
	if nos.is_empty():
		return true
	var adj := {}
	for k in range(lig.size()):
		if k == sem:
			continue
		var a: String = lig[k][0]
		var b: String = lig[k][1]
		if not adj.has(a):
			adj[a] = []
		if not adj.has(b):
			adj[b] = []
		adj[a].append(b)
		adj[b].append(a)
	var vistos := {nos[0]: true}
	var pilha: Array = [nos[0]]
	while not pilha.is_empty():
		var n = pilha.pop_back()
		for v in adj.get(n, []):
			if not vistos.has(v):
				vistos[v] = true
				pilha.append(v)
	return vistos.size() == nos.size()


# grade A* real dos bots (nucleo/bot.gd) com os obstáculos deste mapa
static func _conferir_bot(sim, m, falha: Callable) -> void:
	var antes := {"render3d": sim.render3d, "HALF3D": sim.HALF3D, "RAD": sim.RAD,
		"obstacles": sim.obstacles, "floor_on": sim.floor_on}
	sim.render3d = true
	sim.floor_on = false
	sim.HALF3D = Vector2(m.larg, m.prof) * 0.5 * JOGO.PPM
	sim.RAD = sim.HALF3D
	sim.obstacles = m.retangulos_obstaculo(JOGO.PPM, sim.CENTER)
	var a: AStarGrid2D = sim.BOT.grade(sim)
	var alvo: Vector2 = sim.CENTER + m.zona_centro_m * JOGO.PPM + Vector2(0, 3.0 * JOGO.PPM)
	var pontos: Array = m.layout["spawns_times"] + m.layout["spawns_ffa"]
	for p in pontos:
		var de: Vector2 = sim.CENTER + Vector2(float(p[0]), float(p[1])) * JOGO.PPM
		var caminho: PackedVector2Array = a.get_point_path(sim.BOT.celula_livre(a, de), sim.BOT.celula_livre(a, alvo), false)
		if caminho.is_empty():
			falha.call("bot não acha caminho de %s até o centro" % [p])
	for k in antes.keys():
		sim.set(k, antes[k])
