#include "faiscas.h"

#include <algorithm>
#include <cmath>
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/core/class_db.hpp>

using namespace godot;

// a imagem do disco (mundo/fx.gd, DISCO_LADO) tem 1 pixel de folga em volta
static const double FOLGA_DISCO = 64.0 / 62.0;

void FaiscasNativas::_bind_methods() {
	ClassDB::bind_method(D_METHOD("adicionar", "x", "y", "vx", "vy", "vida", "cor", "tamanho", "gravidade", "risco"), &FaiscasNativas::adicionar);
	ClassDB::bind_method(D_METHOD("passo", "dt"), &FaiscasNativas::passo);
	ClassDB::bind_method(D_METHOD("desenhar", "item", "disco"), &FaiscasNativas::desenhar);
	ClassDB::bind_method(D_METHOD("limpar"), &FaiscasNativas::limpar);
	ClassDB::bind_method(D_METHOD("quantas"), &FaiscasNativas::quantas);
	ClassDB::bind_method(D_METHOD("estado"), &FaiscasNativas::estado);
	ClassDB::bind_method(D_METHOD("malha"), &FaiscasNativas::malha);
}

void FaiscasNativas::adicionar(double x, double y, double vx, double vy, double vida, const Color &cor, double tamanho, double gravidade, bool risco) {
	partes.push_back({ x, y, vx, vy, 0.0, vida, tamanho, gravidade, cor, risco });
}

void FaiscasNativas::passo(double dt) {
	const double freio = std::pow(0.12, dt);
	for (Parte &p : partes) {
		p.t += dt;
		p.x += p.vx * dt;
		p.y += p.vy * dt;
		p.vy += p.gravidade * dt;
		p.vx *= freio;
		if (p.gravidade == 0.0) {
			p.vy *= freio;
		}
	}
	partes.erase(std::remove_if(partes.begin(), partes.end(), [](const Parte &p) { return !(p.t < p.vida); }), partes.end());
}

// Tudo numa malha só: 1 disco = 1 quadrado com a imagem inteira; o risco usa o meio da imagem, que é branco.
void FaiscasNativas::montar() {
	int64_t quadrados = 0;
	for (const Parte &p : partes) {
		quadrados += p.risco ? 1 : 3;
	}
	pontos.resize(quadrados * 4);
	uvs.resize(quadrados * 4);
	cores.resize(quadrados * 4);
	const int64_t antes = indices.size();
	indices.resize(quadrados * 6);
	if (indices.size() > antes) {
		int32_t *id = indices.ptrw();
		for (int64_t q = antes / 6; q < quadrados; q++) {
			const int32_t v = int32_t(q * 4);
			const int32_t ordem[6] = { v, v + 1, v + 2, v, v + 2, v + 3 };
			std::copy(ordem, ordem + 6, id + q * 6);
		}
	}
	Vector2 *pt = pontos.ptrw();
	Vector2 *uv = uvs.ptrw();
	Color *cr = cores.ptrw();
	auto fecha = [&](const Color &c) {
		for (int k = 0; k < 4; k++) {
			cr[k] = c;
		}
		pt += 4;
		uv += 4;
		cr += 4;
	};
	auto disco = [&](const Vector2 &meio, double raio, const Color &c) {
		const real_t r = real_t(raio * FOLGA_DISCO);
		pt[0] = meio + Vector2(-r, -r);
		pt[1] = meio + Vector2(r, -r);
		pt[2] = meio + Vector2(r, r);
		pt[3] = meio + Vector2(-r, r);
		uv[0] = Vector2(0, 0);
		uv[1] = Vector2(1, 0);
		uv[2] = Vector2(1, 1);
		uv[3] = Vector2(0, 1);
		fecha(c);
	};
	for (const Parte &p : partes) {
		const double k = 1.0 - p.t / p.vida;
		Color c = p.cor;
		c.a = float(k);
		const Vector2 meio(real_t(p.x), real_t(p.y));
		if (p.risco) {
			const Vector2 v = Vector2(real_t(p.vx), real_t(p.vy)) * real_t(0.03);
			const Vector2 lado = v.orthogonal().normalized();   // risco de 2 px: 1 para cada lado
			pt[0] = meio - v + lado;
			pt[1] = meio + lado;
			pt[2] = meio - lado;
			pt[3] = meio - v - lado;
			for (int i = 0; i < 4; i++) {
				uv[i] = Vector2(0.5, 0.5);
			}
			fecha(c);
		} else {
			const double rr = std::max(1.2, p.tamanho * (0.45 + 0.55 * k));
			disco(meio, rr * 2.0, Color(c.r, c.g, c.b, c.a * 0.16f));
			disco(meio, rr, c);
			disco(meio - Vector2(real_t(rr * 0.25), real_t(rr * 0.3)), rr * 0.42, Color(1, 1, 1, c.a * 0.9f));
		}
	}
}

void FaiscasNativas::desenhar(const RID &item, const RID &disco) {
	if (partes.empty()) {
		return;
	}
	montar();
	RenderingServer::get_singleton()->canvas_item_add_triangle_array(item, indices, pontos, cores, uvs, PackedInt32Array(), PackedFloat32Array(), disco);
}

void FaiscasNativas::limpar() {
	partes.clear();
}

int64_t FaiscasNativas::quantas() const {
	return int64_t(partes.size());
}

PackedFloat64Array FaiscasNativas::estado() const {
	PackedFloat64Array saida;
	for (const Parte &p : partes) {
		for (double v : { p.x, p.y, p.vx, p.vy, p.t }) {
			saida.push_back(v);
		}
	}
	return saida;
}

PackedVector2Array FaiscasNativas::malha() {
	montar();
	return pontos;
}
