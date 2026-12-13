extends RefCounted
# PACOTE DE VFX DAS SKILLS (assets/vfx/skills/vfx_skills.json = fonte única).
# Confere: as 30 skills; cada <id>_frames.tres e <id>_processo.tres carrega; o SpriteFrames tem
# "default" com o número de quadros do JSON, fps e loop iguais; cada quadro cai dentro do sheet;
# o sheet PNG tem o tamanho exato da grade (colunas x quadro_w, linhas x quadro_h); o processo
# não passa do orçamento de partículas; os 6 meshes de apoio carregam com o tamanho certo.
# Gerado por ferramentas/vfx_skills/gerar_recursos_godot.py e gerar_meshes.py. Devolve a lista de problemas.

const JSON_VFX := "res://assets/vfx/skills/vfx_skills.json"
# nome do mesh -> tamanho esperado da caixa (m), conferido com folga de 2 cm
const MESHES := {
	"vfx_anel": Vector3(2.0, 0.0, 2.0),
	"vfx_quad_chao": Vector3(1.0, 0.0, 1.0),
	"vfx_cone_telegraph": Vector3(1.414, 0.0, 1.0),
	"vfx_faixa": Vector3(0.25, 0.0, 1.0),
	"vfx_estilhaco": Vector3(0.13, 0.3, 0.11),
	"vfx_coluna": Vector3(1.0, 2.0, 1.0),
}


static func rodar(_sim = null) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("VFX skills: " + s)
	if not FileAccess.file_exists(JSON_VFX):
		falha.call("falta " + JSON_VFX)
		return problemas
	var dados = JSON.parse_string(FileAccess.get_file_as_string(JSON_VFX))
	if not (dados is Dictionary) or not dados.has("skills"):
		falha.call("vfx_skills.json sem a lista 'skills'")
		return problemas
	var skills: Array = dados["skills"]
	if skills.size() != 30:
		falha.call("esperava 30 skills, veio %d" % skills.size())
	for s in skills:
		var id: String = s.get("id", "?")
		var fb: Dictionary = s.get("flipbook", {})
		var quadros := int(fb.get("quadros", 0))
		if quadros <= 0 or quadros > int(fb.get("colunas", 0)) * int(fb.get("linhas", 0)):
			falha.call("%s: %d quadros não cabem na grade %sx%s" % [id, quadros, fb.get("colunas"), fb.get("linhas")])
		# sheet: tamanho exato da grade
		var tex = load(fb.get("arquivo", "")) if ResourceLoader.exists(fb.get("arquivo", "")) else null
		if not (tex is Texture2D):
			falha.call("%s: sheet não carrega (%s)" % [id, fb.get("arquivo", "")])
		else:
			var esperado := Vector2i(int(fb["colunas"]) * int(fb["quadro_w"]), int(fb["linhas"]) * int(fb["quadro_h"]))
			if Vector2i(tex.get_width(), tex.get_height()) != esperado:
				falha.call("%s: sheet %dx%d, a grade pede %dx%d" % [id, tex.get_width(), tex.get_height(), esperado.x, esperado.y])
		# SpriteFrames
		var caminho_sf: String = s.get("godot", {}).get("spriteframes", "")
		var sf = load(caminho_sf) if ResourceLoader.exists(caminho_sf) else null
		if not (sf is SpriteFrames):
			falha.call("%s: SpriteFrames não carrega (%s)" % [id, caminho_sf])
		elif not sf.has_animation("default"):
			falha.call("%s: SpriteFrames sem a animação 'default'" % id)
		else:
			if sf.get_frame_count("default") != quadros:
				falha.call("%s: SpriteFrames com %d quadros, o JSON diz %d" % [id, sf.get_frame_count("default"), quadros])
			if absf(sf.get_animation_speed("default") - float(fb.get("fps", 0))) > 0.01:
				falha.call("%s: speed %.1f diferente do fps %s" % [id, sf.get_animation_speed("default"), fb.get("fps")])
			if sf.get_animation_loop("default") != bool(fb.get("loop", false)):
				falha.call("%s: loop do SpriteFrames diferente do JSON" % id)
			for q in range(sf.get_frame_count("default")):
				var at = sf.get_frame_texture("default", q)
				var esperado := Rect2((q % int(fb["colunas"])) * int(fb["quadro_w"]), (q / int(fb["colunas"])) * int(fb["quadro_h"]), int(fb["quadro_w"]), int(fb["quadro_h"]))
				if not (at is AtlasTexture) or at.region != esperado:
					falha.call("%s: quadro %d fora da grade" % [id, q])
					break
		# processo de partículas
		var caminho_pr: String = s.get("godot", {}).get("processo", "")
		var pr = load(caminho_pr) if ResourceLoader.exists(caminho_pr) else null
		if not (pr is ParticleProcessMaterial):
			falha.call("%s: ParticleProcessMaterial não carrega (%s)" % [id, caminho_pr])
		else:
			if pr.color_ramp == null:
				falha.call("%s: processo sem rampa de cor" % id)
			if int(pr.get_meta("quantidade", 0)) <= 0 or int(pr.get_meta("quantidade", 0)) > int(s.get("orcamento_particulas", 0)):
				falha.call("%s: %d partículas para orçamento %d" % [id, int(pr.get_meta("quantidade", 0)), int(s.get("orcamento_particulas", 0))])
	# meshes de apoio
	for nome in MESHES:
		var caminho := "res://assets/vfx/skills/meshes/%s.gltf" % nome
		var cena = load(caminho) if ResourceLoader.exists(caminho) else null
		if not (cena is PackedScene):
			falha.call("mesh não carrega: " + caminho)
			continue
		var no: Node = cena.instantiate()
		var mis: Array = no.find_children("*", "MeshInstance3D", true, false)
		if no is MeshInstance3D:
			mis.append(no)
		if mis.is_empty() or mis[0].mesh == null:
			falha.call("%s sem malha" % nome)
		else:
			var aabb: AABB = mis[0].mesh.get_aabb()
			if (aabb.size - MESHES[nome]).length() > 0.02 or aabb.position.y < -0.001:
				falha.call("%s com caixa %s (esperado tamanho %s, base em y=0)" % [nome, aabb, MESHES[nome]])
		no.free()
	return problemas
