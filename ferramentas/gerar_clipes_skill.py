#!/usr/bin/env python3
# Regra de Christopher (16/12/2026): tecido fluido, animacao condizente com
# cada skill, mao virada certo e arma segurada certo.
#
# Este gerador pega os GLBs rigados de Valeron, Brom, Nyxar e Vesper, que so
# tinham idle/walk/run/attack/dash, e adiciona um clipe proprio por skill
# (Q, E, ult e variantes de combo), montado de poses reais dos clipes
# existentes com rotacoes extras autorais por osso. Nenhuma geometria muda,
# entao mao e arma continuam exatamente onde o modelo ja segurava certo.
# Atlas nao e tocado (aprovado perfeito) e Aion nao e duplicado (polimento
# em frente paralela). Lyra e Thalion nao tem GLB rigado nesta fonte local.
#
# Uso: python3 gerar_clipes_skill.py <pasta_com_glbs> <pasta_saida_pacote>
import json, math, os, struct, sys
import numpy as np

DT = {5120: 'i1', 5121: 'u1', 5122: 'i2', 5123: 'u2', 5125: 'u4', 5126: 'f4'}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def load(p):
    d = open(p, 'rb').read()
    ln = struct.unpack('<I', d[12:16])[0]
    g = json.loads(d[20:20 + ln])
    off = 20 + ln
    bln = struct.unpack('<I', d[off:off + 4])[0]
    return g, bytearray(d[off + 8:off + 8 + bln])


def acc(g, buf, i):
    a = g['accessors'][i]
    bv = g['bufferViews'][a['bufferView']]
    dt = np.dtype(DT[a['componentType']])
    n = NC[a['type']]
    arr = np.frombuffer(bytes(buf), dtype=dt, count=a['count'] * n,
                        offset=bv.get('byteOffset', 0) + a.get('byteOffset', 0))
    return arr.reshape(a['count'], n).astype(np.float64)


def qaxis(axis, deg):
    a = math.radians(deg) / 2
    s = math.sin(a)
    return {'x': [s, 0, 0, math.cos(a)], 'y': [0, s, 0, math.cos(a)],
            'z': [0, 0, s, math.cos(a)]}[axis]


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return [aw * bx + ax * bw + ay * bz - az * by,
            aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw,
            aw * bw - ax * bx - ay * by - az * bz]


def slerp(a, b, f):
    a = np.array(a, float); b = np.array(b, float)
    a /= np.linalg.norm(a); b /= np.linalg.norm(b)
    d = float(np.dot(a, b))
    if d < 0:
        b = -b; d = -d
    if d > 0.9995:
        q = a + f * (b - a)
        return q / np.linalg.norm(q)
    th = math.acos(min(1, d))
    return (math.sin((1 - f) * th) * a + math.sin(f * th) * b) / math.sin(th)


def sample(times, vals, t, path):
    if t <= times[0]:
        return vals[0]
    if t >= times[-1]:
        return vals[-1]
    i = int(np.searchsorted(times, t)) - 1
    f = (t - times[i]) / (times[i + 1] - times[i])
    if path == 'rotation':
        return slerp(vals[i], vals[i + 1], f)
    return vals[i] * (1 - f) + vals[i + 1] * f


# Pose-chave: (tempo, clipe_fonte, tempo_fonte, extras)
# extras: osso -> [(eixo, graus), ...]; '_trans': {osso: [dx, dy, dz]}
def K(t, src, st, spec=None):
    return (t, src, st, spec or {})


CAPA = lambda deg: {b: [('x', deg)] for b in
                    ('capeC_1', 'capeL_1', 'capeR_1', 'capeC_2', 'capeL_2', 'capeR_2')}

