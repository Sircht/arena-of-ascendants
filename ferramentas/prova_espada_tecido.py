#!/usr/bin/env python3
# Prova da espada e do tecido do Aion: grip ampliado em cada acao do
# Ponteiro esgrimista e capa e tunica balancando em corrida, giro e dash,
# com a mesma mola amortecida do runtime (arena3d/heroi_visual_3d.gd).
# Uso: python3 ferramentas/prova_espada_tecido.py <aion.glb> <antes|depois> <pasta_saida>
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw

GLB, MODO, SAIDA = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(SAIDA, exist_ok=True)
# reaproveita o renderizador da prova do Aion polido
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)),
                        "prova_aion.py")).read().split('if __name__')[0]
sys.argv = ["prova_aion.py", GLB, SAIDA]
exec(src)

# ---------- mola de tecido igual a do runtime ----------
# antes: angulo max 16 graus, sem cadeia tunica, elo _2 peso 1 e _1 0.58
# depois: fluidez 145 por cento, angulo max 24, cadeia _1 _2 _3 em onda
ANTES = MODO == "antes"
FLU = 1.0 if ANTES else 1.30
ANG_MAX = math.radians(16 if ANTES else 26) * FLU
RIG, AMO = 58.0, 10.5

def nivel_de(nome):
    return 3 if nome.endswith("_3") else 2 if nome.endswith("_2") else 1

def simular_tecido():
    """Corrida acelerando, giro e dash: devolve angulos por osso e tempo."""
    ossos = [n for n in nomes if n.startswith(("cape", "tunica"))]
    estado = {n: [0.0, 0.0, 0.0, 0.0] for n in ossos}  # ax, az, vx, vz
    quadros = []
    dt = 1 / 30
    for i in range(72):
        t = i * dt
        if t < 0.8:      # arrancada da corrida
            vel, acel, giro, dash = 4.5 * t / 0.8, 5.6, 0.0, 0
        elif t < 1.5:    # corrida constante
            vel, acel, giro, dash = 4.5, 0.0, 0.0, 0
        elif t < 1.9:    # giro fechado correndo
            vel, acel, giro, dash = 4.5, 0.0, 3.2, 0
        elif t < 2.05:   # dash
            vel, acel, giro, dash = 9.0, 14.0, 0.0, 1
        else:            # freia e o tecido volta pesando
            vel, acel, giro, dash = max(0.0, 4.5 - (t - 2.05) * 9), -6.0, 0.0, 0
        alvo_x = max(-ANG_MAX, min(ANG_MAX,
                     (-acel * 0.018 * FLU - vel * (0.012 if ANTES else 0.020) * FLU)
                     * (1.25 if not ANTES else 1.1)))
        alvo_z = max(-ANG_MAX, min(ANG_MAX, -giro * 0.035 * FLU * 1.25))
        if dash:
            alvo_x = max(-ANG_MAX, alvo_x - 0.07 * 1.25 * FLU)
        for nome in ossos:
            nv = nivel_de(nome)
            if ANTES:
                peso = 1.0 if nv == 2 else 0.58
                rig, amo = RIG, AMO
            else:
                # fatia do angulo total por elo, tunica gira menos, sinal
                # para tras: barra atrasa atras do corpo sem atravessar
                peso = [0.0, 0.38, 0.34, 0.28][nv]
                if nome.startswith("tunica"):
                    peso *= 0.45
                rig = RIG / (1 + (nv - 1) * 0.85)
                amo = AMO / (1 + (nv - 1) * 0.45)
            st = estado[nome]
            for eixo, alvo in ((0, alvo_x), (1, alvo_z)):
                sinal = 1.0 if ANTES or eixo == 1 else -1.0
                tx = alvo * sinal * peso + math.sin(t * 2.1 + nv) * math.radians(2.2) * FLU * peso
                st[2 + eixo] += ((tx - st[eixo]) * rig - st[2 + eixo] * amo) * dt
                teto = ANG_MAX * max(peso, 0.30) * 1.7
                st[eixo] = max(-teto, min(teto, st[eixo] + st[2 + eixo] * dt))
        quadros.append({n: (estado[n][0], estado[n][1]) for n in ossos})
    return quadros

