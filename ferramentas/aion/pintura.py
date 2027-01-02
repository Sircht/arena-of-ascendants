"""Pintura do Aion. Onde mudar cor: PALETA (base, sombra, luz), tirada do sheet. Rosto em rosto()."""
import numpy as np
from boneco.pintura import Tela, mistura, HEX

PALETA = {
    "aco": ("172862", "0c102e", "495cad"),
    "pele": ("d39b74", "8a5246", "f6cda4"), "cabelo": ("3c2729", "1a1015", "6c483f"), "cabelo_claro": ("493030", "22151a", "7e564a"), "mecha": ("dcd8de", "8f8a9c", "ffffff"), "barba": ("42292a", "1e1318", "6f4a42"),
    "casaco": ("20255a", "0d0f29", "3f4b92"), "saia": ("20255a", "0d0f29", "3f4b92"), "roxo": ("5b30a3", "230e4d", "9460e2"), "forro": ("2a1b42", "130c21", "4a3370"), "creme": ("f4ecdf", "b3a4af", "fff9ee"),
    "camisa": ("3a2736", "1a111b", "5f4458"), "calca": ("342838", "17111a", "594761"), "bota": ("263568", "0e1335", "4966ac"), "luva": ("3a2742", "190f1f", "684b74"), "couro": ("5b3d32", "2a1a18", "926753"),
    "ouro": ("d6962c", "713d18", "ffdf80"), "bronze": ("6b4226", "2f1a13", "a87440"), "mostrador": ("ffd76e", "c98a30", "fff7cc"), "luz": ("ffd466", "e29a2c", "fffbe0"), "lamina": ("f0bd4c", "9a5c22", "fff8c8"),
}
OLHO = (.041, 1.802)


