extends RefCounted
# CARROSSEL de skins da fase: fileira de cartões chanfrados centrada, com
# setas, indicador de posição e janela rolável para muitas skins, sem barra
# visível e sem reiniciar contagem nenhuma. Só geometria e desenho, o estado
# da janela e o clique ficam no coordenador (interface/fase_skin.gd).
# Medidas em pixels de referência 1920x1080 vezes a escala k da tela.

const TEMA := preload("res://interface/fase_skin/tema.gd")
const CARTAO := preload("res://interface/fase_skin/cartao.gd")


## Quantos cartões aparecem na janela: cabem na largura disponível, no
## máximo 4, de 5 skins em diante a fileira rola com setas, roda e teclado.
static func visiveis(largura_ref: float, total: int) -> int:
	var passo := TEMA.CARTAO.x + TEMA.CARTAO_ESPACO
	var cabem := int(floor((largura_ref + TEMA.CARTAO_ESPACO) / passo))
	return clampi(mini(cabem, total), 1, 4)


static func passo() -> float:
	return TEMA.CARTAO.x + TEMA.CARTAO_ESPACO


## Retângulo do cartão i no quadro de referência. janela_anim é a primeira
## posição visível com fração, para a rolagem deslizar em vez de pular.
## Poucas skins ficam centradas, muitas ocupam a janela inteira.
static func retangulo_ref(i: int, total: int, centro_x: float, largura_ref: float,
		janela_anim: float) -> Rect2:
	var vis := visiveis(largura_ref, total)
	var largura_grupo := float(vis) * TEMA.CARTAO.x + float(vis - 1) * TEMA.CARTAO_ESPACO
	var x0 := centro_x - largura_grupo * 0.5
	var x := x0 + (float(i) - janela_anim) * passo()
	return Rect2(x, TEMA.CARROSSEL_Y - TEMA.CARTAO.y * 0.5, TEMA.CARTAO.x, TEMA.CARTAO.y)


## Área do carrossel no quadro de referência, setas incluídas.
static func area_ref(total: int, centro_x: float, largura_ref: float) -> Rect2:
	var vis := visiveis(largura_ref, total)
	var largura_grupo := float(vis) * TEMA.CARTAO.x + float(vis - 1) * TEMA.CARTAO_ESPACO
	return Rect2(centro_x - largura_grupo * 0.5 - 64.0, TEMA.CARROSSEL_Y - TEMA.CARTAO.y * 0.5 - 14.0,
		largura_grupo + 128.0, TEMA.CARTAO.y + 44.0)


static func seta_ref(lado: int, total: int, centro_x: float, largura_ref: float) -> Rect2:
	var area := area_ref(total, centro_x, largura_ref)
	var x := area.position.x + 4.0 if lado < 0 else area.end.x - 52.0
	return Rect2(x, TEMA.CARROSSEL_Y - 36.0, 48.0, 72.0)


static func desenhar_seta(canvas, r: Rect2, k: float, lado: int, hover: bool,
		ativa: bool) -> void:
	var alfa := 1.0 if ativa else 0.22
	var fundo := TEMA.PAINEL_HOVER if hover and ativa else TEMA.PAINEL
	canvas.draw_colored_polygon(TEMA.chanfro(r, 10.0 * k), Color(fundo, 0.88 * alfa))
	var borda := TEMA.chanfro(r, 10.0 * k)
	canvas.draw_polyline(borda + PackedVector2Array([borda[0]]),
		Color(TEMA.OURO_CLARO if hover and ativa else TEMA.OURO_ESCURO, alfa),
		maxf(1.0, 2.0 * k), true)
	var c := r.get_center()
	var s := float(lado)
	canvas.draw_polyline(PackedVector2Array([
		c + Vector2(-8.0 * s, -15.0) * k, c + Vector2(9.0 * s, 0.0) * k,
		c + Vector2(-8.0 * s, 15.0) * k]),
		Color(TEMA.OURO_REFLEXO if hover and ativa else TEMA.OURO_CLARO, alfa),
		maxf(2.0, 4.5 * k), true)


## Indicador de posição: losanguinhos embaixo da fileira, o da janela aceso.
static func desenhar_indicador(canvas, centro: Vector2, k: float, posicoes: int,
		atual: int) -> void:
	if posicoes <= 1:
		return
	var passo_i := 22.0 * k
	var x0 := centro.x - passo_i * float(posicoes - 1) * 0.5
	for i in posicoes:
		var aceso := i == atual
		TEMA.desenhar_losango(canvas, Vector2(x0 + passo_i * float(i), centro.y),
			(6.0 if aceso else 4.0) * k,
			TEMA.OURO_CLARO if aceso else Color(TEMA.OURO_ESCURO, 0.55))
