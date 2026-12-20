extends RefCounted
# Uma tela por vez: boot/logo so no login; Ascensao so versus.
static func tela_unica(estado: String, carregando_ascensao: bool) -> String:
    if carregando_ascensao:
        return "versus"
    match estado:
        "login": return "login"
        "vs": return "versus"
        "select": return "selecao"
        "play": return "jogo"
        _: return estado
static func loading_ascensao_visivel() -> bool:
    return false