CLIPES = {
    'valeron': {
        # Combo 2: corte de volta, tronco girando para o outro lado.
        'attack2': [
            K(0.00, 'attack', 0.62, {'chest': [('y', -38)], 'hips': [('y', -18)]}),
            K(0.16, 'attack', 0.45, {'chest': [('y', -20)]}),
            K(0.34, 'attack', 0.57, {'chest': [('y', 30)], 'hips': [('y', 16)], **CAPA(-14)}),
            K(0.48, 'attack', 0.75, {'chest': [('y', 18)]}),
            K(0.62, 'idle', 0.50, {}),
        ],
        # Combo 3: espada por cima da cabeca e descida pesada.
        'attack3final': [
            K(0.00, 'idle', 0.50, {}),
            K(0.20, 'idle', 0.50, {'upper_arm.R': [('z', -38)], 'forearm.R': [('x', -24)],
                                   'chest': [('x', -18)], '_trans': {'hips': [0, -0.07, 0]}}),
            K(0.34, 'idle', 0.50, {'upper_arm.R': [('z', -52)], 'forearm.R': [('x', -30)],
                                   'chest': [('x', -24)], 'head': [('x', 10)],
                                   '_trans': {'hips': [0, -0.10, 0]}}),
            K(0.46, 'attack', 0.57, {'chest': [('x', 38)], 'upper_arm.R': [('x', -30)],
                                     '_trans': {'hips': [0, -0.13, 0]}, **CAPA(-20)}),
            K(0.60, 'attack', 0.75, {'chest': [('x', 26)], '_trans': {'hips': [0, -0.09, 0]}}),
            K(0.78, 'idle', 0.50, {}),
        ],
        # Q Golpe Sismico: levanta, segura, crava a espada no chao.
        'q_sismico': [
            K(0.00, 'idle', 0.50, {}),
            K(0.22, 'idle', 0.50, {'upper_arm.R': [('z', -45)], 'upper_arm.L': [('z', 30)],
                                   'forearm.R': [('x', -28)], 'chest': [('x', -20)],
                                   '_trans': {'hips': [0, -0.06, 0]}}),
            K(0.40, 'idle', 0.50, {'upper_arm.R': [('z', -58)], 'upper_arm.L': [('z', 38)],
                                   'forearm.R': [('x', -34)], 'chest': [('x', -26)],
                                   'head': [('x', 12)], '_trans': {'hips': [0, -0.11, 0]}}),
            K(0.55, 'attack', 0.57, {'chest': [('x', 46)], 'upper_arm.R': [('x', -38)],
                                     'upper_arm.L': [('x', -20)],
                                     '_trans': {'hips': [0, -0.17, 0]}, **CAPA(-26)}),
            K(0.70, 'attack', 0.75, {'chest': [('x', 40)], '_trans': {'hips': [0, -0.15, 0]}}),
            K(0.95, 'idle', 0.50, {}),
        ],
        # E Guarda de Ferro: espada vertical na frente do corpo, em loop.
        'guarda': [
            K(0.00, 'idle', 0.50, {'chest': [('y', 26)], 'upper_arm.R': [('z', -16)],
                                   'forearm.R': [('x', -58)], 'hand.R': [('x', -18)],
                                   'upper_arm.L': [('z', 34)], 'forearm.L': [('x', -42)],
                                   'head': [('y', -14)], '_trans': {'hips': [0, -0.05, 0]}}),
            K(0.50, 'idle', 0.90, {'chest': [('y', 30)], 'upper_arm.R': [('z', -20)],
                                   'forearm.R': [('x', -62)], 'hand.R': [('x', -18)],
                                   'upper_arm.L': [('z', 38)], 'forearm.L': [('x', -46)],
                                   'head': [('y', -16)], '_trans': {'hips': [0, -0.07, 0]}}),
            K(1.00, 'idle', 0.50, {'chest': [('y', 26)], 'upper_arm.R': [('z', -16)],
                                   'forearm.R': [('x', -58)], 'hand.R': [('x', -18)],
                                   'upper_arm.L': [('z', 34)], 'forearm.L': [('x', -42)],
                                   'head': [('y', -14)], '_trans': {'hips': [0, -0.05, 0]}}),
        ],
        # Ult Quebra-Terra: agacha, salta com a espada no alto, esmaga.
        'ult_quebra': [
            K(0.00, 'idle', 0.50, {'_trans': {'hips': [0, -0.12, 0]}, 'chest': [('x', 16)]}),
            K(0.22, 'idle', 0.50, {'upper_arm.R': [('z', -55)], 'chest': [('x', -16)],
                                   '_trans': {'hips': [0, 0.42, 0]}, **CAPA(-24)}),
            K(0.44, 'idle', 0.50, {'upper_arm.R': [('z', -62)], 'forearm.R': [('x', -30)],
                                   'chest': [('x', -20)], 'head': [('x', 10)],
                                   '_trans': {'hips': [0, 0.58, 0]}, **CAPA(-30)}),
            K(0.68, 'attack', 0.57, {'chest': [('x', 48)], 'upper_arm.R': [('x', -40)],
                                     '_trans': {'hips': [0, -0.18, 0]}, **CAPA(-28)}),
            K(0.88, 'attack', 0.75, {'chest': [('x', 34)], '_trans': {'hips': [0, -0.12, 0]}}),
            K(1.15, 'idle', 0.50, {}),
        ],
    },
    'brom': {
        # Basico pesado: martelo por cima, descida com o corpo todo.
        'attack2': [
            K(0.00, 'idle', 0.50, {}),
            K(0.24, 'idle', 0.50, {'upper_arm.R': [('z', -42)], 'forearm.R': [('x', -26)],
                                   'chest': [('x', -20)], '_trans': {'hips': [0, -0.06, 0]}}),
            K(0.38, 'idle', 0.50, {'upper_arm.R': [('z', -55)], 'forearm.R': [('x', -32)],
                                   'chest': [('x', -26)], '_trans': {'hips': [0, -0.09, 0]}}),
            K(0.50, 'attack', 0.75, {'chest': [('x', 40)], '_trans': {'hips': [0, -0.13, 0]}}),
            K(0.66, 'attack', 1.00, {'chest': [('x', 28)], '_trans': {'hips': [0, -0.09, 0]}}),
            K(0.85, 'idle', 0.50, {}),
        ],
        # Q Terremoto: as duas maos levantam, martelo cravado no chao.
        'q_terremoto': [
            K(0.00, 'idle', 0.50, {}),
            K(0.26, 'idle', 0.50, {'upper_arm.R': [('z', -50)], 'upper_arm.L': [('z', 52)],
                                   'forearm.R': [('x', -30)], 'chest': [('x', -24)],
                                   'head': [('x', 12)], '_trans': {'hips': [0, -0.08, 0]}}),
            K(0.42, 'idle', 0.50, {'upper_arm.R': [('z', -62)], 'upper_arm.L': [('z', 62)],
                                   'forearm.R': [('x', -36)], 'chest': [('x', -30)],
                                   '_trans': {'hips': [0, -0.12, 0]}}),
            K(0.56, 'attack', 0.75, {'chest': [('x', 48)], 'upper_arm.L': [('x', -34)],
                                     '_trans': {'hips': [0, -0.18, 0]}}),
            K(0.74, 'attack', 1.00, {'chest': [('x', 42)], '_trans': {'hips': [0, -0.16, 0]}}),
            K(0.95, 'idle', 0.50, {}),
        ],
        # E Rugido: peito aberto, cabeca para tras, bracos abertos, barba voa.
        'rugido': [
            K(0.00, 'idle', 0.50, {'_trans': {'hips': [0, -0.08, 0]}, 'chest': [('x', 12)]}),
            K(0.22, 'idle', 0.50, {'chest': [('x', -12)], 'head': [('x', -16)],
                                   'upper_arm.R': [('z', 30)], 'upper_arm.L': [('z', -30)],
                                   'beardC_1': [('x', -22)], 'beardL_1': [('x', -18)],
                                   'beardR_1': [('x', -18)], 'hair_1': [('x', -14)]}),
            K(0.45, 'idle', 0.70, {'chest': [('x', -15)], 'head': [('x', -20)],
                                   'upper_arm.R': [('z', 36)], 'upper_arm.L': [('z', -36)],
                                   'beardC_1': [('x', -28)], 'beardL_1': [('x', -22)],
                                   'beardR_1': [('x', -22)], 'hair_1': [('x', -18)]}),
            K(0.80, 'idle', 0.50, {}),
        ],
        # Ult Colosso de Furia: agacha, salta, esmaga, levanta rugindo.
        'ult_colosso': [
            K(0.00, 'idle', 0.50, {'_trans': {'hips': [0, -0.14, 0]}, 'chest': [('x', 18)]}),
            K(0.24, 'idle', 0.50, {'upper_arm.R': [('z', -48)], 'upper_arm.L': [('z', 48)],
                                   'chest': [('x', -16)], '_trans': {'hips': [0, 0.40, 0]}}),
            K(0.44, 'idle', 0.50, {'upper_arm.R': [('z', -56)], 'upper_arm.L': [('z', 56)],
                                   'chest': [('x', -20)], '_trans': {'hips': [0, 0.55, 0]}}),
            K(0.62, 'attack', 0.75, {'chest': [('x', 50)], '_trans': {'hips': [0, -0.18, 0]}}),
            K(0.86, 'idle', 0.50, {'chest': [('x', -13)], 'head': [('x', -17)],
                                   'upper_arm.R': [('z', 32)], 'upper_arm.L': [('z', -32)],
                                   'beardC_1': [('x', -24)]}),
            K(1.10, 'idle', 0.50, {}),
        ],
    },
    'nyxar': {
        # Q Corrente de Almas: as duas maos abertas puxam a corrente.
        'q_corrente': [
            K(0.00, 'idle', 0.50, {}),
            K(0.20, 'idle', 0.50, {'upper_arm.R': [('x', -38)], 'upper_arm.L': [('z', 28)],
                                   'forearm.R': [('x', -46)], 'forearm.L': [('x', -46)],
                                   'chest': [('x', 10)], 'head': [('x', 6)]}),
            K(0.42, 'idle', 0.50, {'upper_arm.R': [('x', -46)], 'upper_arm.L': [('z', 36)],
                                   'forearm.R': [('x', -58)], 'forearm.L': [('x', -58)],
                                   'chest': [('x', 14)]}),
            K(0.58, 'idle', 0.50, {'upper_arm.R': [('x', -8)], 'upper_arm.L': [('z', 10)],
                                   'forearm.R': [('x', -86)], 'forearm.L': [('x', -86)],
                                   'chest': [('x', -10)], 'head': [('x', -8)], **CAPA(-18)}),
            K(0.80, 'idle', 0.50, {}),
        ],
        # E Passo Sombrio e Shift Nevoa: some girando, capa envolve o corpo.
        'e_passo': [
            K(0.00, 'idle', 0.50, {}),
            K(0.14, 'dash', 0.25, {'hips': [('y', 70)], 'chest': [('x', 22)],
                                   '_trans': {'hips': [0, -0.10, 0]}, **CAPA(-22)}),
            K(0.28, 'dash', 0.35, {'hips': [('y', 180)], 'chest': [('x', 28)],
                                   '_trans': {'hips': [0, -0.14, 0]}, **CAPA(-30)}),
            K(0.42, 'dash', 0.45, {'hips': [('y', 290)], 'chest': [('x', 16)],
                                   '_trans': {'hips': [0, -0.06, 0]}, **CAPA(-20)}),
            K(0.55, 'idle', 0.50, {'hips': [('y', 360)]}),
        ],
        # Ult Eclipse: bracos abertos para o ceu, orbe no alto, capa e cabelo voam.
        'ult_eclipse': [
            K(0.00, 'idle', 0.50, {'_trans': {'hips': [0, -0.08, 0]}, 'chest': [('x', 14)]}),
            K(0.30, 'idle', 0.50, {'upper_arm.R': [('z', 34), ('x', -24)],
                                   'upper_arm.L': [('z', 48)],
                                   'chest': [('x', -10)], 'head': [('x', -14)], **CAPA(-24)}),
            K(0.55, 'idle', 0.70, {'upper_arm.R': [('z', 44), ('x', -32)],
                                   'upper_arm.L': [('z', 60)],
                                   'chest': [('x', -13)], 'head': [('x', -18)],
                                   '_trans': {'hips': [0, 0.06, 0]}, **CAPA(-32)}),
            K(0.85, 'idle', 0.90, {'upper_arm.R': [('z', 38), ('x', -28)],
                                   'upper_arm.L': [('z', 52)],
                                   'chest': [('x', -11)], 'head': [('x', -15)], **CAPA(-26)}),
            K(1.20, 'idle', 0.50, {}),
        ],
    },
    'vesper': {
        # Q Corte em X: dois cortes diagonais cruzando as adagas na frente.
        'q_corte_x': [
            K(0.00, 'idle', 0.50, {'chest': [('y', -30)], 'upper_arm.R': [('z', -44)],
                                   'forearm.R': [('x', -30)]}),
            K(0.18, 'attack', 0.44, {'chest': [('y', 34)], 'hips': [('y', 18)],
                                     'upper_arm.R': [('x', -34)], 'forearm.L': [('x', -44)],
                                     **CAPA(-16)}),
            K(0.34, 'idle', 0.50, {'chest': [('y', 30)], 'upper_arm.L': [('z', 44)],
                                   'forearm.L': [('x', -30)]}),
            K(0.50, 'attack', 0.66, {'chest': [('y', -36)], 'hips': [('y', -18)],
                                     'upper_arm.L': [('x', -34)], 'forearm.R': [('x', -44)],
                                     **CAPA(-16)}),
            K(0.72, 'idle', 0.50, {}),
        ],
        # E Marca da Morte: aponta a adaga para o alvo, corpo de lado.
        'e_marca': [
            K(0.00, 'idle', 0.50, {}),
            K(0.16, 'idle', 0.50, {'chest': [('y', 24)], 'upper_arm.R': [('z', 52)],
                                   'forearm.R': [('x', -8)], 'hand.R': [('x', -10)],
                                   'upper_arm.L': [('x', 20)], 'head': [('y', -18), ('z', 8)]}),
            K(0.34, 'idle', 0.60, {'chest': [('y', 28)], 'upper_arm.R': [('z', 60)],
                                   'forearm.R': [('x', -6)], 'hand.R': [('x', -10)],
                                   'upper_arm.L': [('x', 24)], 'head': [('y', -22), ('z', 10)]}),
            K(0.50, 'idle', 0.50, {}),
        ],
        # Ult Danca das Laminas: gira o corpo inteiro com as adagas abertas.
        'ult_danca': [
            K(0.00, 'idle', 0.50, {'_trans': {'hips': [0, -0.08, 0]}}),
            K(0.20, 'attack', 0.44, {'hips': [('y', 110)], 'upper_arm.R': [('z', -52)],
                                     'upper_arm.L': [('z', 52)], **CAPA(-26)}),
            K(0.42, 'attack', 0.66, {'hips': [('y', 220)], 'upper_arm.R': [('z', -58)],
                                     'upper_arm.L': [('z', 58)],
                                     '_trans': {'hips': [0, 0.05, 0]}, **CAPA(-32)}),
            K(0.64, 'attack', 0.44, {'hips': [('y', 330)], 'upper_arm.R': [('x', -40)],
                                     'upper_arm.L': [('x', -40)], **CAPA(-24)}),
            K(0.84, 'idle', 0.50, {'hips': [('y', 360)], 'chest': [('x', 18)],
                                   '_trans': {'hips': [0, -0.10, 0]}}),
            K(1.05, 'idle', 0.50, {}),
        ],
    },
}


