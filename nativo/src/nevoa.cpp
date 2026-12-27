#include "nevoa.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>

#include <vector>

using namespace godot;

void NevoaNativa::_bind_methods() {
	ClassDB::bind_method(D_METHOD("medir", "olhos", "mirantes", "altos", "grade", "relevo", "estado"), &NevoaNativa::medir);
	ClassDB::bind_method(D_METHOD("comecar", "refazer", "marca", "alvo", "visto", "nunca", "explorado"), &NevoaNativa::comecar);
	ClassDB::bind_method(D_METHOD("concluir", "estado", "visto", "alvo", "raio", "fade_m", "nunca", "explorado"), &NevoaNativa::concluir);
	ClassDB::bind_method(D_METHOD("mexer", "fila", "na_fila", "lista"), &NevoaNativa::mexer);
	ClassDB::bind_method(D_METHOD("suavizar", "veu", "alvo", "k"), &NevoaNativa::suavizar);
}

namespace {

// platôs e rampas: a mesma conta de arena3d/relevo_mapa.gd
struct Relevo {
	bool tem = false;
	PackedFloat32Array h, gx, gz;
	double celula = 1.0, plato = 0.0, beirada = 0.0;
	int64_t cols = 0, lins = 0;

	double altura(double x, double z) const {
		const int64_t i = int64_t(Math::floor(x / celula + cols * 0.5));
		const int64_t j = int64_t(Math::floor(z / celula + lins * 0.5));
		if (i < 0 || j < 0 || i >= cols || j >= lins) {
			return 0.0;
		}
		const int64_t k = j * cols + i;
		return double(h.ptr()[k]) + double(gx.ptr()[k]) * (x - (i + 0.5 - cols * 0.5) * celula) + double(gz.ptr()[k]) * (z - (j + 0.5 - lins * 0.5) * celula);
	}

	bool livre(const Vector2 &de, const Vector2 &alvo) const {
		if (!tem || altura(alvo.x, alvo.y) - altura(de.x, de.y) < plato * 0.5) {
			return true;
		}
		const Vector2 perto = alvo + (de - alvo).limit_length(real_t(beirada));
		return altura(alvo.x, alvo.y) - altura(perto.x, perto.y) > plato * 0.25;
	}
};

// método das lajes: mapa_base.gd, _segmento_cruza_rect
bool cruza(const Vector2 &a, const Vector2 &b, const Rect2 &r) {
	double t0 = 0.0, t1 = 1.0;
	const Vector2 fim = r.get_end();
	for (int eixo = 0; eixo < 2; eixo++) {
		const double ini = a[eixo];
		const double dir = double(b[eixo]) - double(a[eixo]);
		const double lo = r.position[eixo];
		const double hi = fim[eixo];
		if (Math::abs(dir) < 0.0001) {
			if (ini < lo || ini > hi) {
				return false;
			}
		} else {
			double ta = (lo - ini) / dir;
			double tb = (hi - ini) / dir;
			if (ta > tb) {
				SWAP(ta, tb);
			}
			t0 = MAX(t0, ta);
			t1 = MIN(t1, tb);
			if (t0 > t1) {
				return false;
			}
		}
	}
	return true;
}

void por_na_fila(PackedInt32Array &fila, uint8_t *na_fila, int64_t total, const PackedInt32Array &lista) {
	const int32_t *l = lista.ptr();
	for (int64_t n = 0; n < lista.size(); n++) {
		const int32_t i = l[n];
		if (i >= 0 && i < total && na_fila[i] == 0) {
			na_fila[i] = 1;
			fila.push_back(i);
		}
	}
}

} // namespace

