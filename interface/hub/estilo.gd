extends RefCounted
# ESTILO DO HUB: fonte única de cor, letra, espaço e grade de todas as abas.
# Quer mudar a cara do hub inteiro? Mude aqui. Nenhuma aba define cor ou letra própria.
# Peças prontas (painel, botão, barra...) ficam em interface/hub/componentes.gd.

const UI := preload("res://interface/ui.gd")

# ---------------------------------------------------------------- cores
const OURO := Color("e8b04a")          # marca, seleção e valores
const OURO_CLARO := Color("ffdf94")    # brilho, hover e foco
const OURO_FUNDO := Color("b8751a")    # base do degradê dos botões principais
const PRATA := Color("b9c6dc")         # a moeda Prata: saldo, preço e botão de compra
const PRATA_CLARO := Color("eef4ff")
const PRATA_FUNDO := Color("6d7c99")
const LINHA := Color(0.80, 0.62, 0.32, 0.72)      # contorno dos painéis
const LINHA_FRACA := Color(0.80, 0.62, 0.32, 0.26)
const MARFIM := Color("f7ecd4")        # títulos
const TEXTO := Color("dde3f2")         # texto corrido
const APAGADO := Color("98a5c8")       # legenda e apoio
const INFO := Color("8fb8ee")          # prazo e aviso neutro
const BOM := Color("93dc6b")           # concluído, possuído, vitória
const RUIM := Color("f0736a")          # erro, bloqueio, derrota
const TINTA := Color("1b1206")         # letra em cima do ouro
const NOITE := Color("040a20")         # fundo mais escuro
const PAINEL_TOPO := Color(0.028, 0.078, 0.215, 0.90)
const PAINEL_BASE := Color(0.012, 0.036, 0.120, 0.94)
const CAMPO := Color(0.012, 0.032, 0.100, 0.88)     # dentro dos painéis: linha, campo e trilho
const CAMPO_HOVER := Color(0.055, 0.125, 0.290, 0.95)
const AZUL_TOPO := Color("2460c8")     # botão "em uso"
const AZUL_BASE := Color("0c2a78")

# ---------------------------------------------------------------- letra (px na base 960x600)
const T_LEGENDA := 10
const T_CORPO := 12
const T_DESTAQUE := 14
const T_SECAO := 16
const T_TITULO := 22
const T_NOME := 42                     # nome do herói e do item em destaque

# ---------------------------------------------------------------- grade
const MARGEM := 20.0
const TOPO := 72.0                     # onde começa o conteúdo, abaixo do cabeçalho
const BASE := 584.0                    # onde termina
const VAO := 14.0                      # espaço entre painéis
const RESPIRO := 14.0                  # espaço dentro do painel
const CHANFRO := 7.0

# Em 16:9 sobra 53 px de cada lado da base 960. A grade usa essa sobra; em tela mais larga
# que 16:9 o conteúdo para de crescer e fica no centro.
const SOBRA_MAX := 54.0
static var sobra := 0.0


static func medir(g) -> void:
	sobra = clampf(g.scr_off.x, 0.0, SOBRA_MAX)


static func esq() -> float:
	return MARGEM - sobra


static func dir() -> float:
	return 960.0 - MARGEM + sobra


static func largura() -> float:
	return dir() - esq()


# área livre das abas, entre o cabeçalho e o fim da tela
static func area() -> Rect2:
	return Rect2(esq(), TOPO, largura(), BASE - TOPO)


# ---------------------------------------------------------------- fontes (data/fontes.json)
static var _nobre: Font = null


static func corpo() -> Font:
	return UI.body_font()


static func forte() -> Font:
	return UI.title_font()


# fonte dos nomes e títulos de painel
static func nobre() -> Font:
	if _nobre == null:
		var base = load(str(UI.fontes_cfg().get("nobre", UI.FONTE_CORPO)))
		if not base is Font:
			return corpo()
		var fv := FontVariation.new()
		fv.base_font = base
		fv.variation_embolden = 0.35
		fv.fallbacks = [corpo()]
		_nobre = fv
	return _nobre
