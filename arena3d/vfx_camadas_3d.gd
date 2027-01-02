extends Node3D
# DESENHO das camadas de efeito das skills. O QUE e QUANDO vem de nucleo/efeitos_skill.gd
# (receitas em data/efeitos_skill/); aqui só se transforma cada camada em nó 3D.
# Nós são reaproveitados (reserva por tipo) e há teto de quantidade: briga de 60 não vira poluição.
# Campos de cada tipo de camada: docs/EFEITOS_SKILL.md.

const EFEITOS := preload("res://nucleo/efeitos_skill.gd")
const GRAFICOS := preload("res://nucleo/graficos.gd")   # o que o jogador escolheu nas configurações
const SH_SOMA := preload("res://shaders/vfx_camada_soma.gdshader")
const SH_MISTURA := preload("res://shaders/vfx_camada_mistura.gdshader")
const SH_CORTE := preload("res://shaders/vfx_camada_corte.gdshader")
const SH_GOTA := preload("res://shaders/vfx_camada_gota.gdshader")
const SH_RASTRO := preload("res://shaders/vfx_camada_rastro.gdshader")
const SH_CHAMA := preload("res://shaders/vfx_chama.gdshader")        # fogo no desenho das correntes do Duelo Real
const SH_MURO := preload("res://shaders/vfx_chama_muro.gdshader")
const SH_ARCO := preload("res://shaders/vfx_chama_arco.gdshader")
const SH_CHAO := preload("res://shaders/vfx_chao.gdshader")          # chão rachado em brasa ou energia rasteira
const CONFETE := preload("res://arena3d/confete_3d.gd")         # papel picado da linha Grand Circus
const ARCO_PADRAO := {"bracos": 1.0, "largura_faixa": 0.3, "r0": 0.7, "r1": 0.74, "varre": 0.45}
const FORMAS := {"textura": 0.0, "disco": 2.0}

static var notas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/notas_skill.json"))
static var _avisadas := {}

static func pontos(chave: String, m, time_camera: int, proprio: bool, origem := "") -> int:
	if chave.is_empty():
		return 5   # onda_chao avulsa, sem receita
	var heroi := chave.get_slice("/", 0)
	var tecla := str(notas.receitas.get(heroi, {}).get(chave.get_slice("/", 1), ""))
	if origem in ["b", "q", "e", "s", "r"]:
		tecla = origem
	var indice := 0 if proprio else (1 if m != null and m.team == time_camera else 2)
	if tecla == "p" or heroi in ["cartas", "exemplo"]:
		return int(notas.passiva[indice])
	if heroi == "aion":
		heroi = tecla.get_slice("/", 0)
		tecla = tecla.get_slice("/", 1)
		if heroi == "aion":
			heroi = "aion_perto" if m != null and m.aion_forma == 1 else "aion_longe"
	var valores: Array = notas.notas.get(heroi, {}).get(tecla, [])
	if valores.size() == 3:
		return int(valores[indice])
	if not _avisadas.has(chave):
		_avisadas[chave] = true
		push_warning("Receita sem nota: " + chave)
	return 5

var contagem := {}            # tipo -> quantas camadas nasceram (testes e provas)
var descartadas := 0          # camadas cortadas pelo teto ou pela distância
var _vivos: Array = []        # efeitos na tela
var _continuos := {}          # "id|chave|n" -> efeito que acompanha o skill_nivel
var _livres := {"quad": [], "muro": [], "corte": [], "gota": [], "luz": [], "rastro": []}
var _tex := {}
var _cenas := {}   # cenas de efeito já lidas: sem guardar, cada golpe abria o arquivo do disco de novo
var _malhas := {}
var _ensaio: Array = []       # peças que só existem durante o carregamento
var _materiais_gota := {}
var _processos := {}
var _cena                     # jogo_base.gd
var _confete: Node3D = null   # só existe depois do primeiro estouro


func vivos() -> int:
	return _vivos.size() + _continuos.size()


# chamado a cada quadro pelo jogo_base.gd, depois dos corpos
func atualizar(cena, dt: float) -> void:
	_cena = cena
	var sim = cena.sim
	if sim == null or sim.fx == null:
		return
	sim.fx.render3d = true
	# os efeitos andam no tempo da luta (pausa do golpe e câmera lenta), junto da animação
	var passo: float = float(sim.DT) if sim.state in ["play", "over"] else dt
	var fila: Array = sim.fx.skills.fila_visual
	if not fila.is_empty():
		var pedidos := fila.duplicate()
		fila.clear()
		for p in pedidos:
			if p.has("cancelar"):
				_cancelar(p["m"], str(p["chave"]))
			else:
				_nascer(p)
	if not _continuos.is_empty() or not sim.fx.skills.niveis.is_empty():
		_continuar(sim, passo)
	if _confete != null:
		_confete.passo(passo)
	# Compactação estável: só desloca elementos após a primeira expiração.
	var destino := 0
	for i in range(_vivos.size()):
		var e: Dictionary = _vivos[i]
		e["t"] = float(e["t"]) + passo
		_andar(e, clampf(float(e["t"]) / float(e["vida"]), 0.0, 1.0), passo)
		if _manter(e):
			if destino != i:
				_vivos[destino] = e
			destino += 1
	if destino < _vivos.size():
		_vivos.resize(destino)


func limpar() -> void:
	if _confete != null:
		_confete.limpar()
	for no in _ensaio:
		no.queue_free()
	_ensaio.clear()
	for e in _vivos + _continuos.values():
		_guardar(e)
	_vivos.clear()
	_continuos.clear()


## Duelo Real: o que estava no ar e é de quem ficou no outro plano some na hora.
func trocar_plano(sim) -> void:
	for e in _vivos:
		if sim.fora_da_tela(e["m"]):
			e["t"] = 1.0e9
	_vivos = _vivos.filter(_manter)
	for ch in _continuos.keys():
		if sim.fora_da_tela(_continuos[ch]["m"]):
			_guardar(_continuos[ch])
			_continuos.erase(ch)


