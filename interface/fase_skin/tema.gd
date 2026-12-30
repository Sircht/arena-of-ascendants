extends RefCounted
# TEMA da fase de skin: tokens de cor, medida e fonte num lugar só.
# Direção do Codex de 30/12/2026 (azul noite e ouro imperial, geometria
# chanfrada, losangos). Medidas em pixels do quadro de referência 1920x1080,
# quem desenha multiplica pela escala k da tela. Trocar a cara da fase é
# trocar número aqui, sem caçar cor espalhada pelos módulos.
#
# Fontes que o projeto já tem (assets/fontes): Barlow Condensed reta no
# título, na contagem e no nome da skin, Noto Sans no texto auxiliar.
# Nada de fonte inclinada, Christopher reprovou em 15/12/2026.

# ------------------------------------------------------------------ cores
const FUNDO := Color("050a13")            # atrás da splash
const ABISSAL := Color("050b18")
const NOITE := Color("091426")
const PAINEL := Color("101e35")
const PAINEL_HOVER := Color("192e4a")
const ACO := Color("354b68")
const FOCO_CLARO := Color("b9e2f5")

const OURO_ESCURO := Color("8c642f")
const OURO := Color("d9a94e")
const OURO_CLARO := Color("f5ce78")
const OURO_REFLEXO := Color("ffeab0")
const OURO_TRILHO := Color("75603e")
const OURO_BOTAO_FUNDO := Color("986329")

const TEXTO := Color("fff2d4")
const TEXTO_SUAVE := Color("bccadd")
const TEXTO_APAGADO := Color("778397")
const TEXTO_BLOQUEADO := Color("a1aabb")
const TEXTO_CONTAGEM := Color("fff0d2")
const TEXTO_BOTAO := Color("241703")

const MAGICO := Color("56b9ff")
const ALERTA := Color("ff9852")
const URGENCIA := Color("ff6257")
const CONTAGEM_3 := Color("ffb84c")
const CONTAGEM_2 := Color("ff9845")
const CONTAGEM_1 := Color("ff7657")
const MOLDURA_BLOQUEADA := Color("506078")

# gradientes sobre a splash (splash.gd): cor e força máxima de cada lado
const GRAD_INFERIOR := Color("050c19")
const GRAD_LATERAL := Color("050c19")
const GRAD_SUPERIOR := Color("050c19")

# ---------------------------------------------------------------- medidas
# composição no quadro 1920x1080 (centro_x vem do chamador, porque a HUD
# ao redor muda entre solo e sala)
const TITULO_POS := Vector2(48.0, 32.0)       # canto da caixa do título
const TITULO_TAM := 44.0
const SUBTITULO_TAM := 20.0
const CONTAGEM_CENTRO := Vector2(1460.0, 122.0)
const CONTAGEM_DIAMETRO := 128.0
const NOME_HEROI_Y := 636.0                   # linha de base do nome pequeno
const NOME_SKIN_Y := 706.0                    # linha de base do nome grande
const NOME_SKIN_LARGURA := 820.0
const CARROSSEL_Y := 832.0                    # centro vertical dos cartões
const CARROSSEL_LARGURA := 1120.0
const CARTAO := Vector2(208.0, 128.0)
const CARTAO_ESPACO := 18.0
const CARTAO_CHANFRO := 12.0
const CARTAO_NOME_ALTURA := 38.0
const CONFIRMAR_Y := 982.0                    # centro vertical do botão
const CONFIRMAR_TAM := Vector2(360.0, 76.0)
const CONFIRMAR_CHANFRO := 18.0

# ----------------------------------------------------------------- tempos
const TRANSICAO_SPLASH_S := 0.28
const TRANSICAO_CARTAO_S := 0.18
const ENTRADA_S := 0.35

# ----------------------------------------------------------------- fontes
const FONTE_TITULO := "res://assets/fontes/BarlowCondensed-Bold.ttf"
const FONTE_MEDIA := "res://assets/fontes/BarlowCondensed-Medium.ttf"
const FONTE_CORPO := "res://assets/fontes/NotoSans-SemiBold.ttf"

static var _fontes := {}


static func fonte(caminho: String) -> Font:
	if not _fontes.has(caminho):
		var f: Font = load(caminho) if ResourceLoader.exists(caminho) else null
		_fontes[caminho] = f if f != null else ThemeDB.fallback_font
	return _fontes[caminho]


static func titulo() -> Font:
	return fonte(FONTE_TITULO)


static func media() -> Font:
	return fonte(FONTE_MEDIA)


static func corpo() -> Font:
	return fonte(FONTE_CORPO)


## Texto centrado num ponto (ponto é o centro da caixa do texto), com sombra
## suave. Devolve a largura desenhada. espacamento em pixels de referência
## entre letras, para o nome pequeno do herói respirar sem fonte nova.
static func texto_centro(canvas, f: Font, s: String, centro: Vector2, tamanho: float,
		cor: Color, largura_max := -1.0, espacamento := 0.0, sombra := true) -> float:
	var tam := tamanho
	var larg := largura_texto(f, s, tam, espacamento)
	if largura_max > 0.0 and larg > largura_max and larg > 0.0:
		tam = maxf(8.0, tam * largura_max / larg)
		larg = largura_texto(f, s, tam, espacamento)
	var fs := maxi(6, int(round(tam)))
	var base := Vector2(centro.x - larg * 0.5,
		centro.y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5)
	if espacamento <= 0.01:
		if sombra:
			canvas.draw_string(f, base + Vector2(0.0, maxf(1.0, tam * 0.045)), s,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.0, 0.0, 0.0, 0.65 * cor.a))
		canvas.draw_string(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor)
	else:
		var x := base.x
		for i in s.length():
			var letra := s.substr(i, 1)
			if sombra:
				canvas.draw_string(f, Vector2(x, base.y + maxf(1.0, tam * 0.045)), letra,
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.0, 0.0, 0.0, 0.65 * cor.a))
			canvas.draw_string(f, Vector2(x, base.y), letra,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor)
			x += f.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + espacamento
	return larg


static func largura_texto(f: Font, s: String, tamanho: float, espacamento := 0.0) -> float:
	var fs := maxi(6, int(round(tamanho)))
	var larg := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if espacamento > 0.01 and s.length() > 1:
		larg += espacamento * float(s.length() - 1)
	return larg


## Pontos de um retângulo chanfrado (cantos cortados na diagonal).
static func chanfro(r: Rect2, corte: float) -> PackedVector2Array:
	var c := minf(corte, minf(r.size.x, r.size.y) * 0.45)
	return PackedVector2Array([
		r.position + Vector2(c, 0.0), Vector2(r.end.x - c, r.position.y),
		Vector2(r.end.x, r.position.y + c), Vector2(r.end.x, r.end.y - c),
		Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y),
		Vector2(r.position.x, r.end.y - c), Vector2(r.position.x, r.position.y + c)])


## Losango centrado, o ornamento da fase.
static func losango(centro: Vector2, raio: float) -> PackedVector2Array:
	return PackedVector2Array([centro + Vector2(0.0, -raio), centro + Vector2(raio, 0.0),
		centro + Vector2(0.0, raio), centro + Vector2(-raio, 0.0)])


static func desenhar_losango(canvas, centro: Vector2, raio: float, cor: Color,
		borda := Color(0.0, 0.0, 0.0, 0.0), largura_borda := 1.5) -> void:
	var pts := losango(centro, raio)
	canvas.draw_colored_polygon(pts, cor)
	if borda.a > 0.0:
		canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), borda, largura_borda, true)