def rosto(t):
    """Olhos de ouro acesos, o do lado -X com o mostrador de relógio em volta; barba grisalha dos lados."""
    s = t.peca("cabeca") & (t.N[:, 2] > .1)
    xs, y = t.P[s][:, 0], t.P[s][:, 1]
    x = np.abs(xs)
    u, v = (x - OLHO[0]) / .0225, (y - OLHO[1]) / .0125
    el = lambda cx, cy, rx, ry, m=.12: np.clip((1 - np.sqrt(((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2)) / m, 0, 1)
    t.tinge(s, "7a4438", el(0, .3, 1.35, 1.9, .5) * .6)
    t.tinge(s, "b5705a", np.exp(-(((x - .068) / .016) ** 2 + ((y - 1.768) / .010) ** 2)) * .4)
    # mostrador em volta do olho -X
    r = np.hypot(xs + OLHO[0], y - OLHO[1])
    ang = np.arctan2(y - OLHO[1], xs + OLHO[0])
    anel = np.clip(1.4 - np.abs(r - .0265) / .0028, 0, 1)
    raio = np.clip(1.3 - np.abs(((ang / (np.pi / 4) + .5) % 1 - .5) * r * np.pi / 4) / .0024, 0, 1) * (r > .024) * (r < .038)
    q = np.clip(np.maximum(anel, raio), 0, 1) * (xs < 0)
    t.tinge(s, "ffd058", q)
    t.acende(s, "ffc040", q * .8)
    t.tinge(s, "fff3cf", el(0, 0, 1, .95))
    iris = el(-.05, .05, .52, 1.0) * el(0, 0, 1, 1)
    t.tinge(s, "f0a51e", iris)
    t.tinge(s, "5a2c10", el(-.05, .1, .20, .42) * iris)
    t.acende(s, "ffcf5a", el(0, 0, 1, .95) * .75)
    t.tinge(s, "22141a", np.clip(1 - np.abs(v - .95 * np.sqrt(np.clip(1 - (u / 1.08) ** 2, 0, 1)) - .12) / .42, 0, 1) * (np.abs(u) < 1.2) * (v > -.1))
    t.tinge(s, "8d4a3e", np.clip(1.3 - np.abs(y - 1.728 + x * .06) / .0032, 0, 1) * (x < .022))
    t.tinge(s, "9b5f4c", np.exp(-(((y - 1.862 - .004 * np.cos(x * 60)) / .0030) ** 2)) * (x < .055) * .45)
    t.acende(s, "d39b74", .06)
    s = t.peca("barba", "bigode")
    x = np.abs(t.P[s][:, 0])
    t.tinge(s, "b9b2b8", np.clip((x - .052) / .022, 0, 1) * np.clip(1.15 - (t.P[s][:, 1] < 1.665) * .5, 0, 1) * (.55 + .5 * t.pinc[s]) * (x < .100))


def pintar(G):
    t = Tela(G, PALETA)
    P, N, larga, pinc = t.P, t.N, t.larga, t.pinc
    t.metal(t.mat("ouro", "bronze"), frio="5e3018", brilho="ffeaa0", f=.45)
    s = t.mat("lamina")
    t.metal(s, frio="7a431c", f=.7)
    t.acende(s, "ffcf5a", .28)
    s = t.mat("ouro")
    t.acende(s, "e2a83c", .10)
    s = t.mat("luz")
    t.cor[s] = mistura(np.tile(HEX("ffc648"), (s.sum(), 1)), HEX("fffdf0"), np.clip(N[s].max(1) * .5 + pinc[s] * .4, 0, 1))
    t.acende(s, "ffd873", .95)
    s = t.mat("pele")
    t.tinge(s, "b4614c", np.clip(.86 - t.ao[s], 0, 1) * .8)
    # casaco: azul fundo na sombra, costura e um brilho roxo na luz
    s = t.mat("casaco", "saia")
    t.tinge(s, "4a2f7a", np.clip(-N[s][:, 1] * .8 + .10 + larga[s] * .6, 0, .40))
    s = t.peca("casaco") & t.mat("casaco")
    x = np.abs(P[s][:, 0])
    t.tinge(s, "12143a", np.clip(1.2 - np.abs(x - .125 - (P[s][:, 1] - 1.3) * .12) / .005, 0, 1) * (P[s][:, 2] < 0) * .8)
    # saia: dobras largas, mais clara embaixo
    s = t.mat("saia", "creme", "roxo") & t.peca("saia")
    q = np.clip((1.09 - P[s][:, 1]) / .72, 0, 1)
    dobra = np.sin(np.arctan2(P[s][:, 0], P[s][:, 2]) * 17)
    t.cor[s] = np.clip(t.cor[s] * (.80 + .32 * q + .15 * dobra * np.clip(q * 2, .3, 1))[:, None], 0, 1)
    # mostrador do relógio: doze marcas e aro escuro
    s = t.peca("relogio_face") & (N[:, 2] > .6)
    x, y = P[s][:, 0], P[s][:, 1] - 1.468
    r, a = np.hypot(x, y), np.arctan2(y, x)
    marca = np.clip(1.3 - np.abs(((a / (np.pi / 6) + .5) % 1 - .5) * r * np.pi / 6) / .0026, 0, 1) * (r > .040) * (r < .056)
    t.tinge(s, "7a4a1c", marca)
    t.tinge(s, "c98a30", np.clip((r - .054) / .010, 0, 1) * .6)
    t.acende(s, "ffcf66", np.clip(1 - marca, 0, 1) * .55)
    s = t.mat("mostrador")
    t.acende(s, "ffcf66", .2)
    # cabo da espada em tiras, couro com ponto de costura
    s = t.peca("espada_cabo")
    t.tinge(s, "8a6790", np.clip(np.sin((t.uvm[s][:, 1] + t.uvm[s][:, 0] * .5) * 200) - .4, 0, 1) * 1.2)
    # cabelo: fios largos e luz quente em cima
    s = t.mat("cabelo", "cabelo_claro", "mecha", "barba")
    fio = np.sin(t.uvm[s][:, 0] * 330 + larga[s] * 6)
    br = t.mat("mecha")[s]
    t.cor[s] = np.clip(t.cor[s] * (1 - .28 * np.clip(fio - .3, 0, 1) + .30 * np.clip(-fio - .5, 0, 1))[:, None], 0, 1)
    t.tinge(s, "966450", np.exp(-((P[s][:, 1] - 1.985 - larga[s] * .06) / .022) ** 2) * .45 * ~br)
    s = t.mat("mecha")
    t.acende(s, "e8e4ea", .14)
    # Filete marfim que atravessa a capa em diagonal, com vivo de ouro.
    s = t.peca("manto") & t.mat("roxo", "forro")
    x,y = P[s][:,0],P[s][:,1]
    d = np.abs(x - .143 + (1.55-y)*.33)
    t.tinge(s, "f6ecff", np.clip((.060-d)*170,0,1)*(.82+.15*N[s][:,1]))
    t.tinge(s, "efb651", np.clip(1.0-np.abs(d-.068)*125,0,1))
    # Metais pintados na própria geometria, sem luz adicional.
    t.metal(t.mat("aco"), frio="152855", brilho="7094ff", f=.21)
    s = t.peca("espada_face")
    x,y = P[s][:,1]-.9544, P[s][:,2]-.016
    z = np.where(y>0,.205,-.206)
    ang = np.arctan2(y-z,x)
    r = np.hypot(x,y-z)/np.where(y>0,.105,.055)
    t.tinge(s,"713816",np.clip((np.cos(ang*12)-.75)*5,0,1)*(r>.54))
    s = t.peca("espada_lamina")
    # Reflexos quebrados nas faces da lâmina, com fio claro e canal de bronze.
    u = P[s][:,1]-.9544
    v = P[s][:,2]-.016
    r = np.interp(v,[.25,.352,.404,.887,1.038,1.2],[.054,.107,.089,.076,.072,.001])
    k = np.abs(u)/r
    luz = (u > 0) ^ (v < .52 + .92*u) ^ (v > 1.01 + u)
    t.tinge(s,"b26111",np.where(luz,.23,.82))
    t.tinge(s,"ffcb45",np.where(luz,.56,.12))
    t.tinge(s,"fff2ab",np.clip((k-.80)*7,0,1))
    t.tinge(s,"8c4312",np.clip((.095-k)*13,0,1))
    s = t.peca("espada_nervura")
    t.tinge(s,"995012",.78)
    s = t.peca("dragona", "greva_aco") & t.mat("aco")
    t.tinge(s,"172e69",.52)
    s = t.mat("barba")
    t.tinge(s,"b3a8a1",np.clip((1.74-P[s][:,1])*10,0,.74))
    rosto(t)
    return t.imagem()


def material(m):
    return "Aion | Luz astral" if m in ("luz", "mostrador") else "Aion | Pintura"