func _manter(e: Dictionary) -> bool:
	if float(e["t"]) < float(e["vida"]) + float(e.get("resto", 0.0)):
		return true
	_guardar(e)
	return false


func _guardar(e: Dictionary) -> void:
	var no: Node3D = e["no"]
	if e["tipo"] == "cena":
		no.queue_free()
		return
	no.visible = false
	if no is GPUParticles3D:
		no.emitting = false
	(_livres[e["reserva"]] as Array).append(no)


func _cancelar(m, chave: String) -> void:
	for e in _vivos:
		if e["m"] == m and e["fase"] == "preparo" and (chave == "" or e["chave"] == chave):
			e["vida"] = minf(float(e["vida"]), float(e["t"]) + 0.08)
			if e["no"] is GPUParticles3D:
				e["no"].emitting = false


# ------------------------------------------------------------------ nascer
func _nascer(p: Dictionary) -> void:
	var c: Dictionary = p["c"]
	var m = p["m"]
	var sim = _cena.sim
	var meu: bool = not sim.P.is_empty() and (m == sim.P[0] or p.get("alvo") == sim.P[0])
	# corpo escondido (moita, névoa, invisível) não pode ser entregue pelo efeito preso nele
	if p["ancora"] in ["dono", "osso"] and m != null and _corpo(m) == null:
		return
	if p["ancora"] == "alvo" and p.get("alvo") != null and _corpo(p["alvo"]) == null and p["alvo"].hp > 0.0:
		return
	if not _cabe(c, p, meu):
		descartadas += 1
		return
	if c["tipo"] == "penas":              # skin Arauto da Fênix: as penas têm um desenho só para todas
		if _cena._solenne != null:
			_cena._solenne.penas(_cena._mundo(float(p["x"]), float(p["y"])), int(c.get("quantidade", 4)))
		return
	if c["tipo"] == "confete":
		if _confete == null:
			_confete = CONFETE.new()
			add_child(_confete)
		_confete.estourar(_cena._mundo(float(p["x"]), float(p["y"])), c, 1.0 if meu else GRAFICOS.efeitos("particulas"))
		return
	var e := _criar(c, p, meu)
	if e.is_empty():
		return
	contagem[c["tipo"]] = int(contagem.get(c["tipo"], 0)) + 1
	_vivos.append(e)
	_andar(e, 0.0, 0.0)


# teto por importância: "enfeite" cai primeiro, "essencial" só cai muito longe
func _cabe(c: Dictionary, p: Dictionary, meu: bool) -> bool:
	var d := (_cena._mundo(float(p["x"]), float(p["y"])) as Vector3).distance_to(_cena.cam_alvo)
	if d > EFEITOS.limite("alcance_m", 32.0):
		return false
	var sim = _cena.sim
	var proprio: bool = not sim.P.is_empty() and p["m"] == sim.P[0]
	var nota := pontos(p["chave"], p["m"], sim.visao_time(), proprio, str(p.get("tecla", "")))
	p["nota"] = nota
	var importancia := str(c.get("importancia", "normal"))
	var cheio := float(vivos()) / maxf(1.0, EFEITOS.limite("vivos_max", 220.0))
	# Avisos e essenciais só obedecem ao teto físico, independentemente da nota.
	if importancia in ["aviso", "essencial"] or float(c.get("aviso", 0.0)) > 0.0:
		return cheio < 1.0
	if importancia == "enfeite" and not proprio and nota <= 4:
		return false
	if meu:
		return cheio < 1.0
	cheio /= maxf(0.05, GRAFICOS.efeitos("camadas"))
	# Reserva progressiva para notas maiores, dentro do orçamento de cada classe.
	var fator := lerpf(0.5, 1.0, (nota - 1) / 9.0)
	if importancia == "enfeite":
		return cheio < 0.4 * fator and d < EFEITOS.limite("alcance_enfeite_m", 18.0)
	return cheio < 0.75 * fator


func _criar(c: Dictionary, p: Dictionary, meu: bool) -> Dictionary:
	var tam := float(p["escala"])
	if c.has("tamanho_raios"):   # tamanho amarrado ao raio de verdade da skill
		tam = float(p["raio_px"]) / 24.0 * float(c["tamanho_raios"]) * 2.0
	elif c.has("tamanho_m"):
		tam *= float(c["tamanho_m"])
	var dir := Vector3(cos(p["ang"]), 0.0, sin(p["ang"]))
	var desloca := dir * (float(c.get("frente_m", 0.0)) * float(p["escala"]) + float(c.get("frente_raios", 0.0)) * float(p["raio_px"]) / 24.0)
	desloca += dir.cross(Vector3.UP) * float(c.get("lado_m", 0.0)) + Vector3.UP * float(c.get("altura_m", 0.0))
	var e := {"meu": meu, "tipo": c["tipo"], "c": c, "m": p["m"], "alvo": p.get("alvo"), "ang": float(p["ang"]), "dir": dir,
		"ancora": p["ancora"], "chave": p["chave"], "fase": p["fase"], "t": 0.0,
		"vida": maxf(0.03, float(p.get("vida", c.get("vida", 0.3)))), "tam": tam, "desloca": desloca,
		"base": _cena._mundo(float(p["x"]), float(p["y"])),
		"opac": 1.0 if meu else float(notas.opacidade[int(p["nota"]) - 1]),
		"inten": float(p["intensidade"]) * float(c.get("intensidade", 1.0)),
		"giro0": randf() * 360.0 if bool(c.get("giro_sorteado", false)) else float(c.get("giro", 0.0))}
	if c.has("vida_mult") and not bool(c.get("ate_impacto", false)) and not bool(c.get("ate_saida", false)):
		e["vida"] *= float(c["vida_mult"])   # o chão esfria depois que a onda passou
	match str(c["tipo"]):
		"sprite", "anel":
			var forma := str(c.get("forma", "chao" if c["tipo"] == "anel" else "textura"))
			if forma in ["chama", "arco_chama", "chao"]:
				_criar_vivo(e, c, forma)
			else:
				_criar_quad(e, c)
		"muro":
			_criar_muro(e, c)
		"corte":
			_criar_corte(e, c, p)
		"particulas":
			_criar_gotas(e, c, p)
		"luz":
			if not _criar_luz(e, c):
				return {}
		"rastro":
			_criar_rastro(e, c, p)
		"cena":
			var cena = _cena_pronta(str(c["cena"]))
			if not cena is PackedScene:
				return {}
			e["no"] = cena.instantiate()
			if e["no"].has_method("cores"):   # cena que usa a paleta da receita (e da skin)
				e["no"].cores(c.get("cor", Color.WHITE), c.get("nucleo", Color.WHITE))
			if e["no"].has_method("inimigo"):   # cena com cor de perigo quando o dono é do outro time
				e["no"].inimigo(p["m"] != null and p["m"].team != _cena.sim.visao_time())
			if e["no"].has_method("configurar"):   # cena que recebe os números da camada (formato etc.)
				e["no"].configurar(c)
			add_child(e["no"])
			e["ativa"] = float(p.get("ativa", 0.0))
		_:
			return {}
	return e


