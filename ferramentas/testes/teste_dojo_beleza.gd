extends SceneTree

class Lutador:
    var x := 0.0
    var y := 0.0
    var f:= 0.0
## Dojo bonito (mapa principal) + dummy travado: costas testáveis.
func _init() -> void:
    var falhas := 0
    var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dojo.json"))
    if not bool(cfg.get("dummies", {}).get("travar_orientacao", false)):
        falhas += 1; push_error("travar_orientacao deveria ser true")
    if Image.load_from_file("res://assets/arena3d/dojo_pintura.png") == null:
        falhas += 1; push_error("máscara do chão do Dojo não carregou")
    # costas testáveis: dummy travado olhando +x; atacante atrás = pelas costas
    var Ves = preload("res://herois/skills_ves.gd")
    var dummy = Lutador.new(); dummy.x = 0.0; dummy.y = 0.0; dummy.f = 0.0
    var atras = Lutador.new(); atras.x = -5.0; atras.y = 0.0
    var frente = Lutador.new(); frente.x = 5.0; frente.y = 0.0
    if not Ves.pelas_costas(atras, dummy):
        falhas += 1; push_error("atrás do dummy deveria ser pelas costas")
    if Ves.pelas_costas(frente, dummy):
        falhas += 1; push_error("frente do dummy não é pelas costas")
    if not FileAccess.get_file_as_string("res://main.gd").contains("travar_orientacao"):
        falhas += 1; push_error("main.gd sem trava de orientação do dummy")
    print("TESTE_DOJO_BELEZA ", "OK" if falhas == 0 else "FALHOU")
    quit(0 if falhas == 0 else 1)