// grade: raio, fade, meia largura, meia profundidade, célula, "ninguém vê", "sempre vê", colunas, linhas
Array NevoaNativa::medir(const PackedVector2Array &olhos, const PackedFloat64Array &mirantes, const Array &altos,
		const PackedFloat64Array &grade, const Array &relevo, const Array &estado) const {
	PackedByteArray marca = estado[0];
	PackedInt32Array perto = estado[1];
	PackedFloat32Array dist_vis = estado[2];
	PackedFloat32Array dist_olho = estado[3];
	const double raio = grade[0], fade_m = grade[1], meia_l = grade[2], meio_p = grade[3], celula = grade[4], ninguem = grade[5], sempre = grade[6];
	const int64_t cols = int64_t(grade[7]), lins = int64_t(grade[8]);
	ERR_FAIL_COND_V(marca.size() < cols * lins || dist_vis.size() < cols * lins || dist_olho.size() < cols * lins, estado);
	Relevo chao;
	if (relevo.size() == 8) {
		chao.tem = true;
		chao.h = relevo[0];
		chao.gx = relevo[1];
		chao.gz = relevo[2];
		chao.celula = relevo[3];
		chao.cols = relevo[4];
		chao.lins = relevo[5];
		chao.plato = relevo[6];
		chao.beirada = relevo[7];
	}
	uint8_t *mk = marca.ptrw();
	float *dv = dist_vis.ptrw();
	float *dol = dist_olho.ptrw();
	const double alcance = raio + fade_m * 0.5;
	const double claro = raio - MAX(0.1, fade_m) * 0.5;
	std::vector<Rect2> paredes;
	for (int64_t o = 0; o < olhos.size(); o++) {
		const Vector2 olho = olhos[o];
		const double raio_mirante = mirantes[o];
		const double longe = MAX(alcance, raio_mirante);
		const Rect2 volta = Rect2(olho, Vector2()).grow(real_t(raio));
		paredes.clear();
		for (int64_t n = 0; n < altos.size(); n++) {
			const Rect2 r = altos[n];
			if (volta.intersects(r)) {
				paredes.push_back(r.grow(real_t(-0.04)));
			}
		}
		const int64_t c0 = MAX(int64_t(0), int64_t((olho.x - longe + meia_l) / celula));
		const int64_t c1 = MIN(cols - 1, int64_t((olho.x + longe + meia_l) / celula));
		const int64_t l0 = MAX(int64_t(0), int64_t((olho.y - longe + meio_p) / celula));
		const int64_t l1 = MIN(lins - 1, int64_t((olho.y + longe + meio_p) / celula));
		for (int64_t l = l0; l <= l1; l++) {
			const double y = -meio_p + (l + 0.5) * celula;
			for (int64_t c = c0; c <= c1; c++) {
				const int64_t i = l * cols + c;
				if (mk[i] == 0) {
					mk[i] = 1;
					perto.push_back(int32_t(i));
					dv[i] = float(ninguem);
					dol[i] = float(ninguem);
				}
				const Vector2 centro(real_t(-meia_l + (c + 0.5) * celula), real_t(y));
				const double d = olho.distance_to(centro);
				if (d < dol[i]) {
					dol[i] = float(d);
				}
				const double ja = dv[i];
				if (ja <= d || ja <= claro) {
					continue;
				}
				bool livre = d < sempre;
				if (!livre && d <= raio) {
					livre = true;
					const Rect2 caixa = Rect2(olho, Vector2()).expand(centro);
					for (const Rect2 &parede : paredes) {
						if (caixa.intersects(parede) && cruza(olho, centro, parede)) {
							livre = false;
							break;
						}
					}
					if (livre && chao.tem) {
						livre = chao.livre(olho, centro);
					}
				}
				if (livre) {
					dv[i] = float(d);
				} else if (d <= raio_mirante) {
					mk[i] = 2;
				}
			}
		}
	}
	return Array::make(marca, perto, dist_vis, dist_olho);
}