func _pegar(reserva: String, criar: Callable) -> Node3D:
	var livres: Array = _livres[reserva]
	var no: Node3D = livres.pop_back() if not livres.is_empty() else null
	if no == null:
		no = criar.call()
		add_child(no)
	no.visible = true
	no.scale = Vector3.ONE
	no.rotation = Vector3.ZERO
	return no


func _novo_mesh() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = ShaderMaterial.new()
	return mi


func _textura(nome: String) -> Texture2D:
	if not _tex.has(nome):
		var caminho := EFEITOS.caminho_arte(nome)
		_tex[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _tex[nome]


func _cena_pronta(nome: String) -> PackedScene:
	if not _cenas.has(nome):
		_cenas[nome] = load(EFEITOS.caminho_arte(nome)) as PackedScene
	return _cenas[nome]


## Lê na tela de loading as imagens e cenas dos efeitos destes heróis (e das cartas): cada uma lida no meio da
## luta segurava o quadro por alguns milissegundos. O ensaio das skills não passa por todas as variações.
func aquecer_arte(herois: Array) -> void:
	_ensaiar_fogo()
	var fila: Array = [EFEITOS.arquivo("_base"), EFEITOS.arquivo("cartas")]
	for h in herois:
		fila.append(EFEITOS.arquivo(str(h)))
	while not fila.is_empty():
		var item = fila.pop_back()
		if item is Array:
			fila.append_array(item)
		elif item is Dictionary:
			for campo in item:
				var valor = item[campo]
				if valor is Dictionary or valor is Array:
					fila.append(valor)
				elif valor is String and campo in ["textura", "ruido"]:
					_textura(valor)
				elif valor is String and campo == "cena":
					_cena_pronta(valor)


# Fogo e chão aparecem no golpe de quase todo herói: compilam já no carregamento, mesmo que o ensaio das skills
# acabe antes por tempo. Peças transparentes, desenhadas em qualquer posição da câmera; limpar() tira.
func _ensaiar_fogo() -> void:
	for sh in [SH_CHAMA, SH_MURO, SH_ARCO, SH_CHAO]:
		var mi := _novo_mesh()
		mi.mesh = QuadMesh.new()
		mi.extra_cull_margin = 16384.0
		mi.material_override.shader = sh
		mi.material_override.set_shader_parameter("opacidade", 0.0)
		add_child(mi)
		_ensaio.append(mi)


func _novo_quad(e: Dictionary) -> MeshInstance3D:
	e["reserva"] = "quad"
	var mi: MeshInstance3D = _pegar("quad", _novo_mesh)
	if not _malhas.has("quad"):
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		_malhas["quad"] = q
	mi.mesh = _malhas["quad"]
	e["no"] = mi
	return mi


# desenhos feitos na placa, sem folha de sprites: fogo solto, fogo em arco e chão atingido
func _criar_vivo(e: Dictionary, c: Dictionary, forma: String) -> void:
	var mat: ShaderMaterial = _novo_quad(e).material_override
	var esc: Array = c.get("escala", [1.0, 1.0])
	var campos := {"semente": randf() * 40.0}
	match forma:
		"chama":
			mat.shader = SH_CHAMA
			campos["metros"] = float(e["tam"])
		"arco_chama":
			mat.shader = SH_ARCO
			campos["raio_m"] = float(e["tam"]) * 0.5
			campos["arco"] = deg_to_rad(float(c.get("arco_graus", 140.0)))
			for k in ARCO_PADRAO:
				campos[k] = float(c.get(k, ARCO_PADRAO[k]))
		"chao":
			mat.shader = SH_CHAO
			campos = {"terra": float(c.get("terra", 0.0)), "abre": float(c.get("abre", 0.22)), "aviso": float(c.get("aviso", 0.0)),
				"raio_m": float(e["tam"]) * 0.5 * maxf(float(esc[0]), float(esc[1])), "quente": 1.0, "limite": 0.0, "miolo": 1.0}
	_por_campos(e, c, mat, campos)
	e["plano"] = str(c.get("plano", "camera" if forma == "chama" else "chao"))


func _por_campos(e: Dictionary, c: Dictionary, mat: ShaderMaterial, campos: Dictionary) -> void:
	campos.merge({"cor": c.get("cor", Color.WHITE), "nucleo": c.get("nucleo", Color.WHITE), "entra": float(c.get("entra", 0.1)),
		"sai": float(c.get("sai", 0.5)), "idade": 0.0, "opacidade": e["opac"]})
	for k in campos:
		mat.set_shader_parameter(k, campos[k])
	mat.render_priority = int(c.get("ordem", 0))
	e["mat"] = mat


# parede de fogo em volta de um ponto, com as línguas em pé
func _criar_muro(e: Dictionary, c: Dictionary) -> void:
	e["reserva"] = "muro"
	var mi: MeshInstance3D = _pegar("muro", _novo_mesh)
	if not _malhas.has("muro"):
		_malhas["muro"] = _malha_muro()
	mi.mesh = _malhas["muro"]
	e["no"] = mi
	var mat: ShaderMaterial = mi.material_override
	mat.shader = SH_MURO
	_por_campos(e, c, mat, {"semente": randf() * 40.0, "volta_m": PI * float(e["tam"]), "alto_m": float(c.get("muro_m", 1.2))})
	e["plano"] = "muro"


# raio 1 e altura 1; o shader deita as línguas para fora
func _malha_muro() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 49:
		var a := TAU * i / 48.0
		for alto in [1.0, 0.0]:
			st.set_uv(Vector2(i / 48.0, 1.0 - alto))
			st.add_vertex(Vector3(cos(a), alto, sin(a)))
	for i in 48:
		for k in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + k)
	return st.commit()


