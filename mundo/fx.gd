extends RefCounted
# Efeitos visuais: partículas, anéis, cortes, rastros de dash e tremor de tela.

const CONTAS := preload("res://nucleo/contas.gd")   # contas em C++, quando a biblioteca abre
const EFEITOS := preload("res://nucleo/efeitos_skill.gd")   # VFX + SFX em camadas (data/efeitos_skill/)
const GRAFICOS := preload("res://nucleo/graficos.gd")   # o que o jogador escolheu nas configurações
const IDIOMA := preload("res://interface/idioma.gd")   # faixas de texto traduzidas
const UI := preload("res://interface/ui.gd")   # fonte de título dos avisos

var parts: Array = []
# As faíscas são muitas (mais de 200 numa luta cheia) e andam em todo quadro: a conta e o desenho delas ficam em
# C++ (nativo/src/faiscas.cpp). Sem a biblioteca, _passo_partes e _desenhar_partes fazem o mesmo aqui, com `parts`.
var faiscas = CONTAS.criar(&"FaiscasNativas")


## Põe uma faísca no mundo. `p`: x, y, vx, vy, life, col, size, grav e, se for risco, streak.
func parte(p: Dictionary) -> void:
	if faiscas == null:
		p["t"] = 0.0
		parts.append(p)
	else:
		faiscas.adicionar(p["x"], p["y"], p["vx"], p["vy"], p["life"], p["col"], p["size"], p["grav"], p.get("streak", false))

## true na partida 3D (arena3d/vfx_camadas_3d.gd)
var render3d := false
var rings: Array = []
var slashes: Array = []
var ghosts: Array = []
var tracers: Array = []   # risco reto da flecha com snap, pontos ja calculados
var rastros: Array = []   # rastro de dash no chao, tambem na partida 3D
const DURACAO_TREMOR := 0.10
const LIMITE_TREMOR := 1.8
var fase_tremor := 0.0
var shake := 0.0
var hitstop := 0.0
var sprs: Array = []
# As imagens valem para o jogo inteiro: cada partida (e o ensaio do loading) cria um FX novo, e com a
# lista nele o primeiro golpe da luta lia tudo do disco outra vez.
static var texcache := {}
var flash_col := Color(1, 1, 1, 0)
# câmera lenta (tempo real), zoom de câmera, chute direcional e faixas de texto grandes
var slow_t := 0.0
var slow_k := 1.0
var zoom := 1.0
var zoom_target := 1.0
var zoom_t := 0.0
var focus := Vector2(480, 300)
var kick_v := Vector2.ZERO
var banners: Array = []   # avisos centrais pendentes e o da tela, em ordem de chegada
var pontos_hud: Array = []   # fila compacta de pontos acima das skills (nunca no meio da tela)
var _pontos_cfg := {}
var _aviso_atual = null   # o único aviso desenhado agora (fila em data/avisos.json)
var _aviso_seq := 0
var _avisos_cfg := {}
var _avisos_regex := {}
var vfx3d_fila: Array = []  # pedidos para arena3d/vfx_piloto_3d.gd, drenados pelo jogo 3D
var _atlas_ativos: Array = []  # atlas ja disparado por dono+skill, para nao empilhar a mesma animacao
var lights: Array = []   # clarão de luz no chão no momento do impacto

# ---- Efeitos animados em tira (<pasta>/<nome>.png + json com quadros, largura e altura)
# Arte PRÓPRIA fica em assets/vfx/proprios/ (proprios.json) e tem prioridade.
# Arte de TERCEIROS (assets/vfx/terceiros/) é só PLACEHOLDER, sem licença: antes de lançar,
# troque cada uma por arte própria com o mesmo nome em proprios/, ou desligue aqui:
const USE_THIRD_PARTY := false
const VFX_OWN_DIR := "res://assets/vfx/proprios/"
const VFX_DIR := "res://assets/vfx/terceiros/"
static var vfx_meta := {}
static var vfx_dir := {}   # nome -> pasta de onde o efeito vem
static var vfx_tex := {}
var anims: Array = []
# partida em rede: o anfitrião grava os efeitos de cada quadro para mandar aos outros PCs (net.gd)
var rec = null

var autor = null       # de quem é o efeito que está sendo solto (main.gd vez_de); null = do mapa
var fora: Callable     # main.gd fora_da_tela: quem está no Duelo Real não vê o que é de fora


## Grava para a rede e diz se o efeito aparece nesta tela.
func _r(nm: String, a: Array) -> bool:
	if rec != null:
		rec.append([nm, a, autor])
	return not (fora.is_valid() and fora.call(autor))


## A tela entrou no Duelo Real: o que ainda estava no ar ficou no mapa.
func trocar_plano() -> void:
	limpar_partes()
	for l in [rings, slashes, ghosts, tracers, rastros, sprs, anims, lights, vfx3d_fila]:
		l.clear()


# faíscas de um estouro, conforme a opção "Efeitos de skill" das configurações
func _quantas(n: int) -> int:
	return maxi(mini(n, 2), roundi(n * GRAFICOS.efeitos("particulas")))


func burst(x: float, y: float, col: Color, n: int, spd: float, life: float, size: float = 3.0, grav: float = 0.0, ang: float = 0.0, spread: float = TAU) -> void:
	if not _r("burst", [x, y, col, n, spd, life, size, grav, ang, spread]):
		return
	for i in range(_quantas(n)):
		var a := ang + (randf() - 0.5) * spread
		var s := spd * randf_range(0.3, 1.0)
		parte({"x": x, "y": y, "vx": cos(a) * s, "vy": sin(a) * s,
			"life": life * randf_range(0.6, 1.0), "col": col, "size": size * randf_range(0.6, 1.3), "grav": grav})


# faíscas: riscos rápidos saindo na direção do golpe (desenhados como traços, não bolinhas)
func sparks(x: float, y: float, ang: float, col: Color, n: int = 8, spd: float = 420.0, spread: float = 1.3) -> void:
	if not _r("sparks", [x, y, ang, col, n, spd, spread]):
		return
	for i in range(_quantas(n)):
		var a := ang + (randf() - 0.5) * spread
		var sp := spd * randf_range(0.45, 1.0)
		parte({"x": x, "y": y, "vx": cos(a) * sp, "vy": sin(a) * sp, "life": randf_range(0.12, 0.22),
			"col": col if randf() < 0.6 else Color(1, 1, 0.9), "size": 2.0, "grav": 0.0, "streak": true})


