"""Executar após assinar o jogo e fechar o ZIP. Não publica arquivos."""
from pathlib import Path
import hashlib
import json
import sys
from zipfile import ZipFile


def digest(stream):
    h = hashlib.sha256()
    for block in iter(lambda: stream.read(1024 * 1024), b""):
        h.update(block)
    return h.hexdigest()


def generate(archive, build):
    if build < 1 or archive.name != "ArenaOfAscendants-windows.zip":
        raise ValueError("Build ou nome inválido")
    names = ["Arena of Ascendants.exe", "Arena of Ascendants.pck"]
    with archive.open("rb") as stream:
        sha = digest(stream)
    items = []
    with ZipFile(archive) as z:
        if sorted(z.namelist()) != names:
            raise ValueError("O ZIP deve conter só o EXE e o PCK na raiz.")
        for name in names:
            entry = z.getinfo(name)
            if not 0 < entry.file_size <= 2**31 or entry.external_attr >> 28 not in (0, 8):
                raise ValueError("Tipo ou tamanho inválido")
            with z.open(entry) as stream:
                items.append(dict(name=name, sha256=digest(stream), size=entry.file_size))
    result = dict(build=build, zip_sha256=sha, launcher_name=build > 62, files=items)
    archive.with_suffix(".manifest.json").write_text(json.dumps(result, indent=2)+"\n", encoding="utf8")
    archive.with_suffix(".zip.sha256").write_text(f"{sha}  {archive.name}\n", encoding="ascii")


if __name__ == "__main__":
    generate(Path(sys.argv[1]), int(sys.argv[2]))