func _criar_quad(e: Dictionary, c: Dictionary) -> void:
	var mi := _novo_quad(e)
	var mat: ShaderMaterial = mi.material_override
	mat.shader = SH_MISTURA if str(c.get("mistura", "soma")) == "normal" else SH_SOMA
	var grade: Array = c.get("grade", [1, 1])
	var cor: Color = c.get("cor", Color.WHITE)
	var padrao := {"forma": FORMAS.get(str(c.get("forma", "textura")), 0.0),
		"mascara": _textura(str(c["textura"])) if c.has("textura") else null,
		"ruido": _textura(str(c.get("ruido", "ue_fonte/T_VFX_Ruido_Perlin_Tile"))),
		"cor": cor, "nucleo": c.get("nucleo", Color(1, 1, 1, 1)), "cor_fim": c.get("cor_fim", cor),
		"grade": Vector2(float(grade[0]), float(grade[1])), "quadros": float(c.get("quadros", float(grade[0]) * float(grade[1]))),
		"quadro_fixo": float(c.get("quadro_fixo", -1.0)), "varredura": 1.0 if bool(c.get("varredura", false)) else 0.0,
		"colorido": 1.0 if bool(c.get("colorido", false)) else 0.0, "erosao": float(c.get("erosao", 0.0)),
		"desenho": 1.0 if bool(c.get("desenho", false)) else 0.0, "contorno": float(c.get("contorno", 0.35)),
		"espessura": float(c.get("espessura", 0.12)), "entra": float(c.get("entra", 0.1)), "sai": float(c.get("sai", 0.5)),
		"intensidade": e["inten"], "idade": 0.0, "opacidade": e["opac"], "cobre": float(c.get("cobre", 0.92))}
	for k in padrao:
		mat.set_shader_parameter(k, padrao[k])
	mat.render_priority = int(c.get("ordem", 0))
	e["mat"] = mat
	e["plano"] = str(c.get("plano", "camera"))


# corte: fita em arco da base à ponta da lâmina
func _criar_corte(e: Dictionary, c: Dictionary, p: Dictionary) -> void:
	e["reserva"] = "corte"
	var mi: MeshInstance3D = _pegar("corte", _novo_mesh)
	e["no"] = mi
	var raio: float = float(p["raio_px"]) / 24.0 * float(c.get("raio_raios", 1.0)) if not c.has("raio_m") else float(c["raio_m"]) * float(p["escala"])
	var alt: Array = c.get("alturas_m", [1.5, 0.8])
	var chave := "corte|%.2f|%.2f|%.2f|%.2f|%.2f" % [raio, float(c.get("raio_interno", 0.25)), float(c.get("arco_graus", 140.0)) * (-1.0 if bool(c.get("inverte", false)) else 1.0), float(alt[0]), float(alt[1])]
	if not _malhas.has(chave):
		if _malhas.size() > 160:
			_malhas.clear()
		_malhas[chave] = _malha_corte(raio, float(c.get("raio_interno", 0.25)), deg_to_rad(float(c.get("arco_graus", 140.0))) * (-1.0 if bool(c.get("inverte", false)) else 1.0), float(alt[0]), float(alt[1]))
	mi.mesh = _malhas[chave]
	var mat: ShaderMaterial = mi.material_override
	mat.shader = SH_CORTE
	mat.set_shader_parameter("cor", c.get("cor", Color.WHITE))
	mat.set_shader_parameter("nucleo", c.get("nucleo", Color.WHITE))
	mat.set_shader_parameter("cobre", float(c.get("cobre", 0.92)))
	mat.set_shader_parameter("opacidade", e["opac"])
	mat.set_shader_parameter("varre", float(c.get("varre", 0.4)))
	mat.set_shader_parameter("cauda", float(c.get("cauda", 3.0)))
	mat.set_shader_parameter("intensidade", e["inten"])
	mat.set_shader_parameter("idade", 0.0)
	e["mat"] = mat
	e["plano"] = "corte"
	e["tam"] = 1.0