def pose_em(g, buf, anim, t):
    """TRS local de todos os nos no tempo t do clipe fonte."""
    nomes = [n.get('name', '') for n in g['nodes']]
    fonte = next(a for a in g['animations'] if a['name'] == anim)
    canais = {}
    for c in fonte['channels']:
        s = fonte['samplers'][c['sampler']]
        canais[(c['target']['node'], c['target']['path'])] = (
            acc(g, buf, s['input'])[:, 0], acc(g, buf, s['output']))
    pose = {}
    for i, n in enumerate(g['nodes']):
        tr = list(n.get('translation', [0, 0, 0]))
        ro = list(n.get('rotation', [0, 0, 0, 1]))
        sc = list(n.get('scale', [1, 1, 1]))
        for path in ('translation', 'rotation', 'scale'):
            if (i, path) in canais:
                v = sample(canais[(i, path)][0], canais[(i, path)][1], t, path)
                if path == 'translation':
                    tr = list(v)
                elif path == 'rotation':
                    ro = list(v)
                else:
                    sc = list(v)
        pose[nomes[i]] = (tr, ro, sc)
    return pose


def aplicar_extra(pose, spec):
    for osso, rots in spec.items():
        if osso == '_trans' or osso not in pose:
            continue
        q = [0, 0, 0, 1]
        for eixo, graus in rots:
            q = qmul(q, qaxis(eixo, graus))
        tr, ro, sc = pose[osso]
        pose[osso] = (tr, qmul(ro, q), sc)
    for osso, off in spec.get('_trans', {}).items():
        if osso in pose:
            tr, ro, sc = pose[osso]
            pose[osso] = ([tr[k] + off[k] for k in range(3)], ro, sc)
    return pose


