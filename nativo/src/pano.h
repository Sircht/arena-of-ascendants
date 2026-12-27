#pragma once
// Balanço dos ossos de roupa e cabelo de um herói: mesma mola de arena3d/heroi_visual_3d.gd (_balancar_tecido).

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/skeleton3d.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <vector>

class PanoNativo : public godot::RefCounted {
	GDCLASS(PanoNativo, godot::RefCounted)

	struct Elo {
		int32_t osso;
		double peso, nivel, fase, sinal;
		double x = 0.0, z = 0.0, vx = 0.0, vz = 0.0;
	};
	std::vector<Elo> elos;

protected:
	static void _bind_methods();

public:
	void osso(int64_t indice, double peso, double nivel, double fase, double sinal);
	void passo(godot::Skeleton3D *esqueleto, double dt, double tempo, double alvo_x, double alvo_z, double balanco, double rigidez, double amortecimento, double angulo_max);
	void parar();
	godot::PackedFloat64Array estado() const;   // x, z de cada osso: só para o teste
};
