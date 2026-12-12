@tool
extends EditorScenePostImport
## Pós-importação dos heróis do Arena of Ascendants.
##
## Problema: o importador glTF do Godot 4 traz o atributo COLOR_0 para
## dentro do mesh, mas NÃO liga `vertex_color_use_as_albedo` no material
## gerado. Resultado: toda superfície pintada por vertex color (cabelo,
## armadura pintada etc.) entra BRANCA no jogo, mesmo com a cor certa
## gravada no GLB.
##
## Solução: este script roda na importação (editor/headless --import),
## percorre os MeshInstance3D da cena importada e, SOMENTE nas
## superfícies cujo mesh realmente tem atributo de cor de vértice
## (ArrayMesh.surface_get_format() & Mesh.ARRAY_FORMAT_COLOR, conferido
## também via surface_get_arrays()[Mesh.ARRAY_COLOR]), duplica o
## material BaseMaterial3D preservando todos os parâmetros e liga
## `vertex_color_use_as_albedo = true` na cópia.
##
## Regras:
## - ShaderMaterial nunca é tocado (shader de herói deve ler COLOR por
##   conta própria, ex.: uniform use_vertex_color).
## - Superfície sem COLOR_0 nunca é tocada, mesmo que compartilhe
##   material com uma superfície pintada: a cópia corrigida só é
##   atribuída às superfícies com cor de vértice (cache por material
##   original, para não multiplicar instâncias).
## - Material override da instância (surface_override) tem precedência
##   sobre o material do mesh e é tratado no lugar certo.
## - Mesh que não é ArrayMesh não expõe formato de superfície pela API
##   pública; nesse caso a superfície é ignorada e contada no log
##   (fallback documentado: nenhum nome "VC" é usado como critério).
## - Idempotente: material que já tem a flag ligada fica como está.
##
## Como usar no jogo:
## 1. Copiar este arquivo para res://tools/import/hero_post_import.gd.
## 2. Em cada GLB de herói/arma: selecionar o arquivo no editor >
##    aba Import > "Import Script" = este script > Reimport.
##    (Equivalente no .import: import_script/path="res://tools/import/hero_post_import.gd".)
## 3. Commitar o .import junto; quem clonar importa já corrigido.
##    Nenhum workaround em runtime é necessário.
##
## Validado em diretor-arte/teste-godot-import/ (Godot 4.7, importação
## headless + screenshot sem nenhum código de correção em runtime).

func _post_import(scene):
	var stats := {
		"mesh_instances": 0,
		"surfaces": 0,
		"vc_surfaces": 0,
		"materials_enabled": 0,
		"already_enabled": 0,
		"skipped_shader": 0,
		"skipped_no_material": 0,
		"skipped_non_array_mesh": 0,
	}
	# material original -> cópia com vertex_color_use_as_albedo ligado
	var dup_cache: Dictionary = {}
	_walk(scene, dup_cache, stats)
	print("[hero_post_import] mesh_instances=", stats.mesh_instances,
		" surfaces=", stats.surfaces,
		" vc_surfaces=", stats.vc_surfaces,
		" materials_enabled=", stats.materials_enabled,
		" already_enabled=", stats.already_enabled,
		" skipped_shader=", stats.skipped_shader,
		" skipped_no_material=", stats.skipped_no_material,
		" skipped_non_array_mesh=", stats.skipped_non_array_mesh)
	return scene


func _walk(node: Node, dup_cache: Dictionary, stats: Dictionary) -> void:
	if node is MeshInstance3D:
		_process_instance(node as MeshInstance3D, dup_cache, stats)
	for child in node.get_children():
		_walk(child, dup_cache, stats)


func _process_instance(mi: MeshInstance3D, dup_cache: Dictionary, stats: Dictionary) -> void:
	var mesh := mi.mesh
	if mesh == null:
		return
	stats.mesh_instances += 1
	for i in range(mesh.get_surface_count()):
		stats.surfaces += 1
		if not (mesh is ArrayMesh):
			# Sem API pública de formato fora do ArrayMesh: não adivinhar
			# pelo nome do material. Contar e seguir.
			stats.skipped_non_array_mesh += 1
			continue
		if not _surface_has_vertex_color(mesh as ArrayMesh, i):
			continue
		stats.vc_surfaces += 1
		# Override da instância vence o material do mesh na renderização.
		var override := mi.get_surface_override_material(i)
		if override != null:
			if override is BaseMaterial3D:
				var fixed_override := _enabled_copy(override as BaseMaterial3D, dup_cache, stats)
				if fixed_override != override:
					mi.set_surface_override_material(i, fixed_override)
			else:
				stats.skipped_shader += 1
			continue
		var mat := mesh.surface_get_material(i)
		if mat == null:
			stats.skipped_no_material += 1
		elif mat is BaseMaterial3D:
			var fixed := _enabled_copy(mat as BaseMaterial3D, dup_cache, stats)
			if fixed != mat:
				(mesh as ArrayMesh).surface_set_material(i, fixed)
		else:
			# ShaderMaterial e afins: intocados por contrato.
			stats.skipped_shader += 1


func _surface_has_vertex_color(mesh: ArrayMesh, surface_idx: int) -> bool:
	# Critério principal: flag de formato da superfície importada
	# (COLOR_0 do glTF vira Mesh.ARRAY_FORMAT_COLOR).
	if mesh.surface_get_format(surface_idx) & Mesh.ARRAY_FORMAT_COLOR:
		return true
	# Conferência direta nos arrays, caso o formato não exponha a flag.
	var arrays := mesh.surface_get_arrays(surface_idx)
	if arrays.size() > Mesh.ARRAY_COLOR:
		var colors = arrays[Mesh.ARRAY_COLOR]
		if colors is PackedColorArray and not (colors as PackedColorArray).is_empty():
			return true
	return false


func _enabled_copy(mat: BaseMaterial3D, dup_cache: Dictionary, stats: Dictionary) -> BaseMaterial3D:
	if mat.vertex_color_use_as_albedo:
		stats.already_enabled += 1
		return mat
	if dup_cache.has(mat):
		return dup_cache[mat]
	# duplicate() preserva albedo, metallic, roughness, textura, nome etc.;
	# a única mudança é a flag.
	var dup := mat.duplicate() as BaseMaterial3D
	dup.vertex_color_use_as_albedo = true
	dup_cache[mat] = dup
	stats.materials_enabled += 1
	print("[hero_post_import] vertex_color_use_as_albedo=true em '",
		mat.resource_name, "'")
	return dup