func _malha_corte(raio: float, interno: float, arco: float, h0: float, h1: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var meio := (h0 + h1) * 0.5   # a altura média fica no deslocamento: a inclinação gira em torno do golpe
	for i in range(29):
		var t := i / 28.0
		var a := arco * (t - 0.5)
		var d := Vector3(cos(a), 0, sin(a))
		var h := lerpf(h0, h1, smoothstep(0.0, 1.0, t)) - meio
		verts.append(d * raio * interno + Vector3(0, h - 0.15, 0))
		verts.append(d * raio * (1.0 + 0.07 * sin(t * PI)) + Vector3(0, h, 0))
		uvs.append(Vector2(t, 0))
		uvs.append(Vector2(t, 1))
		if i < 28:
			var b := i * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha


# partículas: "forma" brilho | faisca | fumaca | textura (2D) ou pedra | cristal (3D de verdade)
func _criar_gotas(e: Dictionary, c: Dictionary, p: Dictionary) -> void:
	e["reserva"] = "gota"
	var g: GPUParticles3D = _pegar("gota", func():
		var n := GPUParticles3D.new()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_aabb = AABB(Vector3(-8, -3, -8), Vector3(16, 12, 16))
		return n)
	e["no"] = g
	var vida := float(c.get("vida", 0.5))
	var solta: bool = c.has("por_segundo")   # fluxo contínuo em vez de estouro
	var dura := float(p.get("vida", c.get("dura", 0.4)))
	g.emitting = false
	g.one_shot = not solta
	g.explosiveness = 0.0 if solta else float(c.get("explosao", 0.95))
	g.amount = clampi(int(float(c.get("por_segundo", 20.0)) * vida) if solta else int(c.get("quantidade", 12)), 1, int(EFEITOS.limite("particulas_por_camada", 48.0)))
	g.amount_ratio = 1.0 if e["meu"] else GRAFICOS.efeitos("particulas")
	g.lifetime = vida
	g.local_coords = false
	g.process_material = _processo(c, float(e["opac"]))
	g.draw_pass_1 = _malha_gota(c)
	e["vida"] = dura if solta else vida
	e["resto"] = vida if solta else 0.1
	e["solta"] = solta
	e["plano"] = "gota"
	e["comecou"] = false


func _processo(c: Dictionary, opac: float) -> ParticleProcessMaterial:
	var chave := "%d|%.2f" % [c.hash(), opac]
	if _processos.has(chave):
		return _processos[chave]
	var pm := ParticleProcessMaterial.new()
	var dirv: Array = c.get("direcao", [0.0, 1.0, 0.0])   # x = frente do golpe, y = cima, z = lado
	pm.direction = Vector3(float(dirv[0]), float(dirv[1]), float(dirv[2]))
	pm.spread = float(c.get("abertura_graus", 70.0))
	var v: Array = c.get("velocidade", [2.0, 5.0])
	pm.initial_velocity_min = float(v[0])
	pm.initial_velocity_max = float(v[1])
	pm.gravity = Vector3(0, -float(c.get("gravidade", 6.0)), 0)
	pm.damping_min = float(c.get("freio", 1.5))
	pm.damping_max = float(c.get("freio", 1.5)) * 1.6
	var s: Array = c.get("tamanhos_m", [0.08, 0.18])
	pm.scale_min = float(s[0])
	pm.scale_max = float(s[1])
	var raio := float(c.get("espalha_m", 0.0))
	if raio > 0.0:
		var no_anel := bool(c.get("nasce_no_anel", false))
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_height = 0.05
		pm.emission_ring_radius = raio
		pm.emission_ring_inner_radius = raio * 0.9 if no_anel else 0.0
	if c.has("puxa"):   # positivo empurra para fora, negativo suga para o centro
		pm.radial_velocity_min = float(c["puxa"])
		pm.radial_velocity_max = float(c["puxa"])
	var solido := str(c.get("forma", "brilho")) in ["pedra", "cristal"]
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	if solido or bool(c.get("gira", false)):
		pm.particle_flag_rotate_y = solido
		pm.angular_velocity_min = -260.0
		pm.angular_velocity_max = 260.0
	if str(c.get("forma", "brilho")) == "faisca":
		pm.particle_flag_align_y = true
		pm.angle_min = 0.0
		pm.angle_max = 0.0
	var cor: Color = c.get("cor", Color.WHITE)
	var fim: Color = c.get("cor_fim", cor)
	if not solido:
		cor.a *= opac
		fim.a *= opac
	var rampa := Gradient.new()
	rampa.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	var brilho: Color = c.get("nucleo", cor)
	brilho.a = cor.a
	rampa.colors = PackedColorArray([brilho, cor, cor.lerp(fim, 0.6), Color(fim, fim.a if solido else 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	gt.width = 32
	pm.color_ramp = gt
	var curva := Curve.new()
	var cresce := float(c.get("cresce", 0.3))   # tamanho no fim da vida (1 = igual, 2 = dobra)
	curva.max_value = maxf(1.0, cresce)
	curva.add_point(Vector2(0.0, 1.0 if cresce <= 1.0 else 0.4))
	curva.add_point(Vector2(0.65, 1.0 if cresce <= 1.0 else lerpf(0.4, cresce, 0.8)))
	curva.add_point(Vector2(1.0, 0.0 if solido else cresce))
	var ct := CurveTexture.new()
	ct.curve = curva
	ct.width = 32
	pm.scale_curve = ct
	if _processos.size() > 220:
		_processos.clear()
	_processos[chave] = pm
	return pm


func _malha_gota(c: Dictionary) -> Mesh:
	var forma := str(c.get("forma", "brilho"))
	var fumaca := forma == "fumaca"
	var tex := str(c.get("textura", "ue_fonte/FB_VFX_Fumaca_Puff" if fumaca else "unreal_licenciado/brilho_mascara"))
	var grade: Array = c.get("grade", [4, 2] if fumaca and not c.has("textura") else [1, 1])
	var cobre := float(c.get("cobre", 1.0 if fumaca else 0.85))
	var chave := "gota|%s|%s|%s|%.2f" % [forma, tex, str(grade), cobre]
	if _materiais_gota.has(chave):
		return _materiais_gota[chave]
	var malha: Mesh
	if forma in ["pedra", "cristal"]:
		malha = _lasca(forma == "cristal")
		var solido := StandardMaterial3D.new()
		solido.vertex_color_use_as_albedo = true
		solido.vertex_color_is_srgb = true
		solido.roughness = 0.95
		solido.cull_mode = BaseMaterial3D.CULL_DISABLED
		if forma == "cristal":
			solido.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(malha as ArrayMesh).surface_set_material(0, solido)
	else:
		var q := QuadMesh.new()
		q.size = Vector2(0.22, 1.0) if forma == "faisca" else Vector2.ONE
		var mat := ShaderMaterial.new()
		mat.shader = SH_GOTA
		mat.set_shader_parameter("mascara", _textura(tex))
		mat.set_shader_parameter("grade", Vector2(float(grade[0]), float(grade[1])))
		mat.set_shader_parameter("faisca", 1.0 if forma == "faisca" else 0.0)
		mat.set_shader_parameter("cobre", cobre)
		q.material = mat
		malha = q
	_materiais_gota[chave] = malha
	return malha


# lasca irregular de poucos lados: pedra achatada ou cristal comprido
func _lasca(cristal: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alto := 1.1 if cristal else 0.5
	var topo := Vector3(0.08, alto, -0.05)
	var fundo := Vector3(-0.06, -alto * 0.75, 0.04)
	var anel: Array = []
	for i in range(5):
		var r: float = [0.52, 0.4, 0.56, 0.44, 0.36][i] * (0.5 if cristal else 1.0)
		anel.append(Vector3(cos(TAU * i / 5.0) * r, [0.08, -0.1, 0.05, 0.12, -0.06][i], sin(TAU * i / 5.0) * r))
	for i in range(5):
		for tri in [[anel[i], topo, anel[(i + 1) % 5]], [anel[(i + 1) % 5], fundo, anel[i]]]:
			var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
			for v in tri:
				st.set_normal(n)
				st.set_color(Color.WHITE)
				st.add_vertex(v)
	return st.commit()


func _criar_luz(e: Dictionary, c: Dictionary) -> bool:
	var acesas := 0
	for v in _vivos:
		if v["tipo"] == "luz":
			acesas += 1
	if acesas >= int(EFEITOS.limite("luzes_max", 4.0) * (1.0 if e["meu"] else GRAFICOS.efeitos("luzes"))):
		return false
	e["reserva"] = "luz"
	var l: OmniLight3D = _pegar("luz", func(): return OmniLight3D.new())
	l.shadow_enabled = false
	l.light_color = c.get("cor", Color.WHITE)
	l.omni_range = float(c.get("alcance_m", 4.0))
	l.light_energy = 0.0
	e["no"] = l
	e["plano"] = "luz"
	return true


# rastro: guarda por onde a base e a ponta (no osso) passaram e liga os pontos numa fita
func _criar_rastro(e: Dictionary, c: Dictionary, p: Dictionary) -> void:
	e["reserva"] = "rastro"
	var mi: MeshInstance3D = _pegar("rastro", _novo_mesh)
	mi.mesh = ImmediateMesh.new()
	mi.position = Vector3.ZERO
	var mat: ShaderMaterial = mi.material_override
	mat.shader = SH_RASTRO
	mat.set_shader_parameter("cor", c.get("cor", Color.WHITE))
	mat.set_shader_parameter("nucleo", c.get("nucleo", Color.WHITE))
	mat.set_shader_parameter("intensidade", e["inten"])
	mat.set_shader_parameter("opacidade", e["opac"])
	mat.set_shader_parameter("cobre", float(c.get("cobre", 0.92)))
	e["no"] = mi
	e["mat"] = mat
	e["pontos"] = []
	e["raio_m"] = float(p["raio_px"]) / 24.0 * float(c.get("alcance_raios", 0.0))
	e["resto"] = float(c.get("cauda_s", 0.14))
	e["plano"] = "rastro"


# ------------------------------------------------------------------ andar
func _andar(e: Dictionary, k: float, dt: float) -> void:
	var c: Dictionary = e["c"]
	var no: Node3D = e["no"]
	if e["tipo"] == "rastro":
		_andar_rastro(e, k, dt)
		return
	var pos: Vector3 = e["base"]
	var segue := bool(c.get("segue", e["ancora"] == "osso"))
	if e["ancora"] == "osso":
		if segue or float(e["t"]) <= 0.0:
			var x := _osso(e["m"], str(c.get("osso", "")))
			if x != Transform3D():
				var loc: Array = c.get("ponta", [0.0, 0.0, 0.0])
				e["base"] = x * Vector3(float(loc[0]), float(loc[1]), float(loc[2]))
			elif float(e["t"]) <= 0.0 and e["m"] != null:
				e["base"] = _cena._mundo(e["m"].x, e["m"].y) + Vector3.UP
		pos = e["base"]
	elif segue:
		var quem = e["alvo"] if e["ancora"] == "alvo" else e["m"]
		if quem != null and is_instance_valid(quem):
			pos = _cena._mundo(quem.x, quem.y)
			e["base"] = pos
			if bool(c.get("segue_mira", false)) and quem == e["m"]:
				e["ang"] = quem.f
				e["dir"] = Vector3(cos(quem.f), 0, sin(quem.f))
	pos += e["desloca"]
	pos += (e["dir"] as Vector3) * float(c.get("avanca_m", 0.0)) * sqrt(k) + Vector3.UP * float(c.get("sobe_m", 0.0)) * k
	no.position = pos
	var esc: Array = c.get("escala", [1.0, 1.0])
	var curva := k if bool(c.get("escala_linear", false)) else 1.0 - pow(1.0 - k, 2.5)   # abre rápido e assenta
	var s := maxf(0.001, lerpf(float(esc[0]), float(esc[1]), curva) * float(e["tam"]))
	var espelho := -1.0 if bool(c.get("inverte", false)) else 1.0
	var giro := -rad_to_deg(float(e["ang"]))
	var solto := float(e["giro0"]) + float(c.get("gira_graus_s", 0.0)) * float(e["t"])
	match str(e.get("plano", "cena")):
		"chao":
			no.position.y += 0.2 + 0.01 * int(c.get("ordem", 0))
			no.rotation_degrees = Vector3(-90.0, giro + solto, 0.0)
			no.scale = Vector3(s * float(c.get("largura", 1.0)), s * espelho, 1.0)
		"muro":
			no.position.y += 0.05
			no.scale = Vector3(s * 0.5, float(c.get("muro_m", 1.2)), s * 0.5)
		"camera":
			# de frente para a câmera; "pela_mira" gira a arte para a direção do golpe na tela
			var b: Basis = _cena.cam.global_transform.basis.orthonormalized() if _cena.cam != null else Basis.IDENTITY
			var ang := deg_to_rad(solto)
			if bool(c.get("pela_mira", false)):
				var d: Vector3 = e["dir"]
				ang += atan2(b.y.dot(d), b.x.dot(d))
			# um passo para perto da câmera: o corpo atingido não esconde o estouro
			no.position += b.z * float(c.get("perto_m", 0.9))
			no.basis = (b * Basis(Vector3(0, 0, 1), ang)).scaled_local(Vector3(s * float(c.get("largura", 1.0)), s * espelho, 1.0))
		"em_pe":   # plano vertical ao longo da direção do golpe
			no.rotation_degrees = Vector3(0.0, giro, solto)
			no.scale = Vector3(s * float(c.get("largura", 1.0)), s, 1.0)
		"corte":
			var alt: Array = c.get("alturas_m", [1.5, 0.8])
			no.position.y += (float(alt[0]) + float(alt[1])) * 0.5
			no.basis = Basis(Vector3.UP, -float(e["ang"])) * Basis(Vector3(1, 0, 0), deg_to_rad(float(c.get("inclina_graus", 0.0))))
		"gota":
			no.rotation_degrees = Vector3(0.0, giro, 0.0)
			if not e["comecou"]:
				e["comecou"] = true
				no.restart()
				no.emitting = true
			elif e["solta"] and float(e["t"]) >= float(e["vida"]):
				no.emitting = false
			no.speed_scale = 1.0 if dt <= 0.0 else clampf(dt / maxf(0.001, get_process_delta_time()), 0.02, 2.0)
		"luz":
			no.light_energy = float(e["opac"]) * float(c.get("energia", 2.0)) * float(e["inten"]) * (1.0 - k) * (1.0 - k)
		"cena":
			no.rotation_degrees = Vector3(0.0, giro + solto, 0.0)
			no.scale = Vector3.ONE * s
			if no.has_method("andar"):   # cena que se anima sozinha, no tempo da luta
				no.andar(float(e["t"]), float(e["vida"]), float(e["ativa"]))
	if e.has("mat"):
		e["mat"].set_shader_parameter("idade", minf(k, 0.999))


func _andar_rastro(e: Dictionary, k: float, dt: float) -> void:
	var c: Dictionary = e["c"]
	if float(e["raio_m"]) > 0.0:
		_andar_varrida(e, dt)
		return
	var cauda := float(c.get("cauda_s", 0.14))
	var pontos: Array = e["pontos"]
	for p in pontos:
		p[2] += dt
	if float(e["t"]) < float(e["vida"]):
		var x := _osso(e["m"], str(c["osso"]))
		if x != Transform3D():
			var b: Array = c.get("base", [0.0, 0.0, 0.0])
			var t: Array = c.get("ponta", [0.0, 0.5, 0.0])
			var pa := x * Vector3(float(b[0]), float(b[1]), float(b[2]))
			var pb := x * Vector3(float(t[0]), float(t[1]), float(t[2]))
			if pontos.is_empty() or (pontos[-1][1] as Vector3).distance_to(pb) > 0.02:
				pontos.append([pa, pb, 0.0])
	while not pontos.is_empty() and float(pontos[0][2]) > cauda:
		pontos.pop_front()
	var im: ImmediateMesh = e["no"].mesh
	im.clear_surfaces()
	if pontos.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := pontos.size()
	for i in range((n - 1) * 3 + 1):
		var f := i / 3.0
		var j := mini(int(f), n - 2)
		var w := f - j
		var ant: Array = pontos[maxi(0, j - 1)]
		var dep: Array = pontos[mini(n - 1, j + 2)]
		var vida := 1.0 - lerpf(float(pontos[j][2]), float(pontos[j + 1][2]), w) / cauda
		for lado in [0, 1]:
			im.surface_set_uv(Vector2(clampf(vida, 0.0, 1.0), float(lado)))
			im.surface_add_vertex((pontos[j][lado] as Vector3).cubic_interpolate(pontos[j + 1][lado], ant[lado], dep[lado], w))
	im.surface_end()


# rastro com "alcance_raios": a arma puxa um corte em lua que vai dela até a beira da área. O ângulo sai do osso a cada
# quadro, então o corte gira junto com o golpe, para o lado certo e no tempo do clipe. Pontos: [ângulo, altura, idade].
func _andar_varrida(e: Dictionary, dt: float) -> void:
	var c: Dictionary = e["c"]
	var cauda := float(c.get("cauda_s", 0.14))
	var pontos: Array = e["pontos"]
	for p in pontos:
		p[2] += dt
	var pe: Vector3 = _cena._mundo(e["m"].x, e["m"].y) if e["m"] != null and is_instance_valid(e["m"]) else e["base"]
	if float(e["t"]) < float(e["vida"]):
		var x := _osso(e["m"], str(c["osso"]))
		if x != Transform3D():
			var t: Array = c.get("ponta", [0.0, 0.5, 0.0])
			var d := x * Vector3(float(t[0]), float(t[1]), float(t[2])) - pe
			var ang := atan2(d.z, d.x)
			if not pontos.is_empty():
				ang = float(pontos[-1][0]) + angle_difference(float(pontos[-1][0]), ang)
			if pontos.is_empty() or absf(ang - float(pontos[-1][0])) > 0.05:
				pontos.append([ang, d.y, 0.0])
	while not pontos.is_empty() and float(pontos[0][2]) > cauda:
		pontos.pop_front()
	var im: ImmediateMesh = e["no"].mesh
	im.clear_surfaces()
	if pontos.size() < 2:
		return
	var fora: float = e["raio_m"]
	var dentro := float(c.get("raio_interno", 0.35))
	var n := pontos.size()
	var de: float = pontos[0][0]
	var giro := float(pontos[-1][0]) - de
	if absf(giro) < 0.01:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range((n - 1) * 6 + 1):
		var f := i / 6.0
		var j := mini(int(f), n - 2)
		var w := f - j
		var ang := lerpf(pontos[j][0], pontos[j + 1][0], w)
		var alto := lerpf(pontos[j][1], pontos[j + 1][1], w)
		var vida := clampf(1.0 - lerpf(pontos[j][2], pontos[j + 1][2], w) / cauda, 0.0, 1.0)
		var u := sqrt(vida)                                          # segura o brilho até perto do fim
		var s := clampf((ang - de) / giro, 0.0, 1.0)                 # 0 na cauda, 1 na arma
		var gordo := smoothstep(0.0, 0.5, s) * (1.0 - smoothstep(0.5, 1.0, s)) * u   # lua: fina nas duas pontas
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		im.surface_set_uv(Vector2(u, 0.0))
		im.surface_add_vertex(pe + dir * fora * lerpf(0.97, dentro, gordo) + Vector3.UP * alto)
		im.surface_set_uv(Vector2(u, 1.0))
		im.surface_add_vertex(pe + dir * fora + Vector3.UP * minf(alto, 0.8))
	im.surface_end()


# camadas "continuo": nascem com o primeiro skill_nivel e seguem a intensidade até parar
func _continuar(sim, dt: float) -> void:
	var niveis: Dictionary = sim.fx.skills.niveis
	for id in niveis:
		var n: Dictionary = niveis[id]
		if _corpo(n["m"]) == null:
			continue
		var r := EFEITOS.receita(str(n["chave"]), str(n["o"].get("variante", "")))
		var i := 0
		for c in r["continuo"]:
			i += 1
			if str(c["tipo"]) in ["som", "tremor", "corte", "luz"]:
				continue
			var ch := "%s|%d" % [id, i]
			if not _continuos.has(ch):
				var p := {"c": c, "m": n["m"], "x": n["m"].x, "y": n["m"].y, "ang": n["m"].f, "ancora": str(c.get("ancora", "dono")),
					"raio_px": float(n["o"].get("raio_px", 72.0)), "escala": r["escala"], "intensidade": r["intensidade"],
					"chave": n["chave"], "fase": "continuo", "alvo": null}
				if not _cabe(c, p, n["m"] == sim.P[0]):
					continue
				var cc: Dictionary = c.duplicate()
				cc["segue"] = true
				cc["segue_mira"] = true
				if cc["tipo"] == "particulas" and not cc.has("por_segundo"):
					cc["por_segundo"] = float(cc.get("quantidade", 12)) / maxf(0.05, float(cc.get("vida", 0.5)))
				p["c"] = cc
				var e := _criar(cc, p, n["m"] == sim.P[0])
				if e.is_empty():
					continue
				contagem[c["tipo"]] = int(contagem.get(c["tipo"], 0)) + 1
				e["nivel"] = 0.0
				e["id"] = id
				e["vida"] = 1.0e9
				_continuos[ch] = e
	for ch in _continuos.keys():
		var e: Dictionary = _continuos[ch]
		var n = niveis.get(e["id"])
		var alvo := float(n["nivel"]) if n != null and _corpo(e["m"]) != null else 0.0
		e["nivel"] = move_toward(float(e["nivel"]), alvo, dt * 5.0)
		e["t"] = float(e["t"]) + dt
		if n == null and float(e["nivel"]) <= 0.0:
			_continuos.erase(ch)
			if e["tipo"] == "particulas":
				e["vida"] = e["t"]   # deixa as últimas partículas terminarem
				_vivos.append(e)
			else:
				_guardar(e)
			continue
		var c: Dictionary = e["c"]
		var ciclo := float(c.get("vida", 0.6))
		_andar(e, fmod(float(e["t"]), ciclo) / ciclo, dt)
		var opac: Array = c.get("opacidade_nivel", [0.0, 1.0])
		var forca := lerpf(float(opac[0]), float(opac[1]), float(e["nivel"])) * minf(1.0, float(e["nivel"]) * 6.0)
		if e.has("mat"):
			e["mat"].set_shader_parameter("opacidade", forca * float(e["opac"]))
		if c.has("tamanho_nivel"):
			var tn: Array = c["tamanho_nivel"]
			e["no"].scale *= maxf(0.001, lerpf(float(tn[0]), float(tn[1]), float(e["nivel"])))
		if e["no"] is GPUParticles3D:
			e["no"].amount_ratio = clampf(forca, 0.02, 1.0)
			e["no"].emitting = forca > 0.02


# ------------------------------------------------------------------ corpo e ossos
# modelo 3D do lutador, ou null se ele não está à vista
func _corpo(m):
	if m == null or not is_instance_valid(m):
		return null
	var i: int = _cena.sim.P.find(m)
	if i < 0 or i >= _cena.corpos.size() or not _cena.corpos[i].visible:
		return null
	return _cena.corpos[i]


# osso em metros do mundo, sem a escala do modelo (deslocamentos do JSON em metros)
func _osso(m, nome: String) -> Transform3D:
	var modelo = _cena._modelo_do_lutador(m) if m != null and _corpo(m) != null else null
	if modelo == null or modelo.esqueleto == null:
		return Transform3D()
	var i: int = modelo.esqueleto.find_bone(nome)
	if i < 0:
		return Transform3D()
	var x: Transform3D = modelo.esqueleto.global_transform * modelo.esqueleto.get_bone_global_pose(i)
	return Transform3D(x.basis.orthonormalized(), x.origin)
