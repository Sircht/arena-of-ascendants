extends RefCounted
## Overlay do console admin (crase). So desenhado quando o main confirma
## cargo + login online + modo_admin ligado; sem cargo, nada aparece.
const UI := preload("res://interface/ui.gd")

## Tecla crase (bind principal) em qualquer layout. No ABNT2 ela NAO e a tecla
## fisica QUOTELEFT (essa e o apostrofo no canto): e a dead key a direita do P,
## posicao fisica BRACKETLEFT. Sem Shift sai o acento agudo (180) e com Shift
## sai a crase (96); como dead key, Windows/Godot pode entregar unicode 0 e
## keycode 0/180 em vez de 96 -- por isso o teste antigo (so QUOTELEFT/96)
## nao abria nada no ABNT2. A posicao fisica so vale se nao for um colchete
## de verdade (unicode 91/123), para nao roubar o colchete de layout US. Sem F1.
static func eh_tecla_crase(k: InputEventKey) -> bool:
	if k == null or not k.pressed or k.echo:
		return false
	var kc := int(k.keycode) & 0x3FFFFF
	var fis := int(k.physical_keycode) & 0x3FFFFF
	var rot := int(k.key_label) & 0x3FFFFF
	if kc == KEY_QUOTELEFT or fis == KEY_QUOTELEFT or rot == KEY_QUOTELEFT:
		return true
	if k.unicode == 96 or k.unicode == 180 or kc == 180 or rot == 180:
		return true
	if fis == KEY_BRACKETLEFT and k.unicode != 91 and k.unicode != 123:
		return k.unicode == 0 or kc == KEY_NONE or kc == 180 or rot == 96 or rot == 180
	return false

## Area clicavel do hint desenhado pelo main em (846, 590): fallback discreto,
## sem elemento novo na tela, para quem nao achar a tecla.
static func hint_rect() -> Rect2:
	return Rect2(840.0, 576.0, 124.0, 22.0)

static func desenhar(g) -> void:
	if not g.admin_console_aberto:
		return
	var larg := minf(980.0, g.tela.x - 48.0)
	var alt := minf(520.0, g.tela.y - 96.0)
	var caixa := Rect2((g.tela.x - larg) * 0.5, 36.0, larg, alt)
	g.draw_rect(caixa, Color(0.02, 0.03, 0.05, 0.94))
	g.draw_rect(caixa, Color(0.85, 0.68, 0.28, 0.9), false, 2.0)
	UI.text(g, "CONSOLE ADMIN  -  crase fecha  -  ajuda lista os comandos", caixa.position + Vector2(18, 30), 17, Color(0.95, 0.82, 0.45))
	var linhas: Array = g.admin_linhas
	var ini := maxi(0, linhas.size() - 22)
	var y := caixa.position.y + 62.0
	for i in range(ini, linhas.size()):
		UI.text(g, String(linhas[i]), Vector2(caixa.position.x + 18, y), 15, Color(0.88, 0.92, 0.96))
		y += 19.0
	var prompt_y := caixa.position.y + alt - 24.0
	g.draw_line(Vector2(caixa.position.x + 14, prompt_y - 22), Vector2(caixa.position.x + larg - 14, prompt_y - 22), Color(0.85, 0.68, 0.28, 0.55), 1.0)
	UI.text(g, "> " + g.admin_console_texto + "_", Vector2(caixa.position.x + 18, prompt_y), 17, Color(0.65, 1.0, 0.75))
