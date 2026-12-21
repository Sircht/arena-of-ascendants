import numpy as np, json, struct
from scipy.spatial.transform import Rotation as R
from math import *

V = np.array
d = dict(
    asset=dict(version="2.0"),
    scene=0,
    scenes=[dict(nodes=[0])],
    nodes=[dict(name="Vesper", children=[])],
    bufferViews=[],
    accessors=[],
    meshes=[],
    materials=[],
    animations=[],
)
buf = bytearray()


def view(b):
    i = len(d["bufferViews"])
    d["bufferViews"].append(dict(buffer=0, byteOffset=len(buf), byteLength=len(b)))
    buf.extend(b)
    buf.extend(bytes(-len(buf) % 4))
    return i


def acc(a, u=False):
    a = np.array(a, "<u2" if u else "<f4").reshape(len(a), -1)
    i = len(d["accessors"])
    d["accessors"].append(
        dict(
            bufferView=view(a.tobytes()),
            componentType=5123 if u else 5126,
            count=len(a),
            type={1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4", 16: "MAT4"}[a.shape[1]],
            min=a.min(0).tolist(),
            max=a.max(0).tolist(),
        )
    )
    return i


d.update(
    images=[
        dict(
            name="VesperDobras",
            mimeType="image/png",
            bufferView=view(open("dobras.png", "rb").read()),
        )
    ],
    textures=[dict(source=0)],
)
for i, (nome, cor) in enumerate(
    zip(
        "Noite Couro Ametista Prata Marfim Abismo Fio Luz Bolsa Violeta".split(),
        "302d38 49415a a44bff a88680 d7bdae 080510 0879ab fff3e5 99543b 5420a1".split(),
    )
):
    p = dict(
        baseColorFactor=list((V(list(bytes.fromhex(cor))) / 255) ** 2.2) + [1],
        metallicFactor=0.32 if i == 3 else 0,
        roughnessFactor=0.64,
    )
    if i in [0, 1, 2, 8, 9]:
        p.update(baseColorTexture=dict(index=0))
    d["materials"].append(
        dict(
            name=nome,
            pbrMetallicRoughness=p,
            doubleSided=True,
            emissiveFactor={6: [0, 0.32, 0.61], 7: [1, 0.76, 0.58]}.get(i, [0] * 3),
        )
    )
P = []
N = []
parents = []


def bone(n, p, x):
    j = len(P)
    P.append(V(x))
    N.append(n)
    parents.append(p)
    d["nodes"][p + 1]["children"].append(j + 1)
    d["nodes"].append(
        dict(name=n, translation=(P[j] - (P[p] if p >= 0 else 0)).tolist(), children=[])
    )
    return j


root = bone("Raiz", -1, [0, 0, 0])
h = bone("hips", 0, [0, 0.77, 0])
t = bone("chest", h, [0, 0.91, 0])
c = bone("head", t, [0, 1.37, 0])
parts = {}


def unit(v):
    return v / np.linalg.norm(v)


def grid(m, b, G, cap=True, flip=False):
    a = parts.setdefault(part, {}).setdefault(m, [[], [], [], [], []])
    v, uv, j, w, f = a
    k = len(v)
    l = len(G)
    n = len(G[0])
    for y, row in enumerate(G):
        for x, pt in enumerate(row):
            B = b(y, x) if callable(b) else {b: 1}
            j.append((list(B) + [0] * 4)[:4])
            w.append((list(B.values()) + [0] * 4)[:4])
            v.append(pt)
            u = x / (n - 1)
            r = y / (l - 1)
            uv.append(
                [
                    0.5 + (u - 0.5) * (0.74 + 0.25 * sin(pi * r)),
                    0.04 + 0.91 * r + 0.035 * cos(2 * pi * u),
                ]
            )
            z = len(v) - 1
            if x * y:
                f.extend([[z - n - 1, z - 1, z], [z - n - 1, z, z - n]])
    if cap:
        for x in range(1, n - 2):
            z = k + n * (l - 1)
            f.extend([[k, k + x, k + x + 1], [z, z + x + 1, z + x]])
    if flip:
        for tri in reversed(f):
            if tri[0] < k:
                break
            tri.reverse()


def tube(m, b, A, D, profile, n=12, side=None):
    A = V(A)
    D = V(D) - A
    axis = unit(D)
    U = (
        unit(np.cross(axis, [0, 0, 1] if abs(axis[2]) < 0.95 else [0, 1, 0]))
        if side is None
        else unit(side)
    )
    W = np.cross(axis, U)
    grid(
        m,
        b,
        [
            [
                A + D * q + U * r * sin(a) + W * (s[0] if s else r) * cos(a)
                for a in np.linspace(-pi, pi, n + 1)
            ]
            for q, r, *s in profile
        ],
        flip=False,
    )


def bar(m, b, A, D, r, n=10):
    tube(m, b, A, D, [(0, r * 0.83), (0.16, r), (0.84, r), (1, r * 0.83)], n)


def mass(m, b, X, Y, Z, r, l, s, n=12):
    tube(
        m,
        b,
        [X, Y + l, Z],
        [X, Y - l, Z],
        [
            (q, r * a, s * a)
            for q, a in [
                (0, 0.24),
                (0.12, 0.68),
                (0.36, 1),
                (0.64, 1),
                (0.88, 0.68),
                (1, 0.24),
            ]
        ],
        n,
    )


part = "Corpo"
tube(
    1,
    t,
    [0, 1.4, 0],
    [0, 0.75, 0],
    [
        (0, 0.17, 0.13),
        (0.13, 0.315, 0.18),
        (0.32, 0.292, 0.225),
        (0.57, 0.201, 0.147),
        (0.78, 0.19, 0.14),
        (1, 0.28, 0.19),
    ],
    18,
)
mass(0, h, 0, 0.76, 0, 0.29, 0.174, 0.198)
for y, z in [(1.22, 0.214), (1.11, 0.191), (1.01, 0.155)]:
    bar(3, t, [-0.117, y, z], [0.117, y, z], 0.013)
    for s in [-1, 1]:
        bar(3, t, [s * 0.113, y, z - 0.052], [s * 0.113, y, z + 0.023], 0.033)
part = "Faixa"
for i in range(3):
    y = 0.925 - i * 0.047
    tube(
        [9, 2, 9][i],
        h,
        [0, y, 0],
        [0, y - 0.084, 0],
        [
            (0, 0.213 + i * 0.018, 0.164 + i * 0.012),
            (0.5, 0.237 + i * 0.018, 0.177 + i * 0.012),
            (1, 0.225 + i * 0.018, 0.17 + i * 0.012),
        ],
        20,
    )
part = "Bolsa"
mass(8, h, -0.226, 0.809, 0.148, 0.107, 0.095, 0.069, 8)
mass(8, h, -0.226, 0.847, 0.186, 0.11, 0.047, 0.05, 8)
mass(3, h, -0.226, 0.827, 0.237, 0.018, 0.018, 0.009)
part = "Capuz"
# Contorno da abertura e nuca
outline = V(
    [
        (0, 0.307),
        (0.126, 0.244),
        (0.207, 0.151),
        (0.248, 0.026),
        (0.309, -0.12),
        (0.278, -0.179),
        (0.162, -0.247),
        (0, -0.309),
        (-0.162, -0.247),
        (-0.278, -0.179),
        (-0.309, -0.12),
        (-0.248, 0.026),
        (-0.207, 0.151),
        (-0.126, 0.244),
        (0, 0.307),
    ]
)


def hood(m, rows):
    grid(
        m,
        c,
        [
            [[x * r, 1.688 + y * r + dy, z + 0.23 * y * r] for x, y in outline]
            for z, r, dy in rows
        ],
        False,
        False,
    )


hood(
    0,
    [
        (-0.312, 0.01, 0.04),
        (-0.28, 0.53, 0.031),
        (-0.184, 0.94, 0.016),
        (-0.06, 1.09, 0),
        (0.122, 1.08, 0),
        (0.272, 1, 0),
    ],
)
hood(1, [(0.272, 1, 0), (0.291, 0.99, 0), (0.299, 0.88, 0)])
hood(5, [(0.299, 0.88, 0), (0.23, 0.84, 0), (0.208, 0.001, 0)])
part = "Mascara"
for s in [-1, 1]:

    def face(x, y, z):
        return [s * x, 1.692 + y, z + 0.32 * y]

    A = face(0, 0.224, 0.315)
    B = face(0.033, 0.045, 0.397)
    C = face(0, -0.225, 0.357)
    D = face(0.137, 0.144, 0.304)
    E = face(0.185, 0.03, 0.296)
    F = face(0.119, -0.119, 0.31)
    for a, b, e in [(A, B, D), (D, B, E), (E, B, F), (F, B, C)]:
        grid(4, c, [[a, b], [e, (V(e) + b) * 0.5]], False, s > 0)
    bar(7, c, A, B, 0.004)
    bar(7, c, B, C, 0.004)
grid(5, c, [[A, face(0.033, 0.045, 0.395)], [face(-0.033, 0.045, 0.395), C]], False)
part = "Gola"
mass(0, t, 0, 1.35, 0, 0.354, 0.145, 0.261, 18)
sides = []
for s, L in [(-1, "D"), (1, "E")]:

    def pt(x, y, z=0):
        return V([s * x, y, z])

    a = bone("upper_arm." + ("R" if s > 0 else "L"), t, pt(0.29, 1.279))
    e = bone("forearm." + ("R" if s > 0 else "L"), a, pt(0.456, 1.006, -0.012))
    w = bone("hand." + ("R" if s > 0 else "L"), e, pt(0.528, 0.822, 0.143))
    g = bone("Adaga_" + L, w, pt(0.563, 0.761, 0.201))
    u = bone("thigh." + ("R" if s > 0 else "L"), h, pt(0.151, 0.76))
    k = bone("shin." + ("R" if s > 0 else "L"), u, pt(0.21, 0.447, 0.054))
    f = bone("foot." + ("R" if s > 0 else "L"), k, pt(0.246, 0.139, 0))
    sides.append((s, a, e, w, g, u, k, f))
    part = "Perna_" + L
    tube(
        1,
        u,
        P[u] + [0, 0.04, 0],
        P[k] - [0, 0.04, 0],
        [(0, 0.12), (0.28, 0.157), (0.63, 0.139), (0.85, 0.111), (1, 0.095)],
    )
    bar(0, k, P[k], P[f], 0.11)
    tube(1, k, P[k], P[f], [(0.13, 0.13), (0.35, 0.123), (0.79, 0.081), (1, 0.09)])
    bar(3, k, P[k] + pt(0, 0, 0.08), P[k] + pt(0, 0, 0.162), 0.123, 4)
    bar(1, k, P[k] + pt(0, 0, 0.15), P[k] + pt(0, 0, 0.18), 0.09, 4)
    part = "Bota_" + L
    tube(
        0,
        f,
        pt(0.246, 0.206, 0.084),
        pt(0.246, 0, 0.084),
        [
            (0, 0.086, 0.095),
            (0.32, 0.107, 0.13),
            (0.62, 0.128, 0.195),
            (0.89, 0.127, 0.2),
            (1, 0.12, 0.19),
        ],
        12,
        [1, 0, 0],
    )
    bar(3, f, pt(0.246, 0.176), pt(0.246, 0.15), 0.108)
    part = "Braco_" + L
    mass(0, a, *P[a], 0.142, 0.134, 0.145)
    bar(1, a, P[a], P[e], 0.114)
    mass(1, e, *P[e], 0.102, 0.104, 0.101)
    bar(0, e, P[e], P[w], 0.096)
    for q, r in [(0.15, 0.113), (0.88, 0.091)]:
        bar(3, e, P[e] + q * (P[w] - P[e]), P[e] + (q + 0.11) * (P[w] - P[e]), r)
    part = "Ombreira_" + L
    tube(
        0,
        a,
        pt(0.31, 1.395),
        pt(0.388, 1.18),
        [(0, 0.073), (0.46, 0.171), (0.91, 0.168), (1, 0.174)],
    )
    bar(3, a, pt(0.381, 1.204), pt(0.392, 1.18), 0.176)
    for i, (x, y, z) in enumerate(
        [
            (0.658, 1.283, 0),
            (0.593, 1.381, 0.066),
            (0.495, 1.483, 0.095),
            (0.584, 1.18, -0.14),
            (0.48, 1.29, -0.233),
        ]
    ):
        tube(
            [9, 2, 9, 9, 2][i],
            t,
            pt(0.216, 1.356, 0.032),
            pt(x, y, z),
            [(0, 0.044), (0.38, 0.105, 0.09), (0.72, 0.051, 0.036), (1, 0.002)],
            5,
        )
    bar(3, t, pt(0.223, 1.322, 0.124), pt(0.223, 1.322, 0.23), 0.057)
    part = "Adaga_" + L
    O = P[g]
    D = unit(pt(0.71, -0.427, 0.63))
    U = unit(np.cross(D, pt(1, 0, -0.8))) * s
    W = np.cross(D, U)

    def grip(q, r=0, v=0):
        return O + D * q + U * r + W * v

    bar(9, g, grip(-0.203), grip(0.16), 0.026)
    for q, r in [(-0.222, 0.046), (0.124, 0.093)]:
        bar(3, g, grip(q), grip(q + 0.042), r, 8)
    tube(
        6,
        g,
        grip(0.158),
        grip(0.737),
        [
            (0, 0.051, 0.024),
            (0.114, 0.097, 0.046),
            (0.2, 0.074, 0.04),
            (0.64, 0.062, 0.036),
            (1, 0.002, 0.002),
        ],
        4,
        U,
    )
    tube(
        7,
        g,
        grip(0.213, 0.0, 0.048),
        grip(0.724, 0, 0.003),
        [(0, 0.008, 0.003), (0.45, 0.006, 0.004), (1, 0.001, 0.001)],
        4,
        U,
    )
    tube(
        3,
        g,
        grip(0.154),
        grip(0.426),
        [(0, 0.046, 0.041), (0.18, 0.056, 0.054), (1, 0.002, 0.032)],
        4,
        U,
    )
    part = "Mao_" + L
    bar(0, w, P[w] + pt(0, 0.043, -0.041), grip(-0.026, 0.085), 0.047)
    bar(1, w, grip(-0.086, 0.068), grip(0.073, 0.068), 0.038)
    for i in range(4):
        q = 0.068 - i * 0.044
        path = [
            grip(q, r, v * s)
            for r, v in [
                (0.055, 0.021),
                (0.031, 0.058),
                (-0.029, 0.056),
                (-0.058, 0.018),
                (-0.051, -0.024),
            ]
        ]
        for A, B in zip(path, path[1:]):
            bar(1, w, A, B, 0.024, 8)
    for A, B in zip(
        [grip(0.028, 0.067, -0.017 * s), grip(0.079, 0.022, -0.072 * s)],
        [grip(0.079, 0.022, -0.072 * s), grip(0.032, -0.052, -0.058 * s)],
    ):
        bar(1, w, A, B, 0.035)

    # Dar folga ao cabo do lado do punho
    for vertices, *_ in parts[part].values():
        for i, p in enumerate(vertices):
            q = (p - O) @ D
            eixo = grip(q)
            if np.linalg.norm(p - eixo) < 0.030:
                vertices[i] = eixo + unit(p - eixo) * 0.030
part = "Capa"
# Pala de penas largas sobre o manto
for s in [-1, 1]:
    for j in range(3):
        tube(
            [1, 9, 0][j],
            t,
            [s * (0.045 + 0.056 * j), 1.377, -0.221],
            [s * (0.29 + 0.088 * j), 1.05 + 0.079 * j, -0.446 + 0.049 * j],
            [
                (0, 0.046, 0.033),
                (0.36, 0.085, 0.054),
                (0.72, 0.058, 0.039),
                (1, 0.002, 0.002),
            ],
            5,
        )
C = []
for i in range(5):
    C.append(
        bone(
            "Manto" + str(i + 1),
            C[-1] if i else t,
            [0, 1.37 - 0.215 * i, -0.17 - 0.117 * i],
        )
    )


def pesos(y, x):
    r = min(y / 4, 4)
    i = int(r)
    return {C[i]: 1} if r == i else {C[i]: 1 + i - r, C[i + 1]: r - i}


G = []
for i in range(21):
    r = i / 20
    row = []
    for j, x in enumerate(np.linspace(-1, 1, 25)):
        corte = [
            0.18,
            0.09,
            0.21,
            0.06,
            0.0,
            0.135,
            0.07,
            0.23,
            0.128,
            0.063,
            0.168,
            0.085,
            0,
            0.113,
            0.179,
            0.068,
            0.127,
            0.226,
            0.073,
            0.01,
            0.128,
            0.165,
            0.08,
            0.14,
            0.25,
        ][j]
        row.append(
            [
                x * (0.294 + 0.315 * r) + 0.065 * r * r,
                1.39 - 1.218 * r + 1.44 * corte * r**4,
                -0.209
                - 0.61 * r
                + 0.123 * x * x
                + (0.026 + 0.046 * r) * cos(x * 3 * pi),
            ]
        )
    G.append(row)
grid(0, pesos, G[:18], False, True)
grid(9, lambda y, x: pesos(y + 17, x), G[17:], False, True)
for node in d["nodes"]:
    if not node["children"]:
        del node["children"]
d["skins"] = [
    dict(
        joints=list(range(1, len(P) + 1)),
        inverseBindMatrices=acc([np.vstack((np.eye(4)[:3], np.r_[-p, 1])) for p in P]),
    )
]
tri = 0
for name, groups in parts.items():
    prim = []
    for m, (v, uv, j, w, F) in groups.items():
        v = V(v)
        F = V(F)
        tri += len(F)
        A, B, D = v[F].transpose(1, 0, 2)
        nor = np.cross(B - A, D - A)
        assert min(np.linalg.norm(nor, axis=1)) > 1e-11
        n = np.zeros_like(v)
        for ix in F.T:
            np.add.at(n, ix, nor)
        n /= np.linalg.norm(n, axis=1)[:, None]
        prim.append(
            dict(
                material=m,
                indices=acc(F.flatten(), True),
                attributes=dict(
                    POSITION=acc(v),
                    NORMAL=acc(n),
                    TEXCOORD_0=acc(uv),
                    JOINTS_0=acc(j, True),
                    WEIGHTS_0=acc(w),
                ),
            )
        )
    d["scenes"][0]["nodes"].append(len(d["nodes"]))
    d["nodes"].append(dict(mesh=len(d["meshes"]), skin=0, name=name))
    d["meshes"].append(dict(name=name, primitives=prim))
clips = dict(
    selecao=90,
    idle=72,
    run=10,
    attack=21,
    q_corte_x=24,
    e_marca=21,
    ult_danca=39,
    dash=15,
    hurt=12,
    die=36,
)
for nome, num in clips.items():
    channels = []
    samplers = []
    times = acc(np.arange(num + 1) / 30)

    def track(b, path, data):
        channels.append(dict(sampler=len(samplers), target=dict(node=b + 1, path=path)))
        samplers.append(dict(input=times, output=acc(data)))

    ang = np.zeros((num + 1, len(P), 3))
    pos = []
    for frame, M in enumerate(ang):
        x = frame / num
        o = 2 * pi * x
        z = sin(o)
        pulse = sin(pi * x) ** 2
        if nome == "die":
            z = 0

        def peak(mid, width):
            return max(0, 1 - abs(x - mid) / width) ** 1.4

        run = nome == "run"
        sel = nome == "selecao"
        dash = nome == "dash"
        die = nome == "die"
        hurt = nome == "hurt"
        marca = nome == "e_marca"
        ult = nome == "ult_danca"
        q = nome == "q_corte_x"
        atk = nome == "attack"
        fall = (1 - cos(pi * min(1, x * 1.31))) / 2 if die else 0
        l = (
            peak(0.30, 0.21) * atk
            + peak(0.36, 0.22) * q
            + (peak(0.31, 0.16) + peak(0.76, 0.2)) * ult
        )
        r = peak(0.61, 0.22) * atk + peak(0.62, 0.2) * q + peak(0.53, 0.16) * ult
        wind = peak(0.14, 0.14) * (atk or q or ult)
        lean = (
            12 * run
            + 29 * dash * pulse
            + 11 * (r + l)
            - 16 * hurt * peak(0.31, 0.48)
            - 10 * wind
        )
        M[t] = [
            lean + 2 * z + q * 10 * pulse,
            9 * z * run + 32 * (r - l) + 14 * wind + sel * 18,
            -hurt * 13 * pulse,
        ]
        M[c] = [
            -14 - lean * 0.72 + fall * 48,
            -M[t, 1] * 0.66 + sel * 7 * z,
            4 * sel * z,
        ]
        M[h] = [0, 360 * ult * min(1, max(0, (x - 0.32) / 0.46)), 0]
        dy = (
            -0.076 * run
            - 0.038 * run * cos(2 * o)
            - 0.105 * pulse * dash
            - 0.03 * (l + r)
            - 0.08 * q * pulse
            - 0.389 * fall
        )
        pos.append(P[h] + [0, dy, 0])
        M[t, 0] += fall * 40
        if die:
            o = min(o, 1.5 * pi)
        for s, a, e, w, g, u, k, f in sides:
            cut = l if s == 1 else r
            extend = marca * pulse * (s == 1)
            M[a] = [
                s * 30 * cos(o) * run
                - (44 + 17 * q + 10 * ult) * cut
                + 29 * dash * pulse
                - 67 * extend
                - 16 * sel * (s == 1)
                - 20 * wind,
                -s * (cut * 69 + extend * 31) + s * 17 * wind,
                s
                * (
                    4
                    + 9 * wind
                    + 24 * sel
                    + (3 if not run else 7) * z
                    - (12 + 23 * q) * cut
                    + 14 * fall
                ),
            ]
            M[e] = [-21 * cut - 17 * extend - 12 * run + 16 * fall, -s * 31 * cut, 0]
            M[w] = [
                -22 * cut - 18 * extend,
                -s * ((33 + 19 * q) * cut + 12 * run),
                s * (13 * run + 23 * sel + 55 * fall),
            ]
            if run:
                phase = (x + (0.5 if s < 0 else 0)) % 1
                Z = (
                    0.35 - 1.4 * phase
                    if phase < 0.5
                    else -0.35 * cos((phase - 0.5) * 2 * pi)
                )
                Y = 0.161 * max(0, -sin(phase * 2 * pi))
                L = 0.621 + dy - Y
                half = degrees(acos(min(1, hypot(L, Z) / 0.63)))
                theta = degrees(atan2(-Z, L))
                M[u, 0] = theta - half + 10
                M[k, 0] = 2 * half - 20
                M[f, 0] = -theta - half + 10
            else:
                bend = degrees(acos(min(1, (0.621 + dy) / 0.63))) - 9.7
                M[u, 0] = -bend
                M[k, 0] = 2 * bend
                M[f, 0] = -bend
        for i, b in enumerate(C):
            M[b] = [
                (
                    lean * 0.25 + 16 * run + 6 * pulse * dash + 3 * z - 6 * fall
                    if not i
                    else (4 + 3 * run) * sin(o - i * 0.8) * (1 - fall) + 3 * fall
                ),
                3 * sin(o - i * 0.6) * (1 - fall),
                5 * cos(o - i * 0.73) * (1 - fall),
            ]
    # Medir a altura da malha deformada
    piso = np.zeros(num + 1)
    T = []
    B = []
    for b, pai in enumerate(parents):
        rot = R.from_euler("xyz", ang[:, b], degrees=True).as_matrix()
        if b == 0:
            T.append(np.zeros((num + 1, 3)))
            B.append(rot)
        else:
            B.append(B[pai] @ rot)
            T.append(T[pai] + B[pai] @ (P[b] - P[pai]) if b != h else V(pos))
    for n, groups in parts.items():
        low = np.ones(num + 1) * 10
        for v, _, j, w, _ in groups.values():
            jj = V(j)[:, 0]
            v = V(v)
            for b in set(jj):
                low = np.minimum(
                    low, T[b][:, 1] + (B[b][:, 1] @ (v[jj == b] - P[b]).T).min(1)
                )
        if min(low) < -0.008:
            print(nome, n, round(min(low), 3))
        if n.startswith("Bota"):
            piso = np.minimum(piso, low)
    for frame in range(num + 1):
        pos[frame][1] -= piso[frame]
    track(h, "translation", pos)
    for b in range(len(P)):
        if b not in [root, 7, 14]:
            track(b, "rotation", R.from_euler("xyz", ang[:, b], degrees=True).as_quat())
    d["animations"].append(
        dict(
            name=nome,
            channels=channels,
            samplers=samplers,
            extras=dict(loop=nome in ["run", "idle", "selecao"]),
        )
    )
for malha in d["meshes"]:
    for primitiva in malha["primitives"]:
        for indice in [*primitiva["attributes"].values(), primitiva["indices"]]:
            d["bufferViews"][d["accessors"][indice]["bufferView"]]["target"] = (
                34963 if indice == primitiva["indices"] else 34962
            )
d["buffers"] = [dict(byteLength=len(buf))]
J = json.dumps(d, separators=(",", ":"), allow_nan=False).encode()
J += b" " * (-len(J) % 4)
open("vesper.glb", "wb").write(
    struct.pack("<4sIII4s", b"glTF", 2, len(J) + len(buf) + 28, len(J), b"JSON")
    + J
    + struct.pack("<I4s", len(buf), b"BIN\0")
    + buf
)
print(
    tri,
    len(parts),
    len(P),
    max(pt[1] for groups in parts.values() for v, *_ in groups.values() for pt in v),
)
open("inventario.txt", "w").write(
    f"{tri} triângulos\n{len(parts)} peças\n"
    + ", ".join(parts)
    + f"\n{len(P)} ossos e pais\n"
    + "\n".join(n + " ← " + (N[p] if p >= 0 else "origem") for n, p in zip(N, parents))
    + "\nClipes a 30 fps, intervalos desde zero\n"
    + "\n".join(
        f"{n}  0–{q}  {q/30:.3f} s  "
        + ("loop" if n in ["idle", "run", "selecao"] else "único")
        for n, q in clips.items()
    )
)
