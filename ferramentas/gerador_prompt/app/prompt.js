// Monta o prompt. Sem tela aqui, para dar para testar.
function montarPrompt(o) {
  const tipo = TIPOS[o.tipo];
  const ehSkill = o.tipo === "skill", ehIcone = o.tipo === "icone";
  const limpa = t => (t || "").trim().replace(/[\s.;,]+$/, "");
  const sujeito = limpa(o.sujeito), acao = limpa(o.acao), extra = limpa(o.extra);
  const comCenario = o.tipo === "splash";
  const partes = [tipo.base];
  if (ehSkill) partes.push("Ability shown: " + (sujeito || "a symbolic magic effect"));
  else if (ehIcone) partes.push("Object: " + (sujeito || "a fantasy treasure"));
  else partes.push("Character: " + (sujeito || "an original fantasy champion"));
  if (acao) partes.push("Action and pose: " + acao);
  if (o.elemento) partes.push("Color and element: " + limpa(o.elemento));
  if (comCenario && AMBIENTES[o.ambiente]) partes.push("Setting: " + AMBIENTES[o.ambiente]);
  if (CLIMAS[o.clima]) partes.push("Mood: " + CLIMAS[o.clima]);
  if (extra) partes.push("Extra details: " + extra);
  const corpo = partes.map(p => p.replace(/\.$/, "") + ".").join("\n");
  const semFundo = !comCenario && !ehSkill ? ", transparent PNG" : "";

  if (o.formato === "midjourney") {
    return (corpo + "\n" + DNA).replace(/\n/g, " ") + " --ar " + tipo.ar + " --no " + PROIBIDO;
  }
  if (o.formato === "sd") {
    return "PROMPT:\n" + corpo + "\n" + DNA + "\n\nNEGATIVE PROMPT:\n" + PROIBIDO + "\n\nSIZE: " + tipo.tamanho;
  }
  return corpo + "\n\n" + DNA + "\n\nFormat: " + tipo.ar + " aspect ratio, final size " + tipo.tamanho + semFundo +
    ". Do not include: " + PROIBIDO + ".";
}

function sujeitoDoHeroi(id, tipo, slot) {
  const h = HEROIS[id];
  if (!h) return "";
  if (tipo === "skill") {
    const s = h.skills[slot];
    return s[1] + " (ability \"" + s[0] + "\" of a hero themed on " + h.elemento + "; show only the effect or a fragment of the hero, not the full body)";
  }
  if (tipo === "icone") return "an item that belongs to this hero: " + h.visual;
  return h.visual;
}
