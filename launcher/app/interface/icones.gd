# Ícones em pixel art desenhados a partir de texto (16x16): "#" = pixel aceso, "+" = meio-tom.
# Para criar um ícone novo: copie um bloco, desenhe com # e use o nome no menu_lateral do launcher.json.
extends RefCounted

const ICONES := {
	"casa": [
		"................",
		".......##.......",
		"......####......",
		".....##..##.....",
		"....##....##....",
		"...##......##...",
		"..##........##..",
		".####......####.",
		"...#........#...",
		"...#..####..#...",
		"...#..#++#..#...",
		"...#..#++#..#...",
		"...#..#++#..#...",
		"...##########...",
		"................",
		"................",
	],
	"pergaminho": [
		"................",
		"..###########...",
		".#+#.........#..",
		".#+#..#####..#..",
		"..##.........#..",
		"...#..######.#..",
		"...#.........#..",
		"...#..#####..#..",
		"...#.........#..",
		"...#..######.#..",
		"...#.........#..",
		"...#..####...##.",
		"...#........#+#.",
		"....##########..",
		"................",
		"................",
	],
	"bau": [
		"................",
		"................",
		"...##########...",
		"..#++++++++++#..",
		".#++++++++++++#.",
		".##############.",
		".#+++++##+++++#.",
		".#+++++##+++++#.",
		".######++######.",
		".#+++++##+++++#.",
		".#++++++++++++#.",
		".#++++++++++++#.",
		".##############.",
		"................",
		"................",
		"................",
	],
	"inseto": [
		"................",
		"....#......#....",
		".....#....#.....",
		"......####......",
		".....######.....",
		"..#..#++++#..#..",
		"...#.######.#...",
		".....#++++#.....",
		".####.####.####.",
		".....#++++#.....",
		"...#.#++++#.#...",
		"..#..######..#..",
		"......####......",
		"................",
		"................",
		"................",
	],
	"discord": [
		"................",
		"..##........##..",
		"..###......###..",
		"...##########...",
		"..############..",
		".##############.",
		".##############.",
		".##..######..##.",
		".##..######..##.",
		".##############.",
		".##############.",
		"..############..",
		"..###.####.###..",
		"...##......##...",
		"................",
		"................",
	],
	"pasta": [
		"................",
		"................",
		".#####..........",
		".#+++#######....",
		".#+++++++++#....",
		".############...",
		".#+++++++++++#..",
		".#++++++++++++#.",
		".#++++++++++++#.",
		".#++++++++++++#.",
		".#++++++++++++#.",
		".##############.",
		"................",
		"................",
		"................",
		"................",
	],
	"engrenagem": [
		"................",
		".......##.......",
		"...##..##..##...",
		"...##########...",
		"....###++###....",
		"...##+....+##...",
		".####+....+####.",
		".####+....+####.",
		"...##+....+##...",
		"....###++###....",
		"...##########...",
		"...##..##..##...",
		".......##.......",
		"................",
		"................",
		"................",
	],
	"globo": [
		"................",
		".....######.....",
		"...##.+##+.##...",
		"..#..+.##.+..#..",
		".#..+..##..+..#.",
		".##############.",
		".#..+..##..+..#.",
		".#..+..##..+..#.",
		".##############.",
		".#..+..##..+..#.",
		"..#..+.##.+..#..",
		"...##.+##+.##...",
		".....######.....",
		"................",
		"................",
		"................",
	],
	"espadas": [
		"................",
		".##..........##.",
		".###........###.",
		"..###......###..",
		"...###....###...",
		"....###..###....",
		".....######.....",
		"......####......",
		".....######.....",
		"....###..###....",
		"..#.##....##.#..",
		"..###......###..",
		"...##......##...",
		"..#..#....#..#..",
		"................",
		"................",
	],
}


