extends RefCounted
# Funções puras da zona circular, sem estado e sem desenho.
# ZoneManager guarda o relógio da rodada e usa estas contas. A tela só lê o
# estado da simulação e escreve centro e raio nos shaders.

const PPM := 24.0


static func fase_em(fases: Array, t: float) -> int:
	for i in range(fases.size()):
		if t < float(fases[i].get("fim", 0.0)) or i == fases.size() - 1:
			return i
	return maxi(0, fases.size() - 1)


# Fração do raio inicial no instante t. É função só do tempo e das fases.
static func k_em(fases: Array, t: float) -> float:
	if fases.is_empty():
		return 1.0
	var fase: Dictionary = fases[fase_em(fases, t)]
	var inicio := float(fase.get("inicio", 0.0))
	var fim := maxf(inicio + 0.001, float(fase.get("fim", inicio + 1.0)))
	var k := clampf((t - inicio) / (fim - inicio), 0.0, 1.0)
	return lerpf(float(fase.get("raio_inicio", 1.0)), float(fase.get("raio_fim", 0.0)), k)


static func raio_px(raio_inicial_px: float, fases: Array, t: float) -> float:
	return raio_inicial_px * k_em(fases, t)


static func centro_px(centro_base_px: Vector2, centro_m: Vector2) -> Vector2:
	return centro_base_px + centro_m * PPM


static func u(pos: Vector2, centro: Vector2, raio: float) -> float:
	return pos.distance_to(centro) / maxf(1.0, raio)


static func dano_pct_maxhp_s(fases: Array, t: float) -> float:
	if fases.is_empty():
		return 0.0
	return maxf(0.0, float(fases[fase_em(fases, t)].get("dano_pct_maxhp_s", 0.0)))


static func ponto_seguro(pos: Vector2, centro: Vector2, raio_futuro: float, margem_px: float) -> Vector2:
	var seguro := maxf(0.0, raio_futuro - margem_px)
	var delta := pos - centro
	if delta.length() <= seguro:
		return pos
	if delta.length() < 0.001:
		delta = Vector2.RIGHT
	return centro + delta.normalized() * seguro
