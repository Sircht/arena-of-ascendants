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
	if SVG.has(nome):
		var lado := px * 16.0
		var tex := textura_svg(nome, cor, int(lado * 2.0))
		if tex != null:
			ctl.draw_texture_rect(tex, Rect2(pos, Vector2(lado, lado)), false)
			return
	desenhar_pixel(ctl, nome, pos, px, cor)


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
