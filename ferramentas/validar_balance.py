#!/usr/bin/env python3
"""Valida schema/limites do balance e simula DPS/burst por heroi.
Uso: python3 ferramentas/validar_balance.py [--json]  (exit 1 se fora dos limites)"""
import json, sys
from pathlib import Path
RAIZ = Path(__file__).resolve().parent.parent
LIMITES = {"vida": (600, 2200), "velocidade": (100, 220), "forca": (0, 200), "poder_magico": (0, 200), "defesa_fisica": (0, 100), "resistencia_magica": (0, 100), "penetracao_fisica_pct": (0, 60), "penetracao_magica_pct": (0, 60)}
# Teto por papel: assassino e atiradora batem mais, suporte e tanque entregam utilidade.
# So barra exagero absurdo, balance fino e decisao de quem joga.
TETOS_DPS = {"Assassino": 650, "Atiradora": 600, "Lutador": 600, "Controle": 550, "Tanque": 500, "Suporte": 450}
TETO_DPS_PADRAO = 650
PISO_DPS = 40
def num(v):
    return float(v) if isinstance(v, (int, float)) else 0.0
def main():
    b = json.loads((RAIZ / "data/balance.json").read_text())
    erros, linhas = [], []
    herois = {k: v for k, v in b.items() if isinstance(v, dict) and "vida" in v and "skills" in v}
    if len(herois) < 8:
        erros.append(f"herois insuficientes: {len(herois)}")
    for nome, h in sorted(herois.items()):
        for campo, (lo, hi) in LIMITES.items():
            if campo in h and not lo <= num(h[campo]) <= hi:
                erros.append(f"{nome}.{campo}={h[campo]} fora de [{lo},{hi}]")
        dps = burst = 0.0
        for slot in "bqers":
            sk = h.get("skills", {}).get(slot)
            if not isinstance(sk, dict):
                erros.append(f"{nome}.skills.{slot} ausente"); continue
            rec = num(sk.get("recarga"))
            if rec and not 0.15 <= rec <= 180:
                erros.append(f"{nome}.{slot}.recarga={rec} fora de [0.3,180]")
            dano = num(sk.get("dano"))
            if dano > 500:
                erros.append(f"{nome}.{slot}.dano={dano} > 500")
            if slot in "bqer" and rec:  # basico entra: Vorana tem 5 projeteis (assume ate 3 acertando)
                escala = num(sk.get("escala_magia")) * num(h.get("poder_magico")) + num(sk.get("escala_forca")) * num(h.get("forca"))
                if slot == "b" and num(sk.get("dano_final")):  # combo de 3 golpes: 2 normais e o final, cada um no seu tempo
                    dps += (2 * (dano + escala) + num(sk.get("dano_final")) + escala) / (2 * rec + (num(sk.get("recarga_final")) or rec))
                else:
                    dps += (dano + escala) * min(max(1.0, num(sk.get("quantidade")) or 1.0), 3.0) / rec
                burst += dano
        linhas.append({"heroi": nome, "papel": h.get("papel", ""), "vida": num(h.get("vida")), "velocidade": num(h.get("velocidade")), "dps_skills": round(dps, 1), "burst_qer": round(burst, 1)})
    for l in linhas:
        teto = TETOS_DPS.get(l["papel"], TETO_DPS_PADRAO)
        if l["dps_skills"] > teto:
            erros.append(f"{l['heroi']} dps_{l['dps_skills']} acima do teto de {l['papel'] or 'papel desconhecido'} ({teto})")
        if l["dps_skills"] < PISO_DPS:
            erros.append(f"{l['heroi']} dps_{l['dps_skills']} abaixo do piso ({PISO_DPS}), provavel erro de formato")
        if l["burst_qer"] > 700:
            erros.append(f"{l['heroi']} burst_qer={l['burst_qer']} > 700")
    pag = json.loads((RAIZ / "data/pagamento.json").read_text())
    if pag.get("ligado") is not False:
        erros.append("loja/pagamento deve ficar fechado (ligado=false)")
    adm = json.loads((RAIZ / "data/adm.json").read_text())
    extras = set(adm.get("contas", [])) - {"Christopher", "Saint"}
    if extras:
        erros.append(f"adm fora do criador: {sorted(extras)}")
    if "--json" in sys.argv:
        print(json.dumps({"tetos_dps": TETOS_DPS, "herois": linhas, "erros": erros}, ensure_ascii=False, indent=1))
    else:
        for l in sorted(linhas, key=lambda x: -x["dps_skills"]):
            print(l)
        print(f"erros={len(erros)}")
        [print("ERRO:", e) for e in erros]
    return 1 if erros else 0
if __name__ == "__main__":
    raise SystemExit(main())