ANGULOS = simular_tecido()
_mundos_orig = mundos
def mundos_com_tecido(clipe=None, tempo=0, pose=None, tempo_pose=0.35, quadro=30):
    W = _mundos_orig(clipe, tempo, pose, tempo_pose)
    ang = ANGULOS[min(quadro, len(ANGULOS) - 1)]
    # gira cada osso de tecido ao redor do proprio pivo, pai antes do filho
    ordem = sorted(ang, key=lambda n: (nivel_de(n), n))
    for nome in ordem:
        if nome not in nomes:
            continue
        i = nomes[nome]
        ax, az = ang[nome]
        Rx = np.array([[1,0,0],[0,math.cos(ax),-math.sin(ax)],[0,math.sin(ax),math.cos(ax)]])
        Rz = np.array([[math.cos(az),-math.sin(az),0],[math.sin(az),math.cos(az),0],[0,0,1]])
        R = np.eye(4); R[:3,:3] = Rx @ Rz
        pivo = W[i][:3,3].copy()
        T1 = np.eye(4); T1[:3,3] = pivo
        T2 = np.eye(4); T2[:3,3] = -pivo
        delta = T1 @ R @ T2
        # aplica no osso e nos descendentes
        pilha = [i]
        while pilha:
            k = pilha.pop()
            W[k] = delta @ W[k]
            pilha.extend(j['nodes'][k].get('children', []))
    return W

def triangulos_tecido(clipe, tempo, forma, pose, quadro):
    global mundos
    mundos = lambda c=None, t=0, p=None, tp=0.35: mundos_com_tecido(c, t, p, tp, quadro)
    try:
        return triangulos(clipe, tempo, forma, pose)
    finally:
        mundos = _mundos_orig

if __name__ == "__main__":
    rotulo = "ANTES" if ANTES else "DEPOIS"
    # grip ampliado em cada acao do Ponteiro
    acoes = [("parado", "ponteiro_idle", 0.5, "mao_ponteiro"),
             ("andando", "ponteiro_walk", 0.4, "mao_ponteiro"),
             ("correndo", "ponteiro_run", 0.4, "mao_ponteiro"),
             ("ataque estocada", "ponteiro_attack", 0.34, "mao_ponteiro_basico"),
             ("Q", "ponteiro_q", 0.45, "mao_ponteiro_q"),
             ("E", "ponteiro_e", 0.4, "mao_ponteiro_e"),
             ("dash", "ponteiro_dash", 0.45, "mao_ponteiro_dash"),
             ("ult", "ponteiro_ult", 0.5, "mao_ponteiro_ult")]
    larg, alt = 400, 460
    folha = Image.new('RGB', (larg * 4, alt * 2 + 56), (16, 14, 28))
    dr = ImageDraw.Draw(folha)
    dr.text((16, 12), f"ESPADA NO GRIP {rotulo}, Ponteiro esgrimista, fio e guarda",
            font=fonte(24), fill=(255, 220, 150))
    for i, (nome, clipe, tempo, pose) in enumerate(acoes):
        W = mundos_com_tecido(clipe, tempo, pose, 0.35, 30)
        mao = W[nomes['hand.R']][:3, 3]
        img = render(triangulos_tecido(clipe, tempo, "ponteiro", pose, 30),
                     larg, alt - 30, 38, 14, tuple(mao), 780, detalhe=12)
        x, y = (i % 4) * larg, 56 + (i // 4) * alt
        folha.paste(img, (x, y + 30))
        dr.text((x + 12, y + 4), nome, font=fonte(19), fill=(255, 220, 150))
    caminho = os.path.join(SAIDA, f"print-espada-grip-{MODO}.png")
    folha.save(caminho); print("PRINT", caminho, folha.size)

    if os.environ.get("SO_GRIP"):
        raise SystemExit
    # GIF tecido: corrida, giro e dash, costas e lado alternando
    quadros = []
    for i in range(48):
        q = int(i / 48 * (len(ANGULOS) - 1))
        t = q / 30
        clipe = "ponteiro_dash" if 1.9 <= t < 2.05 else "ponteiro_run"
        pose = "mao_ponteiro_dash" if clipe.endswith("dash") else "mao_ponteiro"
        giro = 155 if i < 24 else 95   # costas, depois lado
        img = render(triangulos_tecido(clipe, (t % 0.7), "ponteiro", pose, q),
                     520, 620, giro, 13, (0, 0.95, 0))
        d2 = ImageDraw.Draw(img)
        fase = "dash" if 1.9 <= t < 2.05 else "giro" if 1.5 <= t < 1.9 else \
               "corrida" if t < 1.5 else "freia, tecido volta"
        d2.text((16, 14), f"{rotulo} capa e tunica, {fase}",
                font=fonte(23), fill=(255, 220, 150))
        quadros.append(img)
    caminho = os.path.join(SAIDA, f"gif-tecido-{MODO}.gif")
    quadros[0].save(caminho, save_all=True, append_images=quadros[1:],
                    duration=80, loop=0)
    print("GIF", caminho, len(quadros))
    # numeros da mola para o manifesto
    for nome in sorted(ANGULOS[30]):
        ax = [math.degrees(q[nome][0]) for q in ANGULOS]
        print(f"TECIDO {nome} angulo_x min {min(ax):.1f} max {max(ax):.1f} graus")