## Desenha o ícone "nome" em ctl, a partir de pos, com cada pixel de tamanho px.
# Barra lateral: símbolos SVG limpos (traço simples 24x24). A cor entra ao
# desenhar: normal na cor da barra, ativo em dourado (decide o item_menu).
const SVG := {
	"casa": "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='#COR' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'><path d='M4 11 L12 4 L20 11'/><path d='M6.5 9.5 V20 H17.5 V9.5'/><path d='M10 20 V14.5 H14 V20'/></svg>",
	"pergaminho": "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='#COR' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'><rect x='6' y='3.5' width='12' height='17' rx='2'/><path d='M9.5 8.5 H14.5'/><path d='M9.5 12 H14.5'/><path d='M9.5 15.5 H13'/></svg>",
	"bau": "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='#COR' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'><path d='M12 3.5 V14.5'/><path d='M7 10 L12 15 L17 10'/><path d='M4.5 17.5 V20.5 H19.5 V17.5'/></svg>",
	"inseto": "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='#COR' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'><ellipse cx='12' cy='13.5' rx='4.8' ry='6'/><path d='M12 7.5 V19.5'/><path d='M9.5 5.5 C10 4 11 3.5 12 3.5 C13 3.5 14 4 14.5 5.5'/><path d='M7.5 10 L4 8'/><path d='M7.2 14 H3.8'/><path d='M7.8 17.5 L4.5 19.5'/><path d='M16.5 10 L20 8'/><path d='M16.8 14 H20.2'/><path d='M16.2 17.5 L19.5 19.5'/></svg>",
	"pasta": "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='#COR' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'><path d='M3.5 19.5 V6.5 H9 L11 9.5 H20.5 V19.5 Z'/></svg>",
	"engrenagem": "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='#COR' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'><circle cx='12' cy='12' r='3.4'/><path d='M12 3 V6'/><path d='M12 18 V21'/><path d='M3 12 H6'/><path d='M18 12 H21'/><path d='M5.6 5.6 L7.8 7.8'/><path d='M16.2 16.2 L18.4 18.4'/><path d='M18.4 5.6 L16.2 7.8'/><path d='M7.8 16.2 L5.6 18.4'/></svg>",
	"discord": "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='#COR'><path d='M4.5 4 L8 6 L12 6.8 L16 6 L19.5 4 L20.5 15 L17 19.5 L15.5 17 L12 17.8 L8.5 17 L7 19.5 L3.5 15 Z'/></svg>",
}


static func textura_svg(nome: String, cor: Color, tamanho := 52) -> Texture2D:
	if not SVG.has(nome):
		return null
	var hex := "#%02x%02x%02x" % [int(cor.r * 255.0), int(cor.g * 255.0), int(cor.b * 255.0)]
	var img := Image.new()
	if img.load_svg_from_string(SVG[nome].replace("#COR", hex), float(tamanho) / 24.0) != OK:
		return null
	return ImageTexture.create_from_image(img)


static func desenhar(ctl: CanvasItem, nome: String, pos: Vector2, px: float, cor: Color) -> void:
	if SVG.has(nome) or nome == "discord":
		_desenhar_forma(ctl, nome, pos, px * 16.0, cor)
		return
		if false:
			pass
			return
	desenhar_pixel(ctl, nome, pos, px, cor)


