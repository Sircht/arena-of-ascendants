extends RefCounted
# Compartilhe o shader, mas mantenha os uniformes de cada efeito independentes.
static func material(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


static func poeira(quantidade: int, vida: float, tamanho: Vector2, cor: Color) -> GPUParticles3D:
	var poeira := GPUParticles3D.new()
	poeira.amount = quantidade
	poeira.lifetime = vida
	poeira.preprocess = vida
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.gravity = Vector3.ZERO
	poeira.process_material = pm
	var quad := QuadMesh.new()
	quad.size = tamanho
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = cor
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = qm
	poeira.draw_pass_1 = quad
	return poeira
