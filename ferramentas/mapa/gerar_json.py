# Gera data/mapas3d/kit_modular.json e arena_definitiva.json a partir de kit.py e layout.py.
# Uso: python3 ferramentas/mapa/gerar_json.py   (depois: python3 ferramentas/mapa/valida.py data/mapas3d)
import json, sys
from layout import LAYOUT
from kit import KIT
import os
R = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
def compact(o):
    return json.dumps(o, ensure_ascii=False, separators=(", ", ": "))
# kit: uma peça por bloco, partes uma por linha
L = ["{"]
for k in ("_LEIA", "grade"):
    L.append(f' "{k}": {compact(KIT[k])},')
L.append(' "terreno": {')
ts = list(KIT["terreno"].items())
for n, (k, v) in enumerate(ts):
    L.append(f'  {compact(k)}: {compact(v)}' + ("," if n < len(ts)-1 else ""))
L.append(' },')
L.append(' "pecas": {')
ps = list(KIT["pecas"].items())
for n, (k, v) in enumerate(ps):
    L.append(f'  "{k}": {{')
    items = list(v.items())
    for m, (a, b) in enumerate(items):
        end = "," if m < len(items)-1 else ""
        if a == "partes":
            L.append('   "partes": [')
            for q, p in enumerate(b):
                L.append('    ' + compact(p) + ("," if q < len(b)-1 else ""))
            L.append('   ]' + end)
        else:
            L.append(f'   "{a}": {compact(b)}{end}')
    L.append('  }' + ("," if n < len(ps)-1 else ""))
L.append(' },')
L.append(f' "automaticas": {compact(KIT["automaticas"])}')
L.append("}")
open(R + "/data/mapas3d/kit_modular.json", "w").write("\n".join(L) + "\n")
# layout
L = ["{"]
keys = list(LAYOUT.keys())
for n, k in enumerate(keys):
    v = LAYOUT[k]; end = "," if n < len(keys)-1 else ""
    if k == "terreno" or k == "pecas" or k == "ligacoes":
        L.append(f' "{k}": [')
        for q, p in enumerate(v):
            L.append('  ' + compact(p) + ("," if q < len(v)-1 else ""))
        L.append(' ]' + end)
    elif isinstance(v, dict) and k in ("zonas", "mecanicas"):
        L.append(f' "{k}": {{')
        it = list(v.items())
        for q, (a, b) in enumerate(it):
            L.append(f'  "{a}": {compact(b)}' + ("," if q < len(it)-1 else ""))
        L.append(' }' + end)
    else:
        L.append(f' "{k}": {compact(v)}{end}')
L.append("}")
open(R + "/data/mapas3d/arena_definitiva.json", "w").write("\n".join(L) + "\n")
