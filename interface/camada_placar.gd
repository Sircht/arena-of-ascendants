extends "res://interface/camada_hud.gd"
# PLACAR DO TOPO num desenho próprio, refeito só quando algo nele muda: pontos, relógio, vida dos retratos, runas.
# O desenho é o de sempre (interface/hud_runas.gd e interface/ui_board.gd). chave() junta tudo o que aparece nele;
# o que ela esquecer ainda chega à tela em REFAZ_SEMPRE_S. Coisa nova no placar que se mexe entra em chave().

const REFAZ_SEMPRE_S := 0.25
const BOARD := preload("res://interface/ui_board.gd")
const REGRA_RUNAS := preload("res://nucleo/modo_runas.gd")

var refeitos := 0        # quantas vezes desenhou: teste_camada_hud.gd
var _chave: Array = []

var ORDER: Array:
	get: return jogo.ORDER
var pontos_time: Array:
	get: return jogo.pontos_time
var scr_off: Vector2:
	get: return jogo.scr_off
var zone_manager:
	get: return jogo.zone_manager
var rodada: int:
	get: return jogo.rodada
var rodada_t: float:
	get: return jogo.rodada_t
var zone_anim: float:
	get: return jogo.zone_anim
var evento: Dictionary:
	get: return jogo.evento
var crown:
	get: return jogo.crown
var ffa_duplas: bool:
	get: return jogo.ffa_duplas
var meta_pontos_partida: int:
	get: return jogo.meta_pontos_partida


func mostrar(base_da_tela: Transform2D) -> void:
	transform = base_da_tela
	var agora := Time.get_ticks_usec() / 1000.0
	var passou := agora - _refeito_ms
	if visible and passou < REFAZ_S * 1000.0:
		return
	var nova := chave()
	if visible and nova == _chave and passou < REFAZ_SEMPRE_S * 1000.0:
		return
	_chave = nova
	_refeito_ms = agora
	visible = true
	queue_redraw()


func _draw() -> void:
	if jogo == null or jogo.P.is_empty():
		return
	refeitos += 1
	var medida := MEDIDOR.agora()
	if jogo.mode == "runas":
		HUD_RUNAS.desenhar(self)
	else:
		BOARD.top_ffa(self)
	MEDIDOR.somar(MEDIDOR.INTERFACE, medida)


# vida em quartos de ponto de tela: mudança menor que isso não aparece
static func _px(parte: float, total: float, tamanho: float) -> int:
	return int(clampf(parte / maxf(1.0, total), 0.0, 1.0) * tamanho * 4.0)


func chave() -> Array:
	return _chave_runas() if jogo.mode == "runas" else _chave_ffa()


func _chave_runas() -> Array:
	if jogo.runas.is_empty() or jogo.pontos_time.size() < 2:
		return []
	var eu = jogo.P[0]
	var resta: float = jogo.runas["ciclo_t"]
	var c: Array = [jogo.visao_time(), jogo.visao_quem(), jogo.pontos_time[0], jogo.pontos_time[1], int(ceil(resta)), jogo.state,
		jogo.scr_off.x, jogo.adm_fantasma]
	if resta <= REGRA_RUNAS.n("aviso_ciclo_s", 15.0) + 1.0:
		c.append(int(jogo.gtime * 3.0) % 2)   # relógio piscando no fim do ciclo
	for r in jogo.runas["lista"]:
		c.append(r["dono"])
		if r["quem"] != null:
			c.append_array([r["quem"].team, r["t"]])
	for m in jogo.P:
		if m.team == jogo.visao_time() or m == eu:
			c.append(int(ceil(m.respawn)) if m.hp <= 0.0 else -1 - _px(m.hp, m.maxhp, HUD_RUNAS.ALIADOS.size.y))
	if eu.hp > 0.0:
		var base: int = REGRA_RUNAS.base_em(jogo, eu.x, eu.y)
		c.append_array([base, eu.hp < eu.maxhp - 1.0])
		if base >= 0 and base != eu.team:
			c.append(jogo.gtime)   # aviso de base inimiga pulsa
	if HUD_RUNAS.mexendo(jogo):
		c.append(Time.get_ticks_msec())
	return c


func _chave_ffa() -> Array:
	var c: Array = [maxi(0, int(ceil(jogo.zone_manager.tempo_maximo_round - jogo.rodada_t))), jogo.rodada, jogo.meta_pontos_partida,
		jogo.crown, jogo.evento.get("nome", ""), jogo.P[0]]
	c.append_array(jogo.pontos_time)
	for m in jogo.P:
		c.append_array([m.pts, m.rwins, m.kills, _px(m.hp, m.maxhp, 72.0), _px(m.ghost_hp, m.maxhp, 72.0), _px(m.escudo, m.maxhp, 72.0), m.hp > 0.0])
	if jogo.crown != null:
		c.append(int(sin(Time.get_ticks_msec() / 260.0) * 6.0))   # a coroa balança: ui_cards.gd, crown_mark
	if jogo.zone_anim > 0.0 and jogo.zone_anim < 1.0:
		c.append(int(jogo.gtime * 2.0) % 2)
	if not jogo.times_em_matchpoint().is_empty():
		c.append(jogo.gtime)   # moldura dourada pulsando
	return c


func ffa_lados() -> Array: return jogo.ffa_lados()
func ffa_alive() -> Array: return jogo.ffa_alive()
func ffa_pts(m) -> int: return jogo.ffa_pts(m)
func em_matchpoint(time: int) -> bool: return jogo.em_matchpoint(time)
func matchpoint_texto() -> String: return jogo.matchpoint_texto()
func placar_pontos_texto() -> String: return jogo.placar_pontos_texto()
func get_tex(classe: String, pose: String) -> Texture2D: return jogo.get_tex(classe, pose)
func is_ally(m) -> bool: return jogo.is_ally(m)
