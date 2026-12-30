extends RefCounted
# DADOS de enquadramento da fase de skin, por skin: onde fica o rosto na arte
# (foco), para onde ele vai na tela (destino), aproximação (zoom) e cor de
# destaque. Fonte principal: data/fase_skin.json, chave "heroi" para a
# original e "heroi:skin" para skin (o id do item da Coleção também vale).
# Skin sem entrada usa o foco que já existe: original em data/splash_base.json,
# skin em data/colecao_layout.json (foco_cartao), com destino seguro. Skin
# nova entra sem tocar em lógica visual, só ganha entrada no JSON se o
# enquadramento padrão não servir.

const ARQ := "res://data/fase_skin.json"

static var _cfg := {}
static var _focos_base := {}
static var _focos_cartao := {}


static func _ler(caminho: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	return d if d is Dictionary else {}


static func _vetor(v: Variant, padrao: Vector2) -> Vector2:
	if v is Array and (v as Array).size() >= 2:
		return Vector2(clampf(float(v[0]), 0.0, 1.0), clampf(float(v[1]), 0.0, 1.0))
	return padrao


## Foco da splash base do herói (data/splash_base.json).
static func foco_base(cls: String) -> Vector2:
	if _focos_base.is_empty():
		_focos_base = _ler("res://data/splash_base.json").get("foco", {})
	return _vetor(_focos_base.get(cls), Vector2(0.5, 0.3))


## Foco da splash da skin, o mesmo do cartão da Coleção, com a aproximação.
static func foco_cartao(item: String) -> Vector3:
	if _focos_cartao.is_empty():
		_focos_cartao = _ler("res://data/colecao_layout.json").get("foco_cartao", {})
	var f: Variant = _focos_cartao.get(item, _focos_cartao.get("padrao", [0.5, 0.3, 1.0]))
	var v := _vetor(f, Vector2(0.5, 0.3))
	var aprox := 1.0
	if f is Array and (f as Array).size() >= 3:
		aprox = clampf(float(f[2]), 0.5, 2.5)
	return Vector3(v.x, v.y, aprox)


## Enquadramento completo de uma opção da fase.
## Devolve {foco, destino, zoom, destaque, aproximacao_cartao}.
static func enquadramento(cls: String, id_skin: String, item: String, original: bool) -> Dictionary:
	if _cfg.is_empty():
		_cfg = _ler(ARQ)
	var entradas: Dictionary = _cfg.get("skins", {})
	var chave := cls if original else cls + ":" + id_skin
	var e: Dictionary = entradas.get(chave, entradas.get(item, {}))
	var foco: Vector2
	var aprox := 1.0
	if original:
		foco = foco_base(cls)
	else:
		var fc := foco_cartao(item)
		foco = Vector2(fc.x, fc.y)
		aprox = fc.z
	foco = _vetor(e.get("foco"), foco)
	# destino seguro: rosto perto do centro horizontal e no terço de cima,
	# longe do título, dos nomes e dos cartões
	var destino_padrao := Vector2(clampf(foco.x, 0.44, 0.56), 0.24)
	var destino := _vetor(e.get("destino"), destino_padrao)
	var zoom := clampf(float(e.get("zoom", 1.0)), 1.0, 1.6)
	var destaque := Color.from_string(str(e.get("destaque", "")), Color("d9a94e"))
	return {"foco": foco, "destino": destino, "zoom": zoom, "destaque": destaque,
		"aproximacao_cartao": clampf(float(e.get("aproximacao_cartao", aprox)), 0.5, 2.5)}
