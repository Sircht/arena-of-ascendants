// Testa a tela num Chromium: todas as combinações de tipo, herói e skill.  node teste_tela.js [foto.png]
const { chromium } = require("playwright");
const path = require("path");
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1200, height: 900 } });
  const erros = [];
  p.on("pageerror", e => erros.push(e.message));
  await p.goto("file://" + path.join(__dirname, "app/index.html"));
  const r = await p.evaluate(() => {
    const ruins = []; let n = 0;
    for (const tipo in TIPOS) for (const id in HEROIS) for (const slot in SLOTS) for (const formato of ["chatgpt", "midjourney", "sd"]) {
      const t = montarPrompt({ tipo, formato, sujeito: sujeitoDoHeroi(id, tipo, slot), elemento: HEROIS[id].elemento, ambiente: "Arena de pedra", clima: "Heroico", acao: "", extra: "" });
      n++;
      if (/undefined|null|\.\.|albion|league of legends|<id>|<nome>/i.test(t)) ruins.push(id + "/" + tipo + "/" + slot);
      if ((tipo === "splash") !== t.includes("stone tribunal")) ruins.push("cenario " + tipo);
    }
    return { n, ruins: ruins.slice(0, 5) };
  });
  await p.selectOption("#tipo", "skill");
  await p.selectOption("#heroi", "brom");
  await p.selectOption("#slot", "q");
  if (!(await p.inputValue("#saida")).includes("lava fissures")) erros.push("skill do Brom não apareceu");
  await p.click("#kit");
  if ((await p.inputValue("#saida")).split("=====").length !== 13) erros.push("kit sem 6 skills");
  await p.fill("#sujeito", "my edited text");
  await p.reload();
  await p.selectOption("#tipo", "skill"); await p.selectOption("#heroi", "brom"); await p.selectOption("#slot", "q");
  if ((await p.inputValue("#sujeito")) !== "my edited text") erros.push("edição não foi guardada");
  await p.click("#restaurar");
  await p.click("#copiar");
  await p.locator("#historico button").first().waitFor({ timeout: 3000 }).catch(() => erros.push("histórico vazio"));
  await p.selectOption("#tipo", "splash"); await p.selectOption("#ambiente", "Terra de lava");
  if (process.argv[2]) await p.screenshot({ path: process.argv[2] });
  console.log(r.n, "combinações; problemas:", r.ruins, "erros:", erros);
  await b.close();
  process.exit(r.ruins.length || erros.length ? 1 : 0);
})();
