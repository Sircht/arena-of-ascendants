"""Do rascunho de poses ao clipe pronto. Chave = (tempo, facilidade, mudanças); tempo em segundos.
Facilidades: s suave, a acelera, d freia, l reta, x estala. None = volta para a pose de guarda."""
import multiprocessing
import os
import numpy as np
from .rig import quat, rot, v
from .pano import saiote

FPS = 30


def facilita(t, e):
    return {"s": t * t * (3 - 2 * t), "a": t ** 2.4, "d": 1 - (1 - t) ** 2.4, "l": t, "x": 1 - (1 - t) ** 4}[e]


def serie(lista, base):
    K, ant = [], dict(base)
    for t, e, d in lista:
        ant = dict(base, gy=round(ant["gy"] / 360) * 360) if d is None else {**ant, **d}
        K.append((t, e, ant))
    out = []
    for i in range(round(K[-1][0] * FPS) + 1):
        t, p = i / FPS, K[-1][2]
        for a, b in zip(K, K[1:]):
            if t <= b[0] + 1e-9:
                u = facilita((t - a[0]) / (b[0] - a[0]), b[1])
                p = {k: a[2][k] + (b[2][k] - a[2][k]) * u for k in a[2]}
                break
        out.append(dict(p))
    return out


def olhar(d, alvo=0):
    """O rosto fica no alvo: o pescoço desfaz o giro do tronco."""
    return dict(d, kw=float(np.clip(alvo - .92 * (d.get("hw", 0) + d.get("sw", 0) + d.get("cw", 0)), -72, 72)))


def pernas_corrida(p, f, passada=.44, apoio=.28, alt=.30, largura=.075):
    """Passada da corrida: pé toca com a frente da sola, empurra e recolhe alto. f = fase de 0 a 1."""
    for k, fase in (("d", 0.0), ("e", .5)):
        u, s = (f + fase) % 1.0, 1 if k == "d" else -1
        if u < apoio:
            t = u / apoio
            z, y, pit = passada * (1 - 2 * t), 0, 6 + 34 * max(0, (t - .45) / .55) ** 1.4
        else:
            t = (u - apoio) / (1 - apoio)
            z = -passada + 2 * passada * (t * t * (3 - 2 * t)) - .16 * np.sin(np.pi * min(1, t * 1.7)) * (t < .59)
            y = alt * np.sin(np.pi * t ** .85) * (1.12 - .45 * t)
            pit = 40 + 42 * np.sin(np.pi * t) if t < .5 else 82 + (-6 - 82) * ((t - .5) * 2) ** .8 + 12 * max(0, (t - .8) / .2)
        p[k + "z"], p[k + "y"], p[k + "p"], p[k + "w"], p[k + "x"] = z, y, pit, 5 * s, -largura * s


def assar(H, poses, ciclo=False, vento=0.0):
    """Resolve o corpo, simula panos e cabelo e devolve (tempos, {osso: (posição, quaternion, escala ou None)}, erros)."""
    n, dt, erros = len(poses), 1 / FPS, {}
    tudo = [H.resolver(p, erros) for p in poses]
    S, esc = [(R, T) for R, T, _ in tudo], [e for *_, e in tudo]
    giro = np.array([p["gy"] for p in poses], float)
    parado = [H.resolver(dict(p, gy=0), {})[:2] for p in poses] if np.ptp(giro) > 1 else S
    X = []
    for q in H.panos:
        x = q.simular(H.J, parado, dt, vento, ciclo, giro)
        X.append(x if parado is S else np.stack([x[i] @ rot((0, 1, 0), giro[i]).T for i in range(n)]))
    saia = saiote(H, parado, dt, ciclo) if H.saias else None
    out = {b: (np.zeros((n, 3)), np.zeros((n, 4)), np.ones((n, 3)) if any(b in e for e in esc) else None) for b in H.ossos}
    for i, (R, T) in enumerate(S):
        for q, x in zip(H.panos, X):
            q.girar(x[i], R)
        for k, (b, ang) in enumerate(H.saias.items()):
            a = np.radians(ang)
            R[b] = R["hips"] @ rot(np.cross(v(0, 1, 0), v(np.sin(a), 0, np.cos(a))), -saia[i, k])
        for b in H.ossos:
            pai = H.juntas[b][0]
            if pai is None:
                q = quat(R[b])
            else:
                out[b][0][i] = R[pai].T @ (T[b] - T[pai]) if b in T else H.J[b] - H.J[pai]
                q = quat(R[pai].T @ R[b])
            out[b][1][i] = -q if i and q @ out[b][1][i - 1] < 0 else q
            if out[b][2] is not None:
                out[b][2][i] = esc[i].get(b, 1.0)
    return np.arange(n) / FPS, out, erros


def _um(tarefa):
    H, nome, ps, ciclo, vento = tarefa
    t, o, er = assar(H, ps, ciclo, vento)
    ruim = {k: round(float(x), 3) for k, x in er.items() if (k == "recuo" and x > .10) or (k != "recuo" and x > .02)}
    print("%-22s %.2fs %s" % (nome, t[-1], ruim or "mãos e pés certos"), flush=True)
    return nome, (t, o)


def assar_todos(H, base, continuos, golpes, ventos=None):
    """continuos: nome -> (lista de poses, vento); golpes: nome -> chaves (ou (chaves, base própria))."""
    fila = [(H, n, ps, True, vento) for n, (ps, vento) in continuos.items()]
    for n, g in golpes.items():
        fila.append((H, n, serie(*g) if isinstance(g, tuple) else serie(g, base), False, (ventos or {}).get(n, 0.0)))
    with multiprocessing.get_context("fork").Pool(min(4, os.cpu_count() or 1)) as p:
        return dict(p.map(_um, fila, chunksize=1))