# partículas redondas de energia (glow + núcleo), sem quadradinho pixel
func burst_redondo(x: float, y: float, col: Color, n: int = 12, spd: float = 220.0, life: float = 0.34, size: float = 3.4) -> void:
	if not _r("burst_redondo", [x, y, col, n, spd, life, size]):
		return
	for i in range(_quantas(n)):
		var a := randf() * TAU
		var v := spd * randf_range(0.25, 1.0)
		parte({"x": x, "y": y, "vx": cos(a) * v, "vy": sin(a) * v,
			"life": life * randf_range(0.6, 1.0), "col": col, "size": size * randf_range(0.65, 1.3), "grav": 0.0, "redondo": true})


# nome antigo mantido para quem já chama; o desenho agora é esfera de energia
func pixel_burst(x: float, y: float, col: Color, n: int = 14, spd: float = 240.0) -> void:
	burst_redondo(x, y, Color(1, 1, 0.95), maxi(2, n / 4), spd * 0.5, 0.18, 3.0)
	burst_redondo(x, y, col.lightened(0.25), n, spd, 0.34, 3.6)
	burst_redondo(x, y, col.darkened(0.2), maxi(2, n / 2), spd * 0.7, 0.42, 2.8)
	light(x, y + 10.0, 46.0, col, 0.22)


func light(x: float, y: float, r: float, col: Color, life: float = 0.2) -> void:
	if not _r("light", [x, y, r, col, life]):
		return
	if lights.size() > 40:
		return
	lights.append({"x": x, "y": y, "r": r, "col": col, "t": 0.0, "life": life})


func ring(x: float, y: float, r: float, col: Color, life: float = 0.35, w: float = 4.0) -> void:
	if not _r("ring", [x, y, r, col, life, w]):
		return
	if render3d and life >= 0.2:   # na partida 3D não existe círculo no chão: a onda é desenhada em arena3d/vfx_camadas_3d.gd
		skills.onda_chao(x, y, r, col, life * 1.4)
		return
	rings.append({"x": x, "y": y, "r": r, "t": 0.0, "life": life, "col": col, "w": w})


func slash(x: float, y: float, a: float, r: float, arc: float, col: Color, life: float = 0.2) -> void:
	if not _r("slash", [x, y, a, r, arc, col, life]):
		return
	slashes.append({"x": x, "y": y, "a": a, "r": r, "arc": arc, "t": 0.0, "life": life, "col": col})


# Piloto VFX 3D: skill pede, cena 3D desenha. Rede grava igual aos outros efeitos.
func vfx3d(tipo: String, x: float, y: float, angulo: float = 0.0, raio_px: float = 72.0, cor: Color = Color.WHITE, atraso: float = 0.0, grande: bool = false, nome: String = "", vida: float = 0.0) -> void:
	if not _r("vfx3d", [tipo, x, y, angulo, raio_px, cor, atraso, grande, nome, vida]):
		return
	vfx3d_fila.append({"tipo": tipo, "x": x, "y": y, "angulo": angulo, "raio_px": raio_px, "cor": cor, "atraso": atraso, "grande": grande, "nome": nome, "vida": vida})


# ---- Efeitos de skill em camadas (visual + som). Receita: data/efeitos_skill/<heroi>.json,
# guia: docs/EFEITOS_SKILL.md. Os quatro vão para os convidados da rede como os outros efeitos.
var skills := EFEITOS.new()


# ex.: g.fx.skill("daiken/q1", m, {"impacto": 0.16, "raio_px": 88.0}). m pode ser null (evento solto com x/y)
func skill(chave: String, m, o: Dictionary = {}) -> void:
	if not _r("skill", [chave, m, o]) and m == null:
		return   # evento solto (sem dono) de quem está em outro plano
	skills.disparar(chave, m, o)


# camadas de "acerto" em cima de quem foi atingido
func skill_acerto(chave: String, m, alvo, o: Dictionary = {}) -> void:
	_r("skill_acerto", [chave, m, alvo, o])
	skills.acertou(chave, m, alvo, o)


# camadas "continuo": chamar todo passo com a intensidade de 0 a 1; parou de chamar, apaga
var _nivel_rec := {}
func skill_nivel(chave: String, m, valor: float, o: Dictionary = {}) -> void:
	if rec != null and m != null:
		# para a rede vai no máximo a cada 0,1 s (e na hora de apagar): o desenho suaviza o meio
		var id := "%d|%s" % [m.get_instance_id(), chave]
		if valor <= 0.0 or skills.relogio - float(_nivel_rec.get(id, -1.0)) >= 0.1:
			_nivel_rec[id] = skills.relogio
			_r("skill_nivel", [chave, m, valor, o])
	skills.nivel(chave, m, valor, o)


func skill_cancelar(m, chave: String = "") -> void:
	_r("skill_cancelar", [m, chave])
	skills.cancelar(m, chave)


# área com "efx": a receita usa o mesmo instante, centro e raio da área que dá o dano
func skill_da_area(a: Dictionary) -> void:
	var o := opcoes_area(a)
	o["impacto"] = float(a["delay"])
	if float(a["dur"]) > 0.0:
		o["saida"] = float(a["delay"]) + float(a["dur"])
	skill(str(a["efx"]), a.get("o"), o)


func opcoes_area(a: Dictionary) -> Dictionary:
	var o := {"x": a["x"], "y": a["y"], "raio_px": a["r"], "variante": str(a.get("efx_variante", ""))}
	if a["k"] == "f":
		o["angulo"] = a["a"]
	return o


