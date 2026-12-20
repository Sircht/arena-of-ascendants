extends RefCounted
static func rodar(_sim) -> Array:
    var erros: Array = []
    var m = load("res://interface/maquina_telas.gd")
    if m.tela_unica("login", false) != "login": erros.append("boot fora do login")
    if m.tela_unica("login", true) != "versus": erros.append("ascensao deveria ser so versus")
    if m.loading_ascensao_visivel(): erros.append("loading junto do versus")
    var jb := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
    if jb.contains("_loading.visible = true"): erros.append("jogo_base mostra loading junto do versus")
    var cards := FileAccess.get_file_as_string("res://interface/ui_cards.gd")
    if cards.contains("DE %d"): erros.append("cartas com rodada fixa")
    return erros
