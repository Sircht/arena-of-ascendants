extends RefCounted
# Guarda o que deixa o quadro leve: nada de reler efeito do disco no meio da luta nem de esqueleto de
# depuração trabalhando à toa.

const FX := preload("res://mundo/fx.gd")
const CAMADAS := preload("res://arena3d/vfx_camadas_3d.gd")
const PILOTO := preload("res://arena3d/vfx_piloto_3d.gd")
const JUICE := preload("res://arena3d/efeitos_juice.gd")
const ESQUELETO := preload("res://arena3d/esqueleto_debug_3d.gd")
const GELO := "res://assets/mag/efeitos/estilhaco_gelo.tscn"


static func rodar(principal) -> Array:
	var problemas: Array = []
	# cada partida cria um FX novo: as imagens têm de continuar guardadas
	FX.new().tex("circle")
	if not FX.new().texcache.has("circle"):
		problemas.append("Quadro leve: o FX novo perdeu as imagens já lidas")

	var camadas = CAMADAS.new()
	var cena = camadas._cena_pronta(GELO)
	if cena == null or camadas._cenas.get(GELO) != cena:
		problemas.append("Quadro leve: a cena do gelo não ficou guardada")
	camadas.aquecer_arte(["war", "mori"])
	for arte in ["valeron/fenda", "mori/petalas"]:
		if camadas._tex.get(arte) == null:
			problemas.append("Quadro leve: a imagem '%s' fica para ser lida no meio da luta" % arte)
	camadas.free()

	# golpe igual usa o mesmo material: um novo a cada golpe faz o Godot refazer o shader
	var piloto = PILOTO.new()
	if piloto._poeira(Color.RED, 3.4, 0.85, "", "", 1)[0] != piloto._poeira(Color.RED, 3.4, 0.85, "", "", 1)[0]:
		problemas.append("Quadro leve: a partícula do golpe cria material novo toda vez")
	if piloto._poeira(Color.RED, 3.4, 0.85, "", "", 1)[1] == piloto._poeira(Color.BLUE, 3.4, 0.85, "", "", 1)[1]:
		problemas.append("Quadro leve: golpes de cores diferentes dividem o mesmo material")
	piloto.free()
	var juice = JUICE.new()
	var fixo := BaseMaterial3D.BILLBOARD_DISABLED
	if juice._brilho(Color.RED, fixo, false) != juice._brilho(Color.RED, fixo, false) or juice._brilho(Color.RED, fixo, false) == juice._brilho(Color.BLUE, fixo, false):
		problemas.append("Quadro leve: o brilho das partículas não está guardado por cor")
	var alvo = principal.make_fighter("war", 0.0, false)
	juice.acompanhar([alvo], [Vector3.ZERO], 0.016)
	alvo.hp *= 0.8
	juice.acompanhar([alvo], [Vector3.ZERO], 0.016)
	if juice.contagem.get("acerto", 0) != 0:
		problemas.append("Impacto duplicado pela perda de vida")
	principal.add_child(juice)
	var id: int = alvo.get_instance_id()
	var t: float = principal.gtime
	principal.visual_cura(alvo, 2.0, 0.25)
	principal.visual_cura(alvo, 1.0, 0.01)
	for i in 3:
		juice.acompanhar([alvo], [Vector3.RIGHT], 0.1, t + i * 0.1)
	var aro = juice._estado[id]["regeneracao"]
	if aro == null or not aro.visible or aro.position != Vector3.RIGHT or juice.contagem.get("regeneracao") != 1 or juice.contagem.has("cura"):
		problemas.append("Regeneração ausente, duplicada ou interrompida entre pulsos")
	juice.acompanhar([alvo], [Vector3.ZERO], 0.2, t + 0.6)
	if aro != null and aro.visible:
		problemas.append("Regeneração continuou após sair da área")
	principal.visual_cura(alvo, 1.0, 0.0)
	for i in 2:
		juice.acompanhar([alvo], [Vector3.ZERO], 0.016, t)
	if juice.contagem.get("cura") != 1:
		problemas.append("Cura instantânea pequena ausente ou repetida")
	var instantanea: CPUParticles3D
	for filho in juice.get_children():
		if filho is CPUParticles3D and filho.mesh.material.albedo_texture == juice._tex_mais():
			instantanea = filho
	var continua := aro.get_node_or_null("Cruzes") as CPUParticles3D
	if instantanea == null or continua == null or instantanea.mesh.material != continua.mesh.material or instantanea.mesh.size != continua.mesh.size or continua.one_shot:
		problemas.append("As cruzes de regeneração precisam compartilhar o material, alfa e tamanho da poção")
	if continua == null or continua.emission_ring_radius > 0.65:
		problemas.append("O aro de regeneração precisa ficar curto e perto do personagem")
	var shader_regen := FileAccess.get_file_as_string("res://shaders/regeneracao.gdshader")
	if not shader_regen.contains("float pulso(") or not shader_regen.contains("mix(0.30, 0.72, ciclo)"):
		problemas.append("O pulso de regeneração precisa existir e expandir só até o aro curto")
	juice.acompanhar([alvo], [Vector3.INF], 0.016, t)
	if aro != null and aro.visible:
		problemas.append("Regeneração revela personagem oculto")
	juice.free()

	var dbg = ESQUELETO.new()
	dbg.definir_modo(ESQUELETO.MODELO)
	if dbg.is_processing():
		problemas.append("Quadro leve: o esqueleto de depuração trabalha com o modo desligado")
	dbg.definir_modo(ESQUELETO.ESQUELETO)
	if not dbg.is_processing():
		problemas.append("Quadro leve: o esqueleto de depuração não liga")
	dbg.free()

	if principal.load_png("res://assets/logo/logo.png") == null:
		problemas.append("Quadro leve: load_png não achou o logo")
	return problemas