# Atlas animado das skills (30 skills, 8x8 quadros, arte no plano do chao, mira +X).
# Lado e duracao vem do manifesto; duracao longa e cortada em 2,2 s para nao poluir.
# Onde mudar: assets/vfx/atlas_skills/manifesto.json
const ATLAS := {
	"war_b": ["T_Valeron_Combo", 7.0, 1.02],
	"war_q": ["T_Valeron_GolpeSismico", 18.0, 0.72],
	"war_e": ["T_Valeron_GuardadeFerro", 5.0, 2.2],
	"war_r": ["T_Valeron_QuebraTerra", 12.0, 0.85],
	"war_s": ["T_Valeron_Investida", 11.0, 0.18],
	"arc_b": ["T_Lyra_Tiro", 9.0, 1.35],
	"arc_q": ["T_Lyra_FlechaPerfurante", 12.0, 0.5],
	"arc_e": ["T_Lyra_Armadilha", 5.0, 2],
	"arc_r": ["T_Lyra_ChuvadeFlechas", 10.0, 2.2],
	"arc_s": ["T_Lyra_Rolamento", 15.0, 0.55],
	"mag_b": ["T_Thalion_Estilhaco", 6.0, 0.69],
	"mag_q": ["T_Thalion_LancadeGelo", 8.0, 1.37],
	"mag_e": ["T_Thalion_MuralhadeGelo", 6.0, 2.2],
	"mag_r": ["T_Thalion_ZeroAbsoluto", 14.0, 2.2],
	"mag_s": ["T_Thalion_Blink", 9.0, 0.34],
	"dk_b": ["T_Nyxar_Orbes", 6.0, 0.8],
	"dk_q": ["T_Nyxar_CorrentedeAlmas", 13.0, 0.78],
	"dk_e": ["T_Nyxar_PassoSombrio", 7.0, 2.2],
	"dk_r": ["T_Nyxar_Eclipse", 10.0, 2.2],
	"dk_s": ["T_Nyxar_Nevoa", 9.0, 1.6],
	"brom_b": ["T_Brom_Martelada", 8.0, 0.93],
	"brom_q": ["T_Brom_Terremoto", 13.0, 0.72],
	"brom_e": ["T_Brom_Rugido", 15.0, 2],
	"brom_r": ["T_Brom_ColossodeFuria", 14.0, 2.2],
	"brom_s": ["T_Brom_Avalanche", 8.0, 0.14],
	"ves_b": ["T_Vesper_CorteDuplo", 6.0, 0.74],
	"ves_q": ["T_Vesper_CorteemX", 6.0, 0.4],
	"ves_e": ["T_Vesper_MarcadaMorte", 5.0, 2.2],
	"ves_r": ["T_Vesper_DancadasLaminas", 7.0, 1.75],
	"ves_s": ["T_Vesper_PassoSombrio", 9.0, 1.5],
}


# O centro do plano e o centro da skill, nao sempre o heroi: area mira no destino,
# projetil usa atlas_frente() e dash/teleporte usa atlas_entre() quando o manifesto
# pede "meio". Se o mesmo dono repetir a skill enquanto o atlas ainda vive (basico
# em combo, por exemplo), nao empilha outra copia: a animacao ja contem os golpes
# seguintes e os efeitos legados de cada golpe continuam saindo.
func atlas_skill(chave: String, x: float, y: float, angulo: float, dono = null) -> bool:
	if not ATLAS.has(chave):
		return false
	var dono_id: int = dono.get_instance_id() if dono is Object else 0
	for ativo in _atlas_ativos:
		if ativo["chave"] == chave and int(ativo["dono"]) == dono_id:
			return false
	var a: Array = ATLAS[chave]
	_atlas_ativos.append({"chave": chave, "dono": dono_id, "t": 0.0, "vida": float(a[2])})
	vfx3d("atlas", x, y, angulo, float(a[1]) * 24.0, Color.WHITE, 0.0, false, str(a[0]), float(a[2]))
	return true


# Projetil/corrente: a arte nasce na borda esquerda do plano e avanca para +X.
# Deslocar meio lado poe a cauda no heroi e o corpo do efeito na frente dele.
func atlas_frente(chave: String, x: float, y: float, angulo: float, dono = null) -> bool:
	if not ATLAS.has(chave):
		return false
	var meio_lado_px: float = float(ATLAS[chave][1]) * 12.0  # lado_m * 24 px/m / 2
	return atlas_skill(chave, x + cos(angulo) * meio_lado_px, y + sin(angulo) * meio_lado_px, angulo, dono)


# Dash/teleporte/corrente com centro "meio" no manifesto: plano centrado entre
# origem e destino, nao colado no heroi antes de ele sair do lugar.
func atlas_entre(chave: String, x0: float, y0: float, x1: float, y1: float, angulo: float, dono = null) -> bool:
	return atlas_skill(chave, (x0 + x1) * 0.5, (y0 + y1) * 0.5, angulo, dono)


# Tracer da flecha: segmento reto curto que some rapido, sem curva mole.
func tracer(pts: Array, col: Color, life: float = 0.1, larg: float = 3.0) -> void:
	if not _r("tracer", [pts, col, life, larg]):
		return
	if tracers.size() > 80:
		tracers.pop_front()
	tracers.append({"pts": pts, "col": col, "t": 0.0, "life": life, "larg": larg})


# Rastro de dash: disco achatado no chao na cor do heroi, desenhado sob os corpos.
func rastro(x: float, y: float, ang: float, col: Color, life: float = 0.34, larg: float = 34.0) -> void:
	if not _r("rastro", [x, y, ang, col, life, larg]):
		return
	if rastros.size() > 120:
		rastros.pop_front()
	rastros.append({"x": x, "y": y, "a": ang, "col": col, "t": 0.0, "life": life, "larg": larg})


func ghost(tex: Texture2D, x: float, foot: float, sz: Vector2, flip: bool, col: Color, life: float = 0.25) -> void:
	if fora.is_valid() and fora.call(autor):
		return
	ghosts.append({"tex": tex, "x": x, "foot": foot, "sz": sz, "flip": flip, "col": col, "t": 0.0, "life": life})


func tex(nm: String) -> Texture2D:
	if not texcache.has(nm):
		texcache[nm] = load("res://assets/fx/%s.png" % nm)
	return texcache[nm]


# Sprite de efeito. size = largura em px. ground=true: achatado no chão (2.5D) e desenhado sob os personagens.
func sprite(nm: String, x: float, y: float, size: float, life: float, rot: float = 0.0, spin: float = 0.0, grow: float = 0.0, ground: bool = false, alpha: float = 1.0) -> void:
	if not _r("sprite", [nm, x, y, size, life, rot, spin, grow, ground, alpha]):
		return
	sprs.append({"tex": tex(nm), "x": x, "y": y, "size": size, "life": life, "t": 0.0, "rot": rot, "spin": spin,
		"grow": grow, "ground": ground, "alpha": alpha})


