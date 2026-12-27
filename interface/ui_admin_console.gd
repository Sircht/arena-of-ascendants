extends RefCounted
## Overlay do console admin (crase), no hub e na partida. So desenhado quando o main confirma
## cargo + login online + modo_admin ligado; sem cargo, nada aparece.
const UI := preload("res://interface/ui.gd")
const COMP := preload("res://interface/hub/componentes.gd")

const LINHA := 19.0

## Lugar do console na base 960x600, no meio da tela. scr_size conta a sobra das telas mais largas.
static func caixa_rect(g) -> Rect2:
	var larg := minf(980.0, g.scr_size.x - 48.0)
	var alt := minf(520.0, g.scr_size.y - 96.0)
	return Rect2(480.0 - larg * 0.5, 36.0, larg, alt)

static func fechar_rect(g) -> Rect2:
	var c := caixa_rect(g)
	return Rect2(c.end.x - 40.0, c.position.y + 8.0, 30.0, 30.0)

static func desenhar(g) -> void:
	if not g.admin_console_aberto:
		return
	var caixa := caixa_rect(g)
	var larg := caixa.size.x
	var alt := caixa.size.y
	g.draw_rect(caixa, Color(0.02, 0.03, 0.05, 0.94))
	g.draw_rect(caixa, Color(0.85, 0.68, 0.28, 0.9), false, 2.0)
	UI.text(g, "CONSOLE ADMIN  -  crase fecha  -  ajuda lista os comandos", caixa.position + Vector2(18, 30), 17, Color(0.95, 0.82, 0.45))
	var linhas: Array = g.admin_linhas
	COMP.botao_icone(g, fechar_rect(g), "fechar", g.get_global_mouse_position())
	var ini := maxi(0, linhas.size() - int((alt - 116.0) / LINHA))
	var y := caixa.position.y + 62.0
	for i in range(ini, linhas.size()):
		UI.text(g, String(linhas[i]), Vector2(caixa.position.x + 18, y), 15, Color(0.88, 0.92, 0.96))
		y += LINHA
	var prompt_y := caixa.position.y + alt - 24.0
	g.draw_line(Vector2(caixa.position.x + 14, prompt_y - 22), Vector2(caixa.position.x + larg - 14, prompt_y - 22), Color(0.85, 0.68, 0.28, 0.55), 1.0)
	UI.text(g, "> " + g.admin_console_texto + "_", Vector2(caixa.position.x + 18, prompt_y), 17, Color(0.65, 1.0, 0.75))