def adicionar_clipe(g, buf, nome, chaves):
    """Acrescenta animacao ao GLB, dados novos no fim do buffer binario."""
    ossos = [g['nodes'][j].get('name', '') for j in g['skins'][0]['joints']]
    tempos = np.array([k[0] for k in chaves], dtype=np.float32)
    poses = [aplicar_extra(pose_em(g, buf, k[1], k[2]), k[3]) for k in chaves]

    def novo_acessor(dados, tipo):
        bruto = np.array(dados, dtype=np.float32).tobytes()
        while len(buf) % 4:
            buf.append(0)
        off = len(buf)
        buf.extend(bruto)
        g['bufferViews'].append({'buffer': 0, 'byteOffset': off, 'byteLength': len(bruto)})
        arr = np.array(dados, dtype=np.float32)
        g['accessors'].append({
            'bufferView': len(g['bufferViews']) - 1, 'componentType': 5126,
            'count': len(arr), 'type': tipo,
            'min': arr.min(axis=0).tolist() if arr.ndim > 1 else [float(arr.min())],
            'max': arr.max(axis=0).tolist() if arr.ndim > 1 else [float(arr.max())]})
        return len(g['accessors']) - 1

    entrada = novo_acessor(tempos.reshape(-1, 1), 'SCALAR')
    samplers, channels = [], []
    indice_no = {n.get('name', ''): i for i, n in enumerate(g['nodes'])}
    for osso in ossos:
        for caminho, pos, tipo in (('translation', 0, 'VEC3'), ('rotation', 1, 'VEC4'),
                                   ('scale', 2, 'VEC3')):
            valores = [p[osso][pos] for p in poses]
            saida = novo_acessor(valores, tipo)
            samplers.append({'input': entrada, 'output': saida, 'interpolation': 'LINEAR'})
            channels.append({'sampler': len(samplers) - 1,
                             'target': {'node': indice_no[osso], 'path': caminho}})
    g['animations'] = [a for a in g['animations'] if a['name'] != nome]
    g['animations'].append({'name': nome, 'samplers': samplers, 'channels': channels})
    g['buffers'][0]['byteLength'] = len(buf)


