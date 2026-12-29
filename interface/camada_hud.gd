extends Node2D
# PAINEL FIXO DA LUTA: barra de skills e minimapa num desenho próprio, refeito no máximo a cada REFAZ_S.
#
# O resto da interface (vida, mira, avisos, números) acompanha os bonecos e precisa sair em todo quadro. Estes
# dois ficam parados na tela, e refazê-los sempre custava mais que todas as barras de vida juntas.
#
# O desenho é o mesmo de sempre (interface/ui.gd e interface/minimapa.gd): as funções recebem esta camada no
# lugar do jogo, por isso ela repassa daqui para baixo o que elas leem dele. Função nova nesses dois arquivos que
# precise de outro dado do jogo ganha uma linha aqui; ferramentas/testes/teste_camada_hud.gd acusa a falta.
# Quem decide quando a camada vale é main.gd, _painel_na_camada().

const REFAZ_S := 0.024   # 60 FPS ou mais: um quadro sim, um não
const UI := preload("res://interface/ui.gd")
const HUD_RUNAS := preload("res://interface/hud_runas.gd")
const MINIMAPA := preload("res://interface/minimapa.gd")
const MEDIDOR := preload("res://nucleo/medidor_quadro.gd")

var jogo
var _refeito_ms := -1.0e9

var P: Array:
	get: return jogo.P
var proj: Array:
	get: return jogo.proj
var CLS: Dictionary:
	get: return jogo.CLS
var BAL: Dictionary:
	get: return jogo.BAL
var SK: Dictionary:
	get: return jogo.SK
var CARD_FAM:
	get: return jogo.CARD_FAM
var settings: Dictionary:
	get: return jogo.settings
var gtime: float:
	get: return jogo.gtime
var state: String:
	get: return jogo.state
var mode: String:
	get: return jogo.mode
var runas: Dictionary:
	get: return jogo.runas
var buffs: Array:
	get: return jogo.buffs
var CENTER: Vector2:
	get: return jogo.CENTER
var HALF3D: Vector2:
	get: return jogo.HALF3D
var minimapa_tex: Texture2D:
	get: return jogo.minimapa_tex
var adm_fantasma: bool:
	get: return jogo.adm_fantasma
var pause_open: bool:
	get: return jogo.pause_open
var sfx:
	get: return jogo.sfx


## Mostra a camada neste quadro, no lugar certo da tela, e refaz o desenho se já passou a hora.
func mostrar(base_da_tela: Transform2D) -> void:
	transform = base_da_tela
	var agora := Time.get_ticks_usec() / 1000.0
	if not visible or agora - _refeito_ms >= REFAZ_S * 1000.0:
		_refeito_ms = agora
		visible = true
		queue_redraw()


func _draw() -> void:
	if jogo == null or jogo.P.is_empty():
		return
	var medida := MEDIDOR.agora()
	UI.hud(self)
	MINIMAPA.desenhar(self)
	MEDIDOR.somar(MEDIDOR.INTERFACE, medida)


## A camada já fica encaixada na tela: aqui não há câmera para desfazer.
func tela_base() -> Transform2D:
	return Transform2D.IDENTITY


func modv(m, k: String) -> float: return jogo.modv(m, k)
func sk(m, k: String) -> Dictionary: return jogo.sk(m, k)
func gv(k: String, padrao: float) -> float: return jogo.gv(k, padrao)
func card_by_id(id: String) -> Dictionary: return jogo.card_by_id(id)
func charges(m, k: String) -> int: return jogo.charges(m, k)
func max_charges(m, k: String) -> int: return jogo.max_charges(m, k)
func ult_ready(m) -> bool: return jogo.ult_ready(m)
func respawn_cargas(m) -> int: return jogo.respawn_cargas(m)
func respawn_time(m = null) -> float: return jogo.respawn_time(m)
func ui_tex(caminho: String) -> Texture2D: return jogo.ui_tex(caminho)
func visao_quem(): return jogo.visao_quem()
func visao_time() -> int: return jogo.visao_time()
func seen_by(time: int, o) -> bool: return jogo.seen_by(time, o)
func team_col(m) -> Color: return jogo.team_col(m)
func zona_centro_px() -> Vector2: return jogo.zona_centro_px()
func zona_raio_px() -> float: return jogo.zona_raio_px()
