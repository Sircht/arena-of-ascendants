#include "mapa.h"

#include <godot_cpp/core/class_db.hpp>

using namespace godot;

void MapaNativo::_bind_methods() {
	ClassDB::bind_method(D_METHOD("perto", "obstaculos", "caixa"), &MapaNativo::perto);
	ClassDB::bind_method(D_METHOD("dentro", "obstaculos", "ponto", "folga", "desde"), &MapaNativo::dentro);
	ClassDB::bind_method(D_METHOD("apertado", "obstaculos", "ponto", "folga"), &MapaNativo::apertado);
}

// os que encostam na caixa
Array MapaNativo::perto(const Array &obstaculos, const Rect2 &caixa) const {
	Array saida;
	const int64_t n = obstaculos.size();
	for (int64_t i = 0; i < n; i++) {
		const Variant &v = obstaculos[i];
		if (caixa.intersects(Rect2(v))) {
			saida.push_back(v);
		}
	}
	return saida;
}

// primeiro, a partir de `desde`, que tem o ponto dentro (com a folga em volta); -1 se nenhum
int64_t MapaNativo::dentro(const Array &obstaculos, const Vector2 &ponto, double folga, int64_t desde) const {
	const int64_t n = obstaculos.size();
	for (int64_t i = desde; i < n; i++) {
		if (Rect2(obstaculos[i]).grow(real_t(folga)).has_point(ponto)) {
			return i;
		}
	}
	return -1;
}

// algum obstáculo a menos de `folga` do ponto?
bool MapaNativo::apertado(const Array &obstaculos, const Vector2 &ponto, double folga) const {
	const int64_t n = obstaculos.size();
	for (int64_t i = 0; i < n; i++) {
		const Rect2 r = obstaculos[i];
		if (r.grow(real_t(folga)).has_point(ponto) && double(ponto.distance_to(ponto.clamp(r.position, r.get_end()))) < folga) {
			return true;
		}
	}
	return false;
}
