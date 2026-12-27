#pragma once
// Contas da névoa de guerra, célula por célula. Sem memória própria: recebe as listas do jogo e devolve as novas.
// Mesma conta de arena3d/jogo_base.gd (LoteVisao, _fog_comecar, _fog_concluir, _fog_mexer e _suavizar_fog).

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/rect2.hpp>

class NevoaNativa : public godot::RefCounted {
	GDCLASS(NevoaNativa, godot::RefCounted)

protected:
	static void _bind_methods();

public:
	godot::Array medir(const godot::PackedVector2Array &olhos, const godot::PackedFloat64Array &mirantes, const godot::Array &altos,
			const godot::PackedFloat64Array &grade, const godot::Array &relevo, const godot::Array &estado) const;
	godot::Array comecar(const godot::PackedInt32Array &refazer, godot::PackedByteArray marca, godot::PackedFloat32Array alvo,
			const godot::PackedByteArray &visto, double nunca, double explorado) const;
	godot::Array concluir(const godot::Array &estado, godot::PackedByteArray visto, godot::PackedFloat32Array alvo,
			double raio, double fade_m, double nunca, double explorado) const;
	godot::Array mexer(godot::PackedInt32Array fila, godot::PackedByteArray na_fila, const godot::PackedInt32Array &lista) const;
	godot::Array suavizar(const godot::Array &veu, const godot::PackedFloat32Array &alvo, double k) const;
};
