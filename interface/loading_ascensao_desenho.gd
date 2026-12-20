extends Node2D
# Desenho da loading do Ascension: arte da cidade templo aprovada em 13/12/2026,
# HUD baixo com etapa real, barra em 84% da altura e dica curta.
# A arte usa cobertura sem deformar. Em ultrawide o foco vertical protege halo,
# templo e praça, cortando primeiro as nuvens da parte inferior.

const ARTE := preload("res://assets/ui/loading_cidade_templo.png")
const FOCO_Y := 0.08

var tempo := 0.0
var etapa := "Preparando a arena"
var concluidas := 0
var total := 7
var erro := ""
var _exibida := 0.0
var lutadores = []


static func retangulo_cobertura(tela: Vector2, arte: Vector2) -> Rect2:
    if tela.x <= 0.0 or tela.y <= 0.0 or arte.x <= 0.0 or arte.y <= 0.0:
        return Rect2(Vector2.ZERO, tela)
    var escala := maxf(tela.x / arte.x, tela.y / arte.y)
    var tamanho := arte * escala
    var sobra := tamanho - tela
    return Rect2(Vector2(-sobra.x * 0.5, -sobra.y * FOCO_Y), tamanho)


func _process(dt: float) -> void:
    var alvo := clampf(float(concluidas) / float(maxi(1, total)), 0.0, 1.0)
    # Suaviza só a leitura visual. O valor continua preso às etapas reais.
    _exibida = move_toward(_exibida, alvo, dt * 0.85)