func _read_vfx_json(dir: String, file: String) -> void:
	var f := FileAccess.open(dir + file, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if not d is Dictionary:
		return
	for nm in d:
		if nm.begins_with("_") or vfx_meta.has(nm):
			continue
		vfx_meta[nm] = d[nm]
		vfx_dir[nm] = dir


func _load_vfx_meta() -> void:
	if not vfx_meta.is_empty():
		return
	_read_vfx_json(VFX_OWN_DIR, "proprios.json")   # próprios primeiro: ganham do mesmo nome em terceiros
	if USE_THIRD_PARTY:
		_read_vfx_json(VFX_DIR, "terceiros.json")


func has_vfx(nm: String) -> bool:
	_load_vfx_meta()
	return vfx_meta.has(nm) and vfx_texture(nm) != null


func vfx_texture(nm: String) -> Texture2D:
	if not vfx_tex.has(nm):
		_load_vfx_meta()
		var path: String = str(vfx_dir.get(nm, VFX_DIR)) + nm + ".png"
		var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
		if t == null:
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img != null and not img.is_empty():
				t = ImageTexture.create_from_image(img)
		vfx_tex[nm] = t
	return vfx_tex[nm]


# Efeito animado quadro a quadro. w = largura na tela (px). Opções em o:
#   fps (16), rot (radianos), flip (espelha na horizontal), anchor ("c" centro / "b" base no chão),
#   under (desenha sob os personagens), alpha, squash (achatamento vertical),
#   loop (segundos repetindo os quadros loop_from..loop_to antes de terminar),
#   follow (lutador que o efeito acompanha), dx/dy (deslocamento do follow), delay (segundos).
# Retorna false se o efeito não existe (aí quem chamou usa o efeito antigo).
func anim(nm: String, x: float, y: float, w: float, o: Dictionary = {}) -> bool:
	if not _r("anim", [nm, x, y, w, o]):
		return has_vfx(nm)
	if not has_vfx(nm):
		return false
	var m: Dictionary = vfx_meta[nm]
	var n: int = int(m["frames"])
	var fps: float = o.get("fps", 16.0)
	var loop: float = o.get("loop", 0.0)
	var lf: int = int(o.get("loop_from", 0))
	var lt: int = int(o.get("loop_to", n - 1))
	# com loop: quadros 0..loop_from-1 de entrada, repete loop_from..loop_to por "loop" segundos, depois o resto
	var life: float = (float(lf) / fps + loop + float(n - lt - 1) / fps) if loop > 0.0 else float(n) / fps
	anims.append({"nm": nm, "x": x, "y": y, "w": w, "n": n, "fw": float(m["w"]), "fh": float(m["h"]), "fps": fps,
		"rot": o.get("rot", 0.0), "flip": o.get("flip", false), "anchor": o.get("anchor", "c"), "under": o.get("under", false),
		"alpha": o.get("alpha", 1.0), "squash": o.get("squash", 1.0), "loop": loop, "lf": lf, "lt": lt,
		"follow": o.get("follow", null), "dx": o.get("dx", 0.0), "dy": o.get("dy", 0.0),
		"t": -float(o.get("delay", 0.0)), "life": life, "tex": vfx_texture(nm)})
	return true


# Desenha um quadro solto (ex.: corpo de um projétil). rot gira em volta do centro.
func draw_frame(ci: CanvasItem, nm: String, pos: Vector2, w: float, rot: float, frame: int, alpha: float = 1.0) -> bool:
	if not has_vfx(nm):
		return false
	var m: Dictionary = vfx_meta[nm]
	var fw: float = float(m["w"])
	var fh: float = float(m["h"])
	var sc := w / fw
	var fr: int = posmod(frame, int(m["frames"]))
	ci.draw_set_transform(pos, rot, Vector2(sc, sc))
	ci.draw_texture_rect_region(vfx_texture(nm), Rect2(-fw * 0.5, -fh * 0.5, fw, fh), Rect2(fr * fw, 0.0, fw, fh), Color(1, 1, 1, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


func _anim_frame(a: Dictionary) -> int:
	var t: float = a["t"]
	if a["loop"] > 0.0:
		var intro: float = float(a["lf"]) / a["fps"]
		if t < intro:
			return int(t * a["fps"])
		t -= intro
		if t < a["loop"]:
			return a["lf"] + int(t * a["fps"]) % (a["lt"] - a["lf"] + 1)
		return mini(a["n"] - 1, a["lt"] + 1 + int((t - a["loop"]) * a["fps"]))
	return mini(a["n"] - 1, int(t * a["fps"]))


func _draw_anims(ci: CanvasItem, under: bool) -> void:
	for a in anims:
		if a["under"] != under or a["t"] < 0.0:
			continue
		var fr := _anim_frame(a)
		var fw: float = a["fw"]
		var fh: float = a["fh"]
		var sc: float = a["w"] / fw
		var org := Vector2(-fw * 0.5, -fh if a["anchor"] == "b" else -fh * 0.5)
		var xf := Transform2D(a["rot"], Vector2((-sc if a["flip"] else sc), sc * a["squash"]), 0.0, Vector2(a["x"], a["y"]))
		ci.draw_set_transform_matrix(xf)
		var k: float = a["t"] / a["life"]
		var al: float = a["alpha"] * (1.0 if k < 0.85 else (1.0 - k) / 0.15)
		ci.draw_texture_rect_region(a["tex"], Rect2(org, Vector2(fw, fh)), Rect2(fr * fw, 0.0, fw, fh), Color(1, 1, 1, al))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func screen(col: Color, a: float) -> void:
	flash_col = Color(col.r, col.g, col.b, maxf(flash_col.a, a))


func _draw_sprs(ci: CanvasItem, ground: bool) -> void:
	for s in sprs:
		if s["ground"] != ground or s["tex"] == null:
			continue
		var p: float = s["t"] / s["life"]
		var t: Texture2D = s["tex"]
		var sc: float = s["size"] * (1.0 + s["grow"] * p) / t.get_size().x
		var squash := 0.6 if ground else 1.0
		var xf := Transform2D(0.0, Vector2(1.0, squash), 0.0, Vector2(s["x"], s["y"])) * Transform2D(s["rot"], Vector2(sc, sc), 0.0, Vector2.ZERO)
		ci.draw_set_transform_matrix(xf)
		var a: float = s["alpha"] * (1.0 - p * p)
		ci.draw_texture_rect(t, Rect2(-t.get_size() * 0.5, t.get_size()), false, Color(1, 1, 1, a))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_screen(ci: CanvasItem) -> void:
	if flash_col.a > 0.01:
		ci.draw_rect(ci.get_global_transform_with_canvas().affine_inverse() * ci.get_viewport_rect(), flash_col)


var shake_mul := 1.0   # configuração "tremor da tela" (menu do ESC)

func add_shake(v: float) -> void:
	if not _r("add_shake", [v]):
		return
	tremor_local(v)


# A receita de skill já é replicada. Não reenviar o tremor para a rede.
func tremor_local(v: float) -> void:
	if shake_mul > 0.0:
		shake = maxf(shake, minf(v, LIMITE_TREMOR))


func stop(t: float) -> void:
	hitstop = maxf(hitstop, t)


func offset() -> Vector2:
	# Um impulso e uma volta menor. Ler a câmera duas vezes no mesmo quadro não muda a mira.
	var k := fase_tremor / DURACAO_TREMOR
	var pulso := sin(TAU * k) * (1.0 - k) * shake
	var movimento := Vector2(0.6, -0.8) * pulso + kick_v * 0.45
	return movimento.limit_length(LIMITE_TREMOR) * shake_mul


# k = fração da velocidade normal (0.2 = 5x mais lento) por t segundos reais
func slow(t: float, k: float) -> void:
	if t >= slow_t or k <= slow_k:
		slow_t = maxf(slow_t, t)
		slow_k = minf(slow_k, k) if slow_t > 0.0 else k


# Último golpe (o abate que decide o round): câmera lenta forte, zoom em quem caiu e clarão.
# Vai gravado para a rede, então o convidado também vê o zoom e o clarão.
# Duração e velocidade vêm de data/balance.json (geral.golpe_final_segundos / golpe_final_velocidade).
func golpe_final(x: float, y: float, t: float, k: float) -> void:
	_r("golpe_final", [x, y, t, k])
	# os efeitos de dentro não são gravados de novo (senão o convidado veria tudo em dobro)
	var gravando = rec
	rec = null
	slow(t, k)
	punch_zoom(1.35, Vector2(x, y - 20.0), t)
	screen(Color(1, 0.95, 0.85), 0.45)
	add_shake(12.0)
	ring(x, y + 10.0, 110.0, Color(1, 0.9, 0.5), 0.8, 7.0)
	ring(x, y + 10.0, 60.0, Color.WHITE, 0.5, 4.0)
	burst(x, y - 14.0, Color(1, 0.85, 0.5), 32, 380.0, 0.9, 4.0, 250.0)
	rec = gravando


func time_scale() -> float:
	return slow_k if slow_t > 0.0 else 1.0


func punch_zoom(z: float, at: Vector2, hold: float) -> void:
	zoom_target = maxf(zoom_target if zoom_t > 0.0 else 1.0, z)
	zoom_t = maxf(zoom_t, hold)
	focus = at


func kick(dir: float, amount: float) -> void:
	if shake_mul > 0.0:
		kick_v = (kick_v + Vector2(cos(dir), sin(dir)) * amount).limit_length(2.2)


# Pontos da partida (+100 ELIMINACAO, +250 ROUND, +150 OBJETIVO): fila compacta
# acima das skills do HUD, subindo e sumindo com fade. Nunca banner no meio da tela.
# Posicao, tamanho, tempo e teto da fila em data/pontos_partida.json, bloco hud_pontos.
func _cfg_pontos_hud() -> Dictionary:
	if not _pontos_cfg.is_empty():
		return _pontos_cfg
	var f := FileAccess.open("res://data/pontos_partida.json", FileAccess.READ)
	if f != null:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.get("hud_pontos") is Dictionary:
			_pontos_cfg = d["hud_pontos"]
	if _pontos_cfg.is_empty():
		_pontos_cfg = {"x_centro": 480, "y_base": 498, "espacamento": 18, "tamanho": 15,
			"duracao_s": 1.6, "fade_s": 0.5, "subida_px": 10, "maximo_visivel": 3}
	return _pontos_cfg


func pontos(texto: String, col: Color) -> void:
	_r("pontos", [texto, col])
	var cfg := _cfg_pontos_hud()
	# mesmo texto ainda vivo: renova o tempo em vez de empilhar repetido
	for item in pontos_hud:
		if item["s"] == texto:
			item["t"] = 0.0
			return
	pontos_hud.append({"s": texto, "col": col, "t": 0.0,
		"life": float(cfg.get("duracao_s", 1.6))})
	while pontos_hud.size() > int(cfg.get("maximo_visivel", 3)):
		pontos_hud.pop_front()


# Aviso curto no topo da tela, abaixo do relógio. Tamanho e altura vêm de data/avisos.json, na_tela;
# os que chegam na chamada (size, y) ficaram só pelo formato da mensagem de rede.
# Fila única: um aviso por vez, o próximo espera o atual sair (nada sobrepõe).
# Prioridade, duração e espera máxima de cada categoria ficam em data/avisos.json.
# Fim de round e de partida interrompem um aviso menor na tela (ex.: "VOCÊ CAIU"
# espera "VOCÊ VENCEU O ROUND!" sair); o interrompido volta para a fila e aparece
# depois com o tempo que faltava. Aviso velho demais na fila é descartado.
func banner(s: String, col: Color, size: int, life: float = 1.0, y: float = 210.0) -> void:
	_r("banner", [s, col, size, life, y])
	var cfg := _cfg_avisos()
	if bool(cfg.get("ignorar_repetido", true)):
		for b in banners:
			if b["s"] == s:
				return
	var cat := _categoria_aviso(s)
	var duracao := float(cat.get("duracao_s", 0.0))
	_aviso_seq += 1
	var novo := {"s": s, "col": col, "size": size, "t": 0.0, "y": y,
		"life": duracao if duracao > 0.0 else life,
		"prio": int(cat.get("prioridade", 10)),
		"espera": 0.0, "espera_max": float(cat.get("espera_maxima_s", 0.0)),
		"seq": _aviso_seq}
	banners.append(novo)
	_podar_fila_avisos()
	if _aviso_atual == null or not banners.has(_aviso_atual):
		_promover_aviso()
	elif novo["prio"] >= int(cfg.get("limiar_preempcao", 90)) and novo["prio"] > int(_aviso_atual["prio"]):
		_aviso_atual["espera"] = 0.0   # interrompido volta para a fila, sem perder o tempo que faltava
		_aviso_atual = novo


# Texto do aviso que está na tela agora ("" se nenhum). Para teste e depuração.
func aviso_atual_texto() -> String:
	if _aviso_atual == null or not banners.has(_aviso_atual):
		return ""
	return str(_aviso_atual["s"])


# Textos na ordem em que vão aparecer: o da tela primeiro, depois a fila por prioridade.
func avisos_na_ordem() -> Array:
	var ordem: Array = []
	if _aviso_atual != null and banners.has(_aviso_atual):
		ordem.append(str(_aviso_atual["s"]))
	for b in _fila_avisos():
		ordem.append(str(b["s"]))
	return ordem


func _cfg_avisos() -> Dictionary:
	if not _avisos_cfg.is_empty():
		return _avisos_cfg
	var f := FileAccess.open("res://data/avisos.json", FileAccess.READ)
	if f != null:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			_avisos_cfg = d
	if _avisos_cfg.is_empty():
		# sem o arquivo a fila continua de um por vez, só sem prioridade especial
		_avisos_cfg = {"categorias": {"comum": {"prioridade": 10, "duracao_s": 0.0, "espera_maxima_s": 0.0}}}
	return _avisos_cfg


# Categoria do aviso pelo texto: texto exato ganha; senão, a de maior prioridade
# cujo trecho esteja no texto ou cujo regex case o texto inteiro.
func _categoria_aviso(s: String) -> Dictionary:
	var cats: Dictionary = _cfg_avisos().get("categorias", {})
	var alto := s.to_upper()
	var melhor: Dictionary = cats.get("comum", {"prioridade": 10})
	for nome in cats:
		var cat: Dictionary = cats[nome]
		for texto in cat.get("textos", []):
			if alto == str(texto).to_upper():
				return cat
		var casou := false
		for trecho in cat.get("trechos", []):
			if str(trecho) != "" and alto.contains(str(trecho).to_upper()):
				casou = true
				break
		if not casou and cat.has("regex"):
			if not _avisos_regex.has(nome):
				var re := RegEx.new()
				re.compile(str(cat["regex"]))
				_avisos_regex[nome] = re
			casou = _avisos_regex[nome].search(alto) != null
		if casou and int(cat.get("prioridade", 0)) > int(melhor.get("prioridade", 0)):
			melhor = cat
	return melhor


# Avisos esperando, na ordem de exibição: prioridade maior primeiro, chegada desempata.
func _fila_avisos() -> Array:
	var fila: Array = []
	for b in banners:
		if b != _aviso_atual:
			fila.append(b)
	fila.sort_custom(func(a, b): return a["prio"] > b["prio"] or (a["prio"] == b["prio"] and a["seq"] < b["seq"]))
	return fila


func _promover_aviso() -> void:
	var fila := _fila_avisos()
	_aviso_atual = fila[0] if not fila.is_empty() else null
	if _aviso_atual != null:
		_aviso_atual["espera"] = 0.0


# Teto da fila: passando do máximo, cai o esperando de menor prioridade (o mais
# velho entre os iguais). Fim de round e de partida nunca caem por teto.
func _podar_fila_avisos() -> void:
	var cfg := _cfg_avisos()
	var maximo := int(cfg.get("maximo_na_fila", 8))
	var limiar := int(cfg.get("limiar_preempcao", 90))
	while banners.size() - (1 if _aviso_atual != null and banners.has(_aviso_atual) else 0) > maximo:
		var pior = null
		for b in banners:
			if b == _aviso_atual or int(b["prio"]) >= limiar:
				continue
			if pior == null or b["prio"] < pior["prio"] or (b["prio"] == pior["prio"] and b["seq"] < pior["seq"]):
				pior = b
		if pior == null:
			return
		banners.erase(pior)


func update(dt: float) -> void:
	if shake_mul <= 0.0:
		kick_v = Vector2.ZERO
		shake = 0.0
		fase_tremor = 0.0
	elif shake > 0.0:
		fase_tremor += dt
		if fase_tremor >= DURACAO_TREMOR:
			shake = 0.0
			fase_tremor = 0.0
	if slow_t > 0.0:
		slow_t -= dt
		if slow_t <= 0.0:
			slow_k = 1.0
	kick_v *= exp(-24.0 * dt)
	if zoom_t > 0.0:
		zoom_t -= dt
	else:
		zoom_target = 1.0
	zoom = lerpf(zoom, zoom_target, minf(1.0, dt * (14.0 if zoom_target > zoom else 6.0)))
	for e in vfx3d_fila:
		e["atraso"] -= dt
	for ativo in _atlas_ativos:
		ativo["t"] += dt
	_atlas_ativos = _atlas_ativos.filter(func(ativo): return float(ativo["t"]) < float(ativo["vida"]))
	# fila de avisos centrais: só o atual anda no tempo; quem espera envelhece na
	# fila e some se passar da espera máxima da categoria (data/avisos.json)
	if _aviso_atual != null and not banners.has(_aviso_atual):
		_aviso_atual = null   # alguém limpou banners por fora (ferramentas de print)
	var vivos: Array = []
	for b in banners:
		if b == _aviso_atual:
			vivos.append(b)
			continue
		b["espera"] = float(b.get("espera", 0.0)) + dt
		if float(b.get("espera_max", 0.0)) <= 0.0 or b["espera"] <= float(b["espera_max"]):
			vivos.append(b)
	banners = vivos
	if _aviso_atual != null:
		_aviso_atual["t"] += dt
		if _aviso_atual["t"] >= _aviso_atual["life"]:
			banners.erase(_aviso_atual)
			_aviso_atual = null
	if _aviso_atual == null:
		_promover_aviso()
	for item in pontos_hud:
		item["t"] = float(item["t"]) + dt
	pontos_hud = pontos_hud.filter(func(item): return float(item["t"]) < float(item["life"]))
	_passo_partes(dt)
	for r in rings:
		r["t"] += dt
	rings = rings.filter(func(r): return r["t"] < r["life"])
	for L in lights:
		L["t"] += dt
	lights = lights.filter(func(L): return L["t"] < L["life"])
	for s in slashes:
		s["t"] += dt
	slashes = slashes.filter(func(s): return s["t"] < s["life"])
	flash_col.a = maxf(0.0, flash_col.a - dt * 2.5)
	for sp in sprs:
		sp["t"] += dt
		sp["rot"] += sp["spin"] * dt
	sprs = sprs.filter(func(sp): return sp["t"] < sp["life"])
	for a in anims:
		a["t"] += dt
		var f = a["follow"]
		if f != null and is_instance_valid(f) and a["t"] >= 0.0:
			a["x"] = f.x + a["dx"]
			a["y"] = f.y + a["dy"]
	anims = anims.filter(func(a): return a["t"] < a["life"])
	for g in ghosts:
		g["t"] += dt
	ghosts = ghosts.filter(func(g): return g["t"] < g["life"])
	for tr in tracers:
		tr["t"] += dt
	tracers = tracers.filter(func(tr): return tr["t"] < tr["life"])
	for ra in rastros:
		ra["t"] += dt
	rastros = rastros.filter(func(ra): return ra["t"] < ra["life"])


func draw_under(ci: CanvasItem) -> void:
	# clarões no chão: 3 elipses em degraus (sem degradê suave, combina com o pixel art)
	for L in (lights if not render3d else []):   # no 3D cada golpe já tem o clarão dele
		var k: float = 1.0 - L["t"] / L["life"]
		var c: Color = L["col"]
		ci.draw_set_transform(Vector2(L["x"], L["y"]), 0.0, Vector2(1.0, 0.55))
		for i in range(3):
			var rr: float = L["r"] * (1.0 - i * 0.3) * (0.7 + 0.3 * k)
			ci.draw_circle(Vector2.ZERO, rr, Color(c.r, c.g, c.b, 0.12 * k * (i + 1)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_sprs(ci, true)
	_draw_anims(ci, true)
	for r in rings:
		var p: float = r["t"] / r["life"]
		var c: Color = r["col"]
		c.a = (1.0 - p) * 0.9
		ci.draw_set_transform(Vector2(r["x"], r["y"]), 0.0, Vector2(1.0, 0.6))
		ci.draw_arc(Vector2.ZERO, r["r"] * (0.2 + 0.8 * sqrt(p)), 0.0, TAU, 40, c, r["w"] * (1.0 - p) + 1.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for g in ghosts:
		var al: float = (1.0 - g["t"] / g["life"]) * 0.45
		var col: Color = g["col"]
		var sz: Vector2 = g["sz"]
		ci.draw_set_transform(Vector2(g["x"], 0.0), 0.0, Vector2(-1.0 if g["flip"] else 1.0, 1.0))
		ci.draw_texture_rect(g["tex"], Rect2(-sz.x * 0.5, g["foot"] - sz.y, sz.x, sz.y), false, Color(col.r, col.g, col.b, al))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for ra in rastros:
		var k: float = 1.0 - ra["t"] / ra["life"]
		var c: Color = ra["col"]
		var d := Vector2(cos(ra["a"]), sin(ra["a"]))
		var pp := Vector2(-d.y, d.x)
		var centro := Vector2(ra["x"], ra["y"] + 12.0)
		var larg: float = ra["larg"] * (0.55 + 0.45 * k)
		ci.draw_colored_polygon(PackedVector2Array([
			centro + d * larg, centro + pp * larg * 0.34,
			centro - d * larg * 1.5, centro - pp * larg * 0.34]),
			Color(c.r, c.g, c.b, 0.34 * k))
		ci.draw_line(centro - d * larg * 1.5, centro + d * larg,
			Color(1, 1, 1, 0.30 * k), 2.0, true)


# Disco branco de borda lisa, pintado uma vez. Com ele as faíscas vão todas juntas para a placa de vídeo;
# um draw_circle para cada uma mandava 3 desenhos por faísca.
const DISCO_LADO := 64
static var _disco_tex: ImageTexture

static func _textura_disco() -> Texture2D:
	if _disco_tex == null:
		var img := Image.create_empty(DISCO_LADO, DISCO_LADO, false, Image.FORMAT_RGBA8)
		var meio := DISCO_LADO * 0.5
		for y in range(DISCO_LADO):
			for x in range(DISCO_LADO):
				var d := Vector2(x + 0.5 - meio, y + 0.5 - meio).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(meio - 0.5 - d, 0.0, 1.0)))
		_disco_tex = ImageTexture.create_from_image(img)
	return _disco_tex


static func _disco(ci: CanvasItem, tex: Texture2D, meio: Vector2, raio: float, cor: Color) -> void:
	raio *= DISCO_LADO / (DISCO_LADO - 2.0)   # a imagem tem 1 pixel de folga em volta do disco
	ci.draw_texture_rect(tex, Rect2(meio.x - raio, meio.y - raio, raio * 2.0, raio * 2.0), false, cor)


func draw_over(ci: CanvasItem) -> void:
	for tr in tracers:
		var k: float = 1.0 - tr["t"] / tr["life"]
		var c: Color = tr["col"]
		var pts := PackedVector2Array()
		for pt in tr["pts"]:
			pts.append(Vector2(pt.x, pt.y - 10.0))
		ci.draw_polyline(pts, Color(c.r, c.g, c.b, 0.75 * k), tr["larg"], true)
		ci.draw_polyline(pts, Color(1, 1, 1, 0.85 * k), maxf(1.0, tr["larg"] * 0.45), true)
	_draw_sprs(ci, false)
	_draw_anims(ci, false)
	for s in slashes:
		var p: float = s["t"] / s["life"]
		var c: Color = s["col"]
		var head: float = minf(1.0, p * 2.5)
		var a0: float = s["a"] - s["arc"] * 0.5
		var a1: float = a0 + s["arc"] * head
		var tail: float = a0 + s["arc"] * maxf(0.0, p * 1.4 - 0.2)
		var center := Vector2(s["x"], s["y"])
		c.a = (1.0 - p) * 0.95
		ci.draw_arc(center, s["r"], tail, a1, 20, c, 11.0 * (1.0 - p) + 2.0)
		var w := Color(1, 1, 1, c.a)
		ci.draw_arc(center, s["r"] * 0.92, tail, a1, 20, w, 4.0 * (1.0 - p) + 1.0)
	_desenhar_partes(ci)


func limpar_partes() -> void:
	parts.clear()
	if faiscas != null:
		faiscas.limpar()


func _passo_partes(dt: float) -> void:
	if faiscas != null:
		faiscas.passo(dt)
		return
	for p in parts:
		p["t"] += dt
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
		p["vy"] += p["grav"] * dt
		p["vx"] *= pow(0.12, dt)
		p["vy"] *= pow(0.12, dt) if p["grav"] == 0.0 else 1.0
	parts = parts.filter(func(p): return p["t"] < p["life"])


func _desenhar_partes(ci: CanvasItem) -> void:
	var bola := _textura_disco()
	if faiscas != null:
		faiscas.desenhar(ci.get_canvas_item(), bola.get_rid())
		return
	for p in parts:
		var k: float = 1.0 - p["t"] / p["life"]
		var c: Color = p["col"]
		c.a = k
		if p.get("streak", false):
			var v := Vector2(p["vx"], p["vy"]) * 0.03
			ci.draw_line(Vector2(p["x"], p["y"]) - v, Vector2(p["x"], p["y"]), c, 2.0)
		else:
			# esfera de energia: glow translúcido, corpo colorido e núcleo claro
			var rr: float = maxf(1.2, float(p["size"]) * (0.45 + 0.55 * k))
			var meio := Vector2(p["x"], p["y"])
			_disco(ci, bola, meio, rr * 2.0, Color(c.r, c.g, c.b, c.a * 0.16))
			_disco(ci, bola, meio, rr, c)
			_disco(ci, bola, meio - Vector2(rr * 0.25, rr * 0.3), rr * 0.42, Color(1, 1, 1, c.a * 0.9))


# Aviso em uma linha pequena no topo, abaixo do relógio: fundo escuro que some nas pontas e dois fios na cor
# do aviso. Entra descendo de leve, sem crescer, para não tampar a luta.
func _desenhar_aviso(ci: CanvasItem, b: Dictionary) -> void:
	var tela: Dictionary = _cfg_avisos().get("na_tela", {})
	var sz := int(tela.get("tamanho_destaque" if int(b["prio"]) >= int(tela.get("prioridade_destaque", 85)) else "tamanho", 16))
	var restante: float = float(b["life"]) - float(b["t"])
	var a := clampf(minf(float(b["t"]) / 0.12, restante / 0.25), 0.0, 1.0)
	var texto := IDIOMA.t(b["s"])
	var f: Font = UI.title_font()
	var larg := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if larg > 640.0:
		sz = int(sz * 640.0 / larg)
		larg = 640.0
	var meio := float(tela.get("y_runas" if str(ci.get("mode")) == "runas" else "y", 62)) - 5.0 * (1.0 - a)
	var c := Color(b["col"], a)
	var alt := sz * 0.5 + 5.0
	var ponta := larg * 0.5 + 46.0
	_fita(ci, meio - alt, meio + alt, ponta, Color(0.02, 0.03, 0.06, 0.74 * a))
	_fita(ci, meio - alt - 1.0, meio - alt, ponta, Color(c, 0.75 * a))
	_fita(ci, meio + alt, meio + alt + 1.0, ponta, Color(c, 0.75 * a))
	var pos := Vector2(0.0, meio + sz * 0.36)
	ci.draw_string_outline(f, pos, texto, HORIZONTAL_ALIGNMENT_CENTER, 960.0, sz, 3, Color(0, 0, 0, 0.7 * a))
	ci.draw_string(f, pos, texto, HORIZONTAL_ALIGNMENT_CENTER, 960.0, sz, c)


# faixa centrada na tela que vai de cheia no meio a transparente nas pontas
func _fita(ci: CanvasItem, y0: float, y1: float, meia: float, cor: Color) -> void:
	var some := Color(cor, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2(480.0 - meia, y0), Vector2(480, y0), Vector2(480, y1), Vector2(480.0 - meia, y1)]), PackedColorArray([some, cor, cor, some]))
	ci.draw_polygon(PackedVector2Array([Vector2(480, y0), Vector2(480.0 + meia, y0), Vector2(480.0 + meia, y1), Vector2(480, y1)]), PackedColorArray([cor, some, some, cor]))


func draw_banners(ci: CanvasItem) -> void:
	var f := ThemeDB.fallback_font
	# um aviso por vez: só o atual da fila é desenhado, o resto espera
	for b in ([_aviso_atual] if _aviso_atual != null and banners.has(_aviso_atual) else []):
		_desenhar_aviso(ci, b)
	# fila compacta de pontos acima das skills: o mais novo embaixo, os antigos sobem
	var pcfg := _cfg_pontos_hud()
	var fade := maxf(0.01, float(pcfg.get("fade_s", 0.5)))
	for i in range(pontos_hud.size()):
		var item: Dictionary = pontos_hud[i]
		var idade: float = float(item["t"])
		var restante: float = float(item["life"]) - idade
		var alpha := clampf(minf(idade / 0.12, restante / fade), 0.0, 1.0)
		var linha := pontos_hud.size() - 1 - i
		var y := float(pcfg.get("y_base", 498)) - float(linha) * float(pcfg.get("espacamento", 18)) \
			- float(pcfg.get("subida_px", 10)) * clampf(idade / float(item["life"]), 0.0, 1.0)
		var cor: Color = item["col"]
		cor.a = alpha
		var texto_p := IDIOMA.t(str(item["s"]))
		var larg := 360.0
		var pos_p := Vector2(float(pcfg.get("x_centro", 480)) - larg * 0.5, y)
		ci.draw_string_outline(f, pos_p, texto_p, HORIZONTAL_ALIGNMENT_CENTER, larg,
			int(pcfg.get("tamanho", 15)), 4, Color(0, 0, 0, 0.85 * alpha))
		ci.draw_string(f, pos_p, texto_p, HORIZONTAL_ALIGNMENT_CENTER, larg,
			int(pcfg.get("tamanho", 15)), cor)
