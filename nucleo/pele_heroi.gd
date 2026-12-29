extends RefCounted
## Pele de herói: PNGs soltos (cor, brilho, solidez) e cores dos efeitos, trocados por skin sem mexer no modelo.
## Dados em data/skins_<heroi>.json: "normal" vale para todos, e cada skin só diz o que muda. "texturas" é a pasta dos PNGs;
## o arquivo que faltar nela vem da normal. Como pintar uma: docs/SKINS_SIRIUS.md. Quem usa: arena3d/heroi_visual_3d.gd,
## arena3d/raijin_3d.gd e arena3d/sirius_3d.gd. Nada aqui é lido por quadro: o que já foi pedido fica guardado.

const SKINS := preload("res://nucleo/skins_heroi.gd")

static var _achadas := {}
static var _cores := {}


static func tem(cls: String) -> bool:
	return not SKINS.normal(cls).is_empty()


## `nome` = arquivo sem .png ("sirius_cor"). Skin sem esse arquivo usa o da normal.
static func textura(cls: String, skin: String, nome: String) -> Texture2D:
	var chave := cls + "|" + skin + "|" + nome
	if not _achadas.has(chave):
		var achada: Texture2D = null
		for d in [SKINS.dados(cls, skin), SKINS.normal(cls)]:
			var arq := str(d.get("texturas", "")).path_join(nome + ".png")
			if str(d.get("texturas", "")) != "" and ResourceLoader.exists(arq):
				achada = load(arq)
				break
		_achadas[chave] = achada
	return _achadas[chave]


## Cor de um efeito ("raio", "ouro", "contorno_cheio"...), da skin ou da normal.
static func cor(cls: String, skin: String, nome: String) -> Color:
	var chave := cls + "|" + skin + "|" + nome
	if not _cores.has(chave):
		var normal: Dictionary = SKINS.normal(cls).get("cores", {})
		_cores[chave] = Color.html(str(SKINS.dados(cls, skin).get("cores", {}).get(nome, normal.get(nome, "ffffff"))))
	return _cores[chave]


## Outro campo da pele (ex.: "aura"), da skin ou da normal.
static func valor(cls: String, skin: String, nome: String) -> String:
	return str(SKINS.dados(cls, skin).get(nome, SKINS.normal(cls).get(nome, "")))


## Veste as malhas de um GLB que veio sem imagem. `forma` = começo do nome dos PNGs ("sirius", "raijin").
static func vestir(malhas: Array, cls: String, skin: String, forma: String) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = textura(cls, skin, forma + "_cor")
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = textura(cls, skin, forma + "_brilho")
	m.roughness = 0.85
	m.texture_repeat = false
	for mi in malhas:
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, m)
