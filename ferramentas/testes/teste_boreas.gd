extends RefCounted
# Boreas: cooldown de recongelar o mesmo alvo + parar para castar (balance.json).
const COMBATE := preload("res://combate/combate.gd")
const SM := preload("res://herois/skills_mag.gd")
static func rodar(sim) -> Array:
    var f := []
    var cfg: Dictionary = sim.BAL.get("mag", {})
    var cd := float(cfg.get("cooldown_congelar_mesmo_alvo_s", 0.0))
    var tempo := float(cfg.get("tempo_parado_castando_s", 0.0))
    if cd <= 0.0:
        f.append("boreas: cooldown_congelar_mesmo_alvo_s ausente/zero")
    if not bool(cfg.get("parar_para_castar", false)) or tempo <= 0.0 or tempo > 1.0:
        f.append("boreas: parar_para_castar/tempo_parado_castando_s invalido")
    var a = sim.make_team_fighter("war", 1, 0)
    var b = sim.make_team_fighter("war", 1, 1)
    var t0: float = sim.gtime
    for t in [a, b]:
        t.cold = 0.0; t.frz = 0.0; t.imm = 0.0; t.congelar_cd_ate = 0.0
    sim.gtime = 100.0
    COMBATE.frio(sim, a, 3.0)
    if a.frz <= 0.0:
        f.append("boreas: 3 de frio nao congelou")
    if a.congelar_cd_ate < 100.0 + cd - 0.01:
        f.append("boreas: cooldown do mesmo alvo nao armado")
    a.frz = 0.0; a.imm = 0.0
    COMBATE.frio(sim, a, 3.0)
    if a.cold > 0.0 or a.frz > 0.0:
        f.append("boreas: mesmo alvo reacumulou frio no cooldown")
    COMBATE.frio(sim, b, 1.0)
    if b.cold <= 0.0:
        f.append("boreas: outro alvo nao acumulou frio")
    sim.gtime = a.congelar_cd_ate + 0.01
    COMBATE.frio(sim, a, 1.0)
    if a.cold <= 0.0:
        f.append("boreas: frio nao voltou apos o cooldown")
    var m = sim.make_team_fighter("mag", 0, 0)
    var cls0: String = m.cls
    m.cls = "mag"; m.lock = 0.0; m.lmv = 1.0
    SM.parar_para_castar(sim, m)
    if m.lmv != 0.0 or m.lock < tempo - 0.001:
        f.append("boreas: parar_para_castar nao parou o movimento")
    m.cls = cls0; m.lock = 0.0; m.lmv = 1.0
    for t in [a, b]:
        t.cold = 0.0; t.frz = 0.0; t.imm = 0.0; t.congelar_cd_ate = 0.0
    sim.gtime = t0
    return f