def gravar(g, buf, caminho):
    js = json.dumps(g, separators=(',', ':')).encode()
    while len(js) % 4:
        js += b' '
    while len(buf) % 4:
        buf.append(0)
    total = 12 + 8 + len(js) + 8 + len(buf)
    with open(caminho, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, total))
        f.write(struct.pack('<II', len(js), 0x4E4F534A))
        f.write(js)
        f.write(struct.pack('<II', len(buf), 0x004E4942))
        f.write(bytes(buf))


DESTINOS = {
    'valeron': 'assets/war/3d/valeron.glb',
    'brom': 'assets/brom/3d/brom.glb',
    'nyxar': 'assets/dk/3d/nyxar.glb',
    'vesper': 'assets/ves/3d/vesper.glb',
}


def main():
    fonte, saida = sys.argv[1], sys.argv[2]
    for heroi, clipes in CLIPES.items():
        g, buf = load(os.path.join(fonte, heroi + '.glb'))
        for nome, chaves in clipes.items():
            adicionar_clipe(g, buf, nome, chaves)
        destino = os.path.join(saida, DESTINOS[heroi])
        os.makedirs(os.path.dirname(destino), exist_ok=True)
        gravar(g, buf, destino)
        print(heroi, 'clipes:', [a['name'] for a in g['animations']], '->', destino)


if __name__ == '__main__':
    main()
