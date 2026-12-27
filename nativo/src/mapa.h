#pragma once
// Perguntas aos obstáculos do mapa (lista de Rect2 em pixels da simulação). Sem memória própria: quem chama passa a
// lista atual, então mapa trocado no meio nunca fica velho aqui. Mesma conta de nucleo/bot.gd e main.gd.

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/vector3.hpp>

class MapaNativo : public godot::RefCounted {
	GDCLASS(MapaNativo, godot::RefCounted)

protected:
	static void _bind_methods();

public:
	godot::Array perto(const godot::Array &obstaculos, const godot::Rect2 &caixa) const;
	int64_t dentro(const godot::Array &obstaculos, const godot::Vector2 &ponto, double folga, int64_t desde) const;
	bool linha(const godot::Array &obstaculos, const godot::Array &paredes, const godot::Rect2 &arena, const godot::Vector2 &a, const godot::Vector2 &b, double folga) const;
	godot::Vector3 desvio(const godot::Array &obstaculos, const godot::Array &paredes, const godot::Rect2 &arena, const godot::Vector2 &pos, const godot::Vector2 &base, double ate, double lado, double folga) const;
	bool apertado(const godot::Array &obstaculos, const godot::Vector2 &ponto, double folga) const;
};
