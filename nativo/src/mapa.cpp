#include "mapa.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>

#include <vector>

using namespace godot;

void MapaNativo::_bind_methods() {
	ClassDB::bind_method(D_METHOD("perto", "obstaculos", "caixa"), &MapaNativo::perto);
	ClassDB::bind_method(D_METHOD("dentro", "obstaculos", "ponto", "folga", "desde"), &MapaNativo::dentro);
	ClassDB::bind_method(D_METHOD("linha", "obstaculos", "paredes", "arena", "a", "b", "folga"), &MapaNativo::linha);
	ClassDB::bind_method(D_METHOD("desvio", "obstaculos", "paredes", "arena", "pos", "base", "ate", "lado", "folga"), &MapaNativo::desvio);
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

namespace {

// O que pode barrar um corpo perto de um trecho: nucleo/bot.gd, livre(), no mapa 3D. `arena` = centro e meia medida.
struct Barreiras {
	struct Parede {
		double x, y, r;
	};
	std::vector<Rect2> pecas;
	std::vector<Parede> paredes;
	Rect2 arena;

	Barreiras(const Array &obstaculos, const Array &gelo, const Rect2 &a, const Rect2 &caixa) : arena(a) {
		for (int64_t i = 0; i < obstaculos.size(); i++) {
			const Rect2 r = obstaculos[i];
			if (caixa.intersects(r)) {
				pecas.push_back(r);
			}
		}
		for (int64_t i = 0; i < gelo.size(); i++) {
			const Dictionary w = gelo[i];
			paredes.push_back({ double(w["x"]), double(w["y"]), double(w["r"]) });
		}
	}

	bool livre(const Vector2 &p, double folga) const {
		const double borda = MAX(Math::abs(double(p.x) - arena.position.x) / arena.size.x, Math::abs(double(p.y) - arena.position.y) / arena.size.y);
		if (borda > 0.955 - folga * 0.0015) {
			return false;
		}
		for (const Rect2 &r : pecas) {
			if (r.grow(real_t(folga)).has_point(p)) {
				return false;
			}
		}
		for (const Parede &w : paredes) {
			const double dx = p.x - w.x;
			const double dy = p.y - w.y;
			if (Math::sqrt(dx * dx + dy * dy) < w.r + folga) {
				return false;
			}
		}
		return true;
	}

	bool reto(const Vector2 &pos, const Vector2 &d, double folga, double ate) const {
		for (const double k : { 16.0, 32.0, 52.0 }) {
			if (!livre(pos + d * real_t(MIN(k, ate)), folga)) {
				return false;
			}
		}
		return true;
	}
};

} // namespace

// dá para andar em linha reta de a até b? (bot.gd, linha_livre)
bool MapaNativo::linha(const Array &obstaculos, const Array &paredes, const Rect2 &arena, const Vector2 &a, const Vector2 &b, double folga) const {
	const Barreiras barra(obstaculos, paredes, arena, Rect2(a, Vector2()).expand(b).grow(real_t(folga + 2.0)));
	const int64_t n = MAX(int64_t(1), int64_t(double(a.distance_to(b)) / 14.0));
	for (int64_t i = 1; i <= n; i++) {
		if (!barra.livre(a.lerp(b, real_t(double(i) / double(n))), folga)) {
			return false;
		}
	}
	return true;
}

// a direção livre mais perto da desejada (bot.gd, _direcao_desvio). Devolve x, y e o lado por onde contornar.
Vector3 MapaNativo::desvio(const Array &obstaculos, const Array &paredes, const Rect2 &arena, const Vector2 &pos, const Vector2 &base, double ate, double lado, double folga) const {
	const Barreiras barra(obstaculos, paredes, arena, Rect2(pos - Vector2(70, 70), Vector2(140, 140)).grow(20));
	const double tentativas[2] = { barra.livre(pos, folga) ? folga : 2.0, 2.0 };
	for (int t = 0; t < (tentativas[0] > 2.0 ? 2 : 1); t++) {
		if (barra.reto(pos, base, tentativas[t], ate)) {
			return Vector3(base.x, base.y, real_t(lado));
		}
		for (int i = 1; i < 9; i++) {
			for (const double s : { lado, -lado }) {
				const Vector2 d = base.rotated(real_t(s * i * Math_PI / 8.0));
				if (barra.reto(pos, d, tentativas[t], 52.0)) {
					return Vector3(d.x, d.y, real_t(s != lado && i <= 4 ? s : lado));
				}
			}
		}
	}
	return Vector3(-base.x, -base.y, real_t(lado));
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
