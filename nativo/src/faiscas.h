#pragma once
// Faíscas e partículas dos golpes: mesma conta de mundo/fx.gd (_passo_partes e _desenhar_partes), em C++.
// Mudou uma, muda a outra: ferramentas/testes/teste_faiscas_nativas.gd compara as duas.

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/color.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/rid.hpp>
#include <vector>

class FaiscasNativas : public godot::RefCounted {
	GDCLASS(FaiscasNativas, godot::RefCounted)

	struct Parte {
		double x, y, vx, vy, t, vida, tamanho, gravidade;
		godot::Color cor;
		bool risco;
	};
	std::vector<Parte> partes;
	godot::PackedVector2Array pontos, uvs;
	godot::PackedColorArray cores;
	godot::PackedInt32Array indices;

	void montar();

protected:
	static void _bind_methods();

public:
	void adicionar(double x, double y, double vx, double vy, double vida, const godot::Color &cor, double tamanho, double gravidade, bool risco);
	void passo(double dt);
	void desenhar(const godot::RID &item, const godot::RID &disco);
	void limpar();
	int64_t quantas() const;
	godot::PackedFloat64Array estado() const;   // x, y, vx, vy, t de cada uma: só para o teste
	godot::PackedVector2Array malha();          // vértices do último desenho: só para o teste
};
