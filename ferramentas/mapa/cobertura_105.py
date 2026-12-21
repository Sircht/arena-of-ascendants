# Cobertura baixa do mapa 105: pedras em grade, so em chao livre 3x3.
def cobertura(terreno, cel, existentes, livres):
    ocup = [(x, z) for _, x, z, _ in existentes]
    fora = []
    for x in range(-45, 1, 6):
        for z in range(-45, 46, 6):
            if (24 <= abs(x) <= 36 and abs(z) <= 14) or (abs(x) < 18 and abs(z) < 18) or (abs(x) >= 42 and abs(z) >= 42):
                continue
            i = int((x + 52.5) / cel)
            j = int((z + 52.5) / cel)
            viz = [terreno[jj][ii] for jj in range(j - 1, j + 2) for ii in range(i - 1, i + 2)]
            viz2 = [terreno[jj][51 - ii] for jj in range(j - 1, j + 2) for ii in range(i - 1, i + 2)]
            if any(c in "~=-" for c in viz + viz2):
                continue
            if any((x - a) ** 2 + (z - b) ** 2 < 25 for a, b in ocup):
                continue
            if any((x - a) ** 2 + (z - b) ** 2 < 25 for a, b in livres):
                continue
            oeste = "pedra_musgo" if z < 0 else "pedra_areia"
            leste = "pedra_gelo" if z < 0 else "pedra_vulcanica"
            fora.append((oeste, x, z, 0))
            if x != 0:
                fora.append((leste, -x, z, 0))
    return fora