static func _desenhar_forma(ctl: CanvasItem, nome: String, pos: Vector2, lado: float, cor: Color) -> void:
	var e := lado / 24.0
	var w := maxf(1.6, lado * 0.08)
	var p := func(x: float, y: float) -> Vector2: return pos + Vector2(x, y) * e
	var l := func(a: Vector2, b: Vector2) -> void: ctl.draw_line(p.call(a.x, a.y), p.call(b.x, b.y), cor, w, true)
	match nome:
		"casa":
			l.call(Vector2(4, 11), Vector2(12, 4)); l.call(Vector2(12, 4), Vector2(20, 11))
			l.call(Vector2(6.5, 9.5), Vector2(6.5, 20)); l.call(Vector2(6.5, 20), Vector2(17.5, 20)); l.call(Vector2(17.5, 20), Vector2(17.5, 9.5))
			l.call(Vector2(10, 20), Vector2(10, 14.5)); l.call(Vector2(10, 14.5), Vector2(14, 14.5)); l.call(Vector2(14, 14.5), Vector2(14, 20))
		"pergaminho":
			ctl.draw_rect(Rect2(p.call(6, 3.5), Vector2(12, 17) * e), cor, false, w)
			l.call(Vector2(9.5, 8.5), Vector2(14.5, 8.5)); l.call(Vector2(9.5, 12), Vector2(14.5, 12)); l.call(Vector2(9.5, 15.5), Vector2(13, 15.5))
		"bau":
			l.call(Vector2(12, 3.5), Vector2(12, 14.5)); l.call(Vector2(7, 10), Vector2(12, 15)); l.call(Vector2(12, 15), Vector2(17, 10))
			l.call(Vector2(4.5, 17.5), Vector2(4.5, 20.5)); l.call(Vector2(4.5, 20.5), Vector2(19.5, 20.5)); l.call(Vector2(19.5, 20.5), Vector2(19.5, 17.5))
		"inseto":
			ctl.draw_arc(p.call(12, 14), 5.4 * e, 0, TAU, 40, cor, w * 1.15, true)
			ctl.draw_arc(p.call(12, 7.2), 2.4 * e, PI, TAU, 24, cor, w * 1.15, true)
			l.call(Vector2(7.6, 11), Vector2(16.4, 11))
			l.call(Vector2(12, 8.3), Vector2(12, 18.7)); l.call(Vector2(9.5, 6), Vector2(12, 3.8)); l.call(Vector2(12, 3.8), Vector2(14.5, 6))
			l.call(Vector2(7.3, 10.5), Vector2(4, 8.5)); l.call(Vector2(6.9, 14), Vector2(3.8, 14)); l.call(Vector2(7.6, 17.3), Vector2(4.5, 19.5))
			l.call(Vector2(16.7, 10.5), Vector2(20, 8.5)); l.call(Vector2(17.1, 14), Vector2(20.2, 14)); l.call(Vector2(16.4, 17.3), Vector2(19.5, 19.5))
		"pasta":
			l.call(Vector2(3.5, 19.5), Vector2(3.5, 6.5)); l.call(Vector2(3.5, 6.5), Vector2(9, 6.5)); l.call(Vector2(9, 6.5), Vector2(11, 9.5))
			l.call(Vector2(11, 9.5), Vector2(20.5, 9.5)); l.call(Vector2(20.5, 9.5), Vector2(20.5, 19.5)); l.call(Vector2(20.5, 19.5), Vector2(3.5, 19.5))
		"discord":
			var contorno := [p.call(5.2, 4.6), p.call(7.8, 6.2), p.call(12, 6.9), p.call(16.2, 6.2), p.call(18.8, 4.6), p.call(20.6, 7.5), p.call(21.4, 13.5), p.call(19.8, 18.6), p.call(16.8, 19.6), p.call(15.6, 17.4), p.call(12, 18.1), p.call(8.4, 17.4), p.call(7.2, 19.6), p.call(4.2, 18.6), p.call(2.6, 13.5), p.call(3.4, 7.5)]
			ctl.draw_colored_polygon(PackedVector2Array(contorno), cor)
			ctl.draw_circle(p.call(8.8,12.5), 1.5*e, Color(0.05, 0.06, 0.1))
			ctl.draw_circle(p.call(15.2,12.5), 1.5*e, Color(0.05, 0.06, 0.1))
			ctl.draw_arc(p.call(12,14.2), 3.0*e, PI*0.15, PI*0.85, 24, Color(0.05, 0.06, 0.1), w, true)
		"engrenagem":
			ctl.draw_arc(p.call(12, 12), 3.9 * e, 0, TAU, 32, cor, w, true)
			for i in 8:
				var a := TAU * float(i) / 8.0
				l.call(Vector2(12, 12) + Vector2(cos(a), sin(a)) * 6.9, Vector2(12, 12) + Vector2(cos(a), sin(a)) * 10.3)


static func desenhar_pixel(ctl: CanvasItem, nome: String, pos: Vector2, px: float, cor: Color) -> void:
	var linhas: Array = ICONES.get(nome, ICONES["globo"])
	var meio := Color(cor, cor.a * 0.35)
	for y in linhas.size():
		var l: String = linhas[y]
		for x in l.length():
			var c := l[x]
			if c == "#":
				ctl.draw_rect(Rect2(pos + Vector2(x, y) * px, Vector2(px, px)), cor)
			elif c == "+":
				ctl.draw_rect(Rect2(pos + Vector2(x, y) * px, Vector2(px, px)), meio)