// as células do passo anterior voltam ao véu de base
Array NevoaNativa::comecar(const PackedInt32Array &refazer, PackedByteArray marca, PackedFloat32Array alvo, const PackedByteArray &visto,
		double nunca, double explorado) const {
	uint8_t *mk = marca.ptrw();
	float *al = alvo.ptrw();
	const uint8_t *vi = visto.ptr();
	const int64_t total = MIN(MIN(marca.size(), alvo.size()), visto.size());
	const int32_t *l = refazer.ptr();
	for (int64_t n = 0; n < refazer.size(); n++) {
		const int32_t i = l[n];
		if (i >= 0 && i < total) {
			mk[i] = 0;
			al[i] = float(vi[i] == 1 ? explorado : nunca);
		}
	}
	return Array::make(marca, alvo);
}

// estado: o que medir() devolve
Array NevoaNativa::concluir(const Array &estado, PackedByteArray visto, PackedFloat32Array alvo, double raio, double fade_m,
		double nunca, double explorado) const {
	const PackedByteArray marca = estado[0];
	const PackedInt32Array perto = estado[1];
	const PackedFloat32Array dist_vis = estado[2];
	const PackedFloat32Array dist_olho = estado[3];
	const double ninguem = estado[4];
	const double alcance = raio + fade_m * 0.5;
	const double metade = MAX(0.1, fade_m) * 0.5;
	uint8_t *vi = visto.ptrw();
	float *al = alvo.ptrw();
	const int32_t *l = perto.ptr();
	for (int64_t n = 0; n < perto.size(); n++) {
		const int32_t i = l[n];
		const double dv = dist_vis.ptr()[i];
		if (dv < ninguem) {
			vi[i] = 1;
			al[i] = float(explorado * Math::smoothstep(raio - metade, raio + metade, dv));
		} else if (marca.ptr()[i] == 2) {
			vi[i] = 1;
			al[i] = 0.0f;
		} else {
			const double base = vi[i] == 1 ? explorado : nunca;
			const double dol = dist_olho.ptr()[i];
			al[i] = float(dol > raio ? Math::lerp(explorado, base, Math::smoothstep(raio, alcance, dol)) : base);
		}
	}
	return Array::make(visto, alvo);
}

Array NevoaNativa::mexer(PackedInt32Array fila, PackedByteArray na_fila, const PackedInt32Array &lista) const {
	por_na_fila(fila, na_fila.ptrw(), na_fila.size(), lista);
	return Array::make(fila, na_fila);
}

// veu: alfa, mostrado, na fila, bytes da imagem, fila, mexidas. Devolve os mesmos seis, já andados.
Array NevoaNativa::suavizar(const Array &veu, const PackedFloat32Array &alvo, double k) const {
	PackedFloat32Array alfa = veu[0];
	PackedFloat32Array mostrado = veu[1];
	PackedByteArray na_fila = veu[2];
	PackedByteArray bytes = veu[3];
	const PackedInt32Array fila = veu[4];
	const PackedInt32Array antes_mexidas = veu[5];
	PackedInt32Array ainda;
	PackedInt32Array mexidas;
	float *af = alfa.ptrw();
	float *mo = mostrado.ptrw();
	uint8_t *nf = na_fila.ptrw();
	uint8_t *by = bytes.ptrw();
	const float *al = alvo.ptr();
	for (int64_t n = 0; n < antes_mexidas.size(); n++) {
		const int64_t i = antes_mexidas.ptr()[n];
		by[i * 4] = by[i * 4 + 3];
	}
	for (int64_t n = 0; n < fila.size(); n++) {
		const int32_t i = fila.ptr()[n];
		const double fim = al[i];
		double a = Math::lerp(double(af[i]), fim, k);
		const bool chegou = Math::abs(a - fim) < 0.002;
		if (chegou) {
			a = fim;
			nf[i] = 0;
		} else {
			ainda.push_back(i);
		}
		af[i] = float(a);
		const double antes = mo[i];
		if (Math::abs(a - antes) > 0.004 || (chegou && a != antes)) {
			mo[i] = float(a);
			by[int64_t(i) * 4 + 3] = uint8_t(CLAMP(int64_t(a * 255.0), int64_t(0), int64_t(255)));
			mexidas.push_back(i);
		}
	}
	return Array::make(alfa, mostrado, na_fila, bytes, ainda, mexidas);
}