func _draw() -> void:
    var vs := get_viewport_rect().size
    var arte_tamanho := Vector2(ARTE.get_width(), ARTE.get_height())
    draw_texture_rect(ARTE, retangulo_cobertura(vs, arte_tamanho), false)

    # Gradiente inferior para separar HUD das nuvens sem apagar a arte.
    var inicio := vs.y * 0.60
    var faixas := 16
    for i in range(faixas):
        var k0 := float(i) / float(faixas)
        var k1 := float(i + 1) / float(faixas)
        var y0 := lerpf(inicio, vs.y, k0)
        var y1 := lerpf(inicio, vs.y, k1)
        var c0 := Color(0.008, 0.014, 0.045, pow(k0, 1.55) * 0.82)
        var c1 := Color(0.008, 0.014, 0.045, pow(k1, 1.55) * 0.82)
        draw_polygon(
            PackedVector2Array([Vector2(0.0, y0), Vector2(vs.x, y0), Vector2(vs.x, y1), Vector2(0.0, y1)]),
            PackedColorArray([c0, c0, c1, c1]))

    var fonte := ThemeDB.fallback_font
    var escala := clampf(minf(vs.x / 1280.0, vs.y / 720.0), 0.78, 1.35)
    var titulo_y := vs.y * 0.755
    var etapa_y := vs.y * 0.805
    var barra_y := vs.y * 0.84
    var largura := minf(vs.x * 0.46, 620.0 * escala)
    largura = maxf(largura, minf(vs.x - 72.0, 360.0))
    var x := (vs.x - largura) * 0.5
    var altura_barra := maxf(10.0, 13.0 * escala)
    var barra := Rect2(x, barra_y, largura, altura_barra)
    var raio := altura_barra * 0.5

    # Título e etapa ficam no terço inferior, longe do halo e do templo.
    draw_string(fonte, Vector2(1.0, titulo_y + 2.0), "ASCENSÃO", HORIZONTAL_ALIGNMENT_CENTER,
        vs.x, int(round(34.0 * escala)), Color(0.0, 0.0, 0.0, 0.62))
    draw_string(fonte, Vector2(0.0, titulo_y), "ASCENSÃO", HORIZONTAL_ALIGNMENT_CENTER,
        vs.x, int(round(34.0 * escala)), Color(0.99, 0.92, 0.76))
    draw_string(fonte, Vector2(0.0, etapa_y), etapa, HORIZONTAL_ALIGNMENT_CENTER,
        vs.x, int(round(18.0 * escala)), Color(0.88, 0.91, 0.98))

    # Trilho, preenchimento dourado e marcas das etapas reais.
    draw_rect(barra.grow(3.0), Color(0.01, 0.015, 0.04, 0.72), true, -1.0, true)
    draw_rect(barra, Color(0.035, 0.055, 0.12, 0.94), true, -1.0, true)
    var frac := clampf(_exibida, 0.0, 1.0)
    if frac > 0.0:
        var cheia := Rect2(barra.position, Vector2(maxf(altura_barra, barra.size.x * frac), barra.size.y))
        draw_rect(cheia, Color(0.98, 0.72, 0.25), true, -1.0, true)
        draw_rect(Rect2(cheia.position + Vector2(2.0, 2.0),
            Vector2(maxf(0.0, cheia.size.x - 4.0), maxf(2.0, altura_barra * 0.28))),
            Color(1.0, 0.9, 0.55, 0.72), true, -1.0, true)
        var brilho_x := barra.position.x + barra.size.x * frac
        var pulso := 0.65 + 0.35 * sin(tempo * 4.0)
        draw_circle(Vector2(brilho_x, barra.get_center().y), raio * (1.25 + 0.18 * pulso),
            Color(1.0, 0.78, 0.32, 0.20))
        for i in range(1, maxi(1, total)):
            var marca_x := barra.position.x + barra.size.x * float(i) / float(maxi(1, total))
            draw_line(Vector2(marca_x, barra.position.y + 2.0),
            Vector2(marca_x, barra.end.y - 2.0), Color(0.02, 0.025, 0.06, 0.72), 2.0)
            draw_rect(barra, Color(0.92, 0.72, 0.36, 0.88), false, 1.5, true)

        var etapas_texto := "%d de %d etapas" % [concluidas, total]
        draw_string(fonte, Vector2(0.0, barra.end.y + 25.0 * escala), etapas_texto,
        HORIZONTAL_ALIGNMENT_CENTER, vs.x, int(round(14.0 * escala)), Color(0.78, 0.82, 0.93))
        var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
            for i in         lutadores.size():
                var cx := 36.0 if i % 2 == 0 else vs.x - 336.0
                var cy := vs.y * 0.30 + float(i / 2) * 54.0
                draw_rect(Rect2(cx, cy, 300.0, 44.0), Color(0.02, 0.05, 0.12, 0.85))
                draw_rect(Rect2(cx, cy, 300.0, 44.0), Color(0.92, 0.72, 0.36, 0.9), false, 1.5)
                var lut = lutadores[i] if lutadores[i] is Dictionary else {"nome": str(lutadores[i]), "cls": "", "titulo": ""}
                var cls = str(lut.get("cls", ""))
                var faixa = load("res://assets/interface/versus/faixa_aliada.png")
                if faixa:
                    draw_texture_rect(faixa, Rect2(cx, cy, 300.0, 44.0), false, Color(1, 1, 1, 0.55))
                var caminho = "res://assets/%s/selecao.png" % cls
                if cls != "" and ResourceLoader.exists(caminho):
                    draw_texture_rect(load(caminho), Rect2(cx + 4.0, cy + 4.0, 36.0, 36.0), false)
                draw_string(fonte, Vector2(cx + 48.0, cy + 20.0), str(lut.get("nome", "")), HORIZONTAL_ALIGNMENT_LEFT, 240.0, int(round(17.0 * escala)), Color.WHITE)
                draw_string(fonte, Vector2(cx + 48.0, cy + 38.0), str(bal.get(cls, {}).get("heroi", cls.to_upper())) + "  " + str(lut.get("titulo", "")), HORIZONTAL_ALIGNMENT_LEFT, 240.0, int(round(12.0 * escala)), Color(0.98, 0.82, 0.45))
            var dica := "Parede bloqueia visão e projétil. Use o mapa para emboscar."
            if erro != "":
            dica = erro
            draw_string(fonte, Vector2(232.0, vs.y - 28.0 * escala), dica,
            HORIZONTAL_ALIGNMENT_CENTER, vs.x - 268.0, int(round(15.0 * escala)),
                Color(0.94, 0.85, 0.64))
