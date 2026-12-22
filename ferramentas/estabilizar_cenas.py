#!/usr/bin/env python3
"""Mantém iguais, de uma Release para a outra, os modelos 3D que não mudaram.

O Godot sorteia números internos cada vez que importa um .glb/.fbx. O resultado funciona
igual, mas os bytes mudam, e a atualização do launcher baixaria todos os modelos de novo
(uns 21 MB) mesmo quando só mudou o balance.

Uso (na Release, logo depois do --import e antes dos testes):
    python3 ferramentas/estabilizar_cenas.py PASTA_DO_CACHE VERSAO_DO_GODOT

Para cada modelo: se o arquivo, o .import dele e o script de importação são os mesmos da
Release anterior, usa o resultado guardado; se não, guarda o resultado novo.
Sem cache nada quebra: só a próxima atualização fica maior.
"""
import hashlib
import json
import re
import shutil
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
MODELOS = (".glb", ".gltf", ".fbx", ".blend", ".obj", ".dae")


def sha(*partes: bytes) -> str:
    h = hashlib.sha256()
    for p in partes:
        h.update(hashlib.sha256(p).digest())
    return h.hexdigest()


def arquivos_importados(texto: str) -> list:
    """Caminhos res:// de dest_files=[...] do .import."""
    m = re.search(r"^dest_files=(\[.*?\])", texto, re.M | re.S)
    return json.loads(m.group(1)) if m else []


def chave_do_modelo(raiz: Path, imp: Path, versao_godot: str) -> str:
    texto = imp.read_text(encoding="utf-8")
    partes = [versao_godot.encode(), imp.read_bytes(), imp.with_suffix("").read_bytes()]
    m = re.search(r'^import_script/path="res://(.+?)"', texto, re.M)
    if m:  # o script pode usar outros da mesma pasta
        for s in sorted((raiz / m.group(1)).parent.glob("*.gd")):
            partes.append(s.read_bytes())
    return sha(*partes)


def estabilizar(raiz: Path, cache: Path, versao_godot: str) -> dict:
    cache.mkdir(parents=True, exist_ok=True)
    conta = {"mantidos": 0, "novos": 0}
    usados = set()
    for imp in sorted(raiz.rglob("*.import")):
        if imp.with_suffix("").suffix.lower() not in MODELOS or not imp.with_suffix("").is_file():
            continue
        destinos = [raiz / d.removeprefix("res://") for d in arquivos_importados(imp.read_text(encoding="utf-8"))]
        if not destinos or not all(d.is_file() for d in destinos):
            continue  # não foi importado (ex.: pasta com .gdignore)
        # o .md5 ao lado diz ao Godot que o resultado está em dia: anda junto
        marca = destinos[0].with_suffix(".md5")
        if not marca.is_file():
            continue
        conjunto = destinos + [marca]
        chave = chave_do_modelo(raiz, imp, versao_godot)
        usados.add(chave)
        guardado = cache / chave
        if all((guardado / a.name).is_file() for a in conjunto):
            for a in conjunto:
                shutil.copyfile(guardado / a.name, a)
            conta["mantidos"] += 1
        else:
            shutil.rmtree(guardado, ignore_errors=True)
            guardado.mkdir()
            for a in conjunto:
                shutil.copyfile(a, guardado / a.name)
            conta["novos"] += 1
    for velho in cache.iterdir():  # não deixa o cache crescer para sempre
        if velho.is_dir() and velho.name not in usados:
            shutil.rmtree(velho)
    return conta


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("uso: estabilizar_cenas.py PASTA_DO_CACHE VERSAO_DO_GODOT")
    r = estabilizar(RAIZ, Path(sys.argv[1]), sys.argv[2])
    print("MODELOS 3D: %(mantidos)d iguais aos da Release anterior, %(novos)d novos ou mudados" % r)
