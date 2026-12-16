# Gera o clipe andar_mirando da Lyra no GLB da main, sem remodelar nada.
# Pernas, quadril (sobe e desce) e capa vêm do walk. Tronco, cabeça, braços,
# mãos, corda e flecha vêm do charge, que já é a pose de mira segurada.
# Uso: python3 ferramentas/gerar_lyra_andar_mirando.py [entrada.glb] [saida.glb]
import copy, json, struct, sys

ENTRADA = sys.argv[1] if len(sys.argv) > 1 else "assets/arc/3d/lyra.glb"
SAIDA = sys.argv[2] if len(sys.argv) > 2 else ENTRADA
UPPER = {"spine", "chest", "head", "upper_arm.R", "forearm.R", "hand.R",
         "upper_arm.L", "forearm.L", "hand.L", "corda", "flecha"}

d = open(ENTRADA, "rb").read()
assert d[:4] == b"glTF"
jlen = struct.unpack("<I", d[12:16])[0]
gltf = json.loads(d[20:20 + jlen])
off = 20 + jlen
blen = struct.unpack("<I", d[off:off + 4])[0]
assert d[off + 4:off + 8] == b"BIN\x00"
binario = bytearray(d[off + 8:off + 8 + blen])
nodes = [n.get("name") for n in gltf["nodes"]]
anims = {a["name"]: a for a in gltf["animations"]}
assert "walk" in anims and "charge" in anims, "GLB sem walk ou charge"

def ler_accessor(idx):
    acc = gltf["accessors"][idx]
    view = gltf["bufferViews"][acc["bufferView"]]
    comp = {5126: "f", 5123: "H", 5125: "I"}[acc["componentType"]]
    ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
    stride = view.get("byteStride", struct.calcsize(comp) * ncomp)
    base = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    return [struct.unpack_from("<" + comp * ncomp, binario, base + i * stride)
            for i in range(acc["count"])]

def novo_accessor(valores, tipo):
    while len(binario) % 4:
        binario.extend(b"\x00")
    inicio = len(binario)
    for v in valores:
        binario.extend(struct.pack("<" + "f" * len(v), *v))
    gltf["bufferViews"].append({"buffer": 0, "byteOffset": inicio,
                                 "byteLength": len(binario) - inicio})
    acc = {"bufferView": len(gltf["bufferViews"]) - 1, "componentType": 5126,
           "count": len(valores), "type": tipo,
           "min": [min(v[i] for v in valores) for i in range(len(valores[0]))],
           "max": [max(v[i] for v in valores) for i in range(len(valores[0]))]}
    gltf["accessors"].append(acc)
    return len(gltf["accessors"]) - 1

def slerp(a, b, t):
    dot = sum(x * y for x, y in zip(a, b))
    if dot < 0:
        b = tuple(-x for x in b); dot = -dot
    if dot > 0.9995:
        r = tuple(a[i] + t * (b[i] - a[i]) for i in range(4))
    else:
        import math
        th = math.acos(max(-1.0, min(1.0, dot))); s = math.sin(th)
        r = tuple((math.sin((1 - t) * th) * a[i] + math.sin(t * th) * b[i]) / s
                  for i in range(4))
    n = sum(x * x for x in r) ** 0.5
    return tuple(x / n for x in r)

# quadril: metade do balanço do walk, metade da pose de mira, tronco não torce
walk, charge = anims["walk"], anims["charge"]
def canal(anim, nome, caminho):
    for c in anim["channels"]:
        if nodes[c["target"]["node"]] == nome and c["target"]["path"] == caminho:
            return c
    raise KeyError(nome + "/" + caminho)

hips_walk = canal(walk, "hips", "rotation")
hips_charge = canal(charge, "hips", "rotation")
q_walk = ler_accessor(walk["samplers"][hips_walk["sampler"]]["output"])
q_charge = ler_accessor(charge["samplers"][hips_charge["sampler"]]["output"])[0]
q_misto = [slerp(q, q_charge, 0.55) for q in q_walk]
acc_hips = novo_accessor(q_misto, "VEC4")

nova = {"name": "andar_mirando", "channels": [], "samplers": []}
for c in walk["channels"]:
    nome = nodes[c["target"]["node"]]
    origem = charge if nome in UPPER else walk
    canal_origem = canal(origem, nome, c["target"]["path"])
    sampler = copy.deepcopy(origem["samplers"][canal_origem["sampler"]])
    if nome == "hips" and c["target"]["path"] == "rotation":
        sampler["output"] = acc_hips
    nova["samplers"].append(sampler)
    nova["channels"].append({"sampler": len(nova["samplers"]) - 1,
                              "target": copy.deepcopy(c["target"])})
gltf["animations"] = [a for a in gltf["animations"] if a["name"] != "andar_mirando"] + [nova]
gltf["buffers"][0]["byteLength"] = len(binario)

texto = json.dumps(gltf, separators=(",", ":")).encode()
texto += b" " * ((4 - len(texto) % 4) % 4)
binario += b"\x00" * ((4 - len(binario) % 4) % 4)
total = 12 + 8 + len(texto) + 8 + len(binario)
with open(SAIDA, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, total))
    f.write(struct.pack("<I", len(texto)) + b"JSON" + texto)
    f.write(struct.pack("<I", len(binario)) + b"BIN\x00" + binario)
print("andar_mirando gerado:", SAIDA, len(nova["channels"]), "canais")
