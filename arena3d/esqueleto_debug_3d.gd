extends Node3D
class_name EsqueletoDebug3D
# MODO DIAGNÓSTICO DO BONECO 3D — desenha por cima do herói os ossos e os alvos de IK, e troca
# a aparência para conferir rig e animação dentro do jogo (laboratório de animação do Valeron).
#
# Só desenha. Não mexe em pose, hitbox, posição nem em nada da simulação.
#
# Modos (proximo_modo() avança em ciclo; a tecla fica com quem chama, ex.: F3 em jogo_base.gd):
#   0 MODELO     modelo final, sem nada por cima (jogo normal)
#   1 ESQUELETO  modelo final + ossos + alvos de IK
#   2 CLAY       modelo em argila cinza neutra + ossos + alvos (lê forma e silhueta sem a pintura)
#   3 SO_OSSOS   esconde as malhas; só ossos e alvos (lê a animação pura)
#
# Uso:
#   var dbg := EsqueletoDebug3D.new()
#   modelo.add_child(dbg)
#   dbg.ligar(modelo)                      # acha o Skeleton3D e as malhas sozinho
#   dbg.alvos = {"mao.L": marcador_mao}    # opcional: nós que são alvos de IK (Node3D)
#   dbg.proximo_modo()
#
# Onde mudar: cores e tamanhos nas constantes abaixo.

enum { MODELO, ESQUELETO, CLAY, SO_OSSOS }
const NOMES_MODO := ["modelo", "esqueleto", "clay", "só ossos"]
const COR_OSSO := Color(1.0, 0.85, 0.2)        # ossos que deformam
const COR_OSSO_EXTRA := Color(0.55, 0.55, 0.6)  # ossos sem peso (capa, arma, extras)
const COR_JUNTA := Color(1.0, 1.0, 1.0)
const COR_ALVO := Color(0.2, 0.9, 1.0)         # alvo de IK
const COR_CLAY := Color(0.72, 0.70, 0.67)
const RAIO_ALVO := 0.07                         # m
const RAIO_JUNTA := 0.025                       # m

var modo := MODELO
var esqueleto: Skeleton3D
var malhas: Array[MeshInstance3D] = []
var alvos := {}                                 # nome -> Node3D (alvos de IK, desenhados como losango)
var _linhas: MeshInstance3D
var _im: ImmediateMesh
var _mat_linha: StandardMaterial3D
var _mat_clay: StandardMaterial3D
var _ossos_com_peso := {}


func _init() -> void:
	_im = ImmediateMesh.new()
	_linhas = MeshInstance3D.new()
	_linhas.mesh = _im
	_linhas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat_linha = StandardMaterial3D.new()
	_mat_linha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_linha.vertex_color_use_as_albedo = true
	_mat_linha.no_depth_test = true               # sempre por cima do modelo
	_mat_linha.render_priority = 10
	_mat_clay = StandardMaterial3D.new()
	_mat_clay.albedo_color = COR_CLAY
	_mat_clay.roughness = 0.9
	add_child(_linhas)
	_linhas.top_level = true                       # desenha em coordenadas do mundo


## Acha o Skeleton3D e as malhas dentro de `raiz` (a cena do GLB).
func ligar(raiz: Node) -> bool:
	esqueleto = _achar(raiz, "Skeleton3D") as Skeleton3D
	malhas.clear()
	_juntar_malhas(raiz)
	_ossos_com_peso = _ossos_pesados()
	_aplicar_modo()
	return esqueleto != null


func proximo_modo() -> int:
	modo = (modo + 1) % NOMES_MODO.size()
	_aplicar_modo()
	return modo


func definir_modo(m: int) -> void:
	modo = clampi(m, 0, NOMES_MODO.size() - 1)
	_aplicar_modo()


func nome_modo() -> String:
	return NOMES_MODO[modo]


func _aplicar_modo() -> void:
	for mi in malhas:
		mi.visible = modo != SO_OSSOS
		mi.material_override = _mat_clay if modo == CLAY else null
	_linhas.visible = modo != MODELO
	set_process(modo != MODELO)   # na partida o modo é sempre MODELO: nada a fazer por quadro


func _process(_dt: float) -> void:
	if modo == MODELO or esqueleto == null:
		return
	desenhar()


## Redesenha ossos e alvos (público para a ferramenta de print chamar sem esperar um quadro).
func desenhar() -> void:
	_im.clear_surfaces()
	if esqueleto == null:
		return
	_im.surface_begin(Mesh.PRIMITIVE_LINES, _mat_linha)
	var gx := esqueleto.global_transform
	for b in esqueleto.get_bone_count():
		var pai := esqueleto.get_bone_parent(b)
		var p := gx * esqueleto.get_bone_global_pose(b).origin
		if pai >= 0:
			var cor := COR_OSSO if _ossos_com_peso.has(pai) else COR_OSSO_EXTRA
			_linha(gx * esqueleto.get_bone_global_pose(pai).origin, p, cor)
		_cruz(p, RAIO_JUNTA, COR_JUNTA)
	for k in alvos:
		var n: Node3D = alvos[k]
		if is_instance_valid(n):
			_losango(n.global_position, RAIO_ALVO, COR_ALVO)
	_im.surface_end()


func _linha(a: Vector3, b: Vector3, c: Color) -> void:
	_im.surface_set_color(c); _im.surface_add_vertex(a)
	_im.surface_set_color(c); _im.surface_add_vertex(b)


func _cruz(p: Vector3, r: float, c: Color) -> void:
	for e in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		_linha(p - e * r, p + e * r, c)


func _losango(p: Vector3, r: float, c: Color) -> void:
	var v := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for i in 4:
		_linha(p + v[i] * r, p + v[(i + 1) % 4] * r, c)
		_linha(p + v[i] * r, p + Vector3.UP * r, c)
		_linha(p + v[i] * r, p + Vector3.DOWN * r, c)


func _ossos_pesados() -> Dictionary:
	# osso "com peso" = aparece em alguma malha com pele (skin); o resto é desenhado em cinza
	var d := {}
	for mi in malhas:
		if mi.skin == null:
			continue
		for i in mi.skin.get_bind_count():
			var nome := mi.skin.get_bind_name(i)
			var idx := esqueleto.find_bone(nome) if nome != "" else mi.skin.get_bind_bone(i)
			if idx >= 0:
				d[idx] = true
	return d


func _juntar_malhas(n: Node) -> void:
	if n is MeshInstance3D:
		malhas.append(n)
	for c in n.get_children():
		if c != _linhas:
			_juntar_malhas(c)


func _achar(n: Node, tipo: String) -> Node:
	if n.is_class(tipo):
		return n
	for c in n.get_children():
		var r := _achar(c, tipo)
		if r != null:
			return r
	return null
