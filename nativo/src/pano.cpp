#include "pano.h"

#include <algorithm>
#include <cmath>
#include <godot_cpp/core/class_db.hpp>

using namespace godot;

void PanoNativo::_bind_methods() {
	ClassDB::bind_method(D_METHOD("osso", "indice", "peso", "nivel", "fase", "sinal"), &PanoNativo::osso);
	ClassDB::bind_method(D_METHOD("passo", "esqueleto", "dt", "tempo", "alvo_x", "alvo_z", "balanco", "rigidez", "amortecimento", "angulo_max"), &PanoNativo::passo);
	ClassDB::bind_method(D_METHOD("parar"), &PanoNativo::parar);
	ClassDB::bind_method(D_METHOD("estado"), &PanoNativo::estado);
}

void PanoNativo::osso(int64_t indice, double peso, double nivel, double fase, double sinal) {
	Elo e;
	e.osso = int32_t(indice);
	e.peso = peso;
	e.nivel = nivel;
	e.fase = fase;
	e.sinal = sinal;
	elos.push_back(e);
}

void PanoNativo::passo(Skeleton3D *esqueleto, double dt, double tempo, double alvo_x, double alvo_z, double balanco, double rigidez, double amortecimento, double angulo_max) {
	if (esqueleto == nullptr) {
		return;
	}
	const int passos = std::max(1, int(std::ceil(dt / 0.016)));
	const double h = dt / double(passos);
	for (Elo &e : elos) {
		const double tx = (alvo_x * e.sinal + std::sin(tempo * 2.1 + e.fase) * balanco) * e.peso;
		const double tz = (alvo_z + std::cos(tempo * 1.7 + e.fase) * balanco * 0.7) * e.peso;
		const double rig = rigidez / (1.0 + (e.nivel - 1.0) * 0.85);
		const double amo = amortecimento / (1.0 + (e.nivel - 1.0) * 0.45);
		const double teto = angulo_max * std::max(e.peso, 0.30) * 1.7;
		for (int i = 0; i < passos; i++) {
			e.vx += ((tx - e.x) * rig - e.vx * amo) * h;
			e.vz += ((tz - e.z) * rig - e.vz * amo) * h;
			e.x = std::clamp(e.x + e.vx * h, -teto, teto);
			e.z = std::clamp(e.z + e.vz * h, -teto, teto);
		}
		const Quaternion extra = Quaternion(Vector3(1, 0, 0), real_t(e.x)) * Quaternion(Vector3(0, 0, 1), real_t(e.z));
		esqueleto->set_bone_pose_rotation(e.osso, esqueleto->get_bone_pose_rotation(e.osso) * extra);
	}
}

void PanoNativo::parar() {
	for (Elo &e : elos) {
		e.x = e.z = e.vx = e.vz = 0.0;
	}
}

PackedFloat64Array PanoNativo::estado() const {
	PackedFloat64Array saida;
	for (const Elo &e : elos) {
		saida.push_back(e.x);
		saida.push_back(e.z);
	}
	return saida;
}
