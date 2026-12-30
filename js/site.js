// Arena of Ascendants, site. Dados em dados/herois.json, dados/patch-notes.json e dados/site.json.
// Trocar heroi, nota ou versao do download e editar o JSON, sem mexer aqui.
"use strict";
const $ = (s) => document.querySelector(s);
const semAcento = (t) => (t || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
const reduzMovimento = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
const focoCss = (h) => `${Math.round(h.foco[0] * 100)}% ${Math.round(h.foco[1] * 100)}%`;
const papeisDe = (h) => (Array.isArray(h.papeis) && h.papeis.length ? h.papeis : [h.papel]);
const rotuloPapeis = (h) => papeisDe(h).join(" / ");

let herois = [], palcoIds = [], notas = [];
let palcoAtual = 0, palcoTimer = null, palcoPausado = reduzMovimento, camadaAtiva = "a";
let papelFiltro = "Todos", patchFiltro = "Todas", patchHeroiFiltro = "Todos", patchTipoFiltro = "Todos", fichaIndice = 0;
let observadorSumario = null;

async function carrega(caminho) {
  const r = await fetch(caminho);
  if (!r.ok) throw new Error(caminho);
  return r.json();
}

/* ---------- Palco ---------- */
function montaSeletor() {
  const caixa = $("#palco-seletor");
  caixa.innerHTML = "";
  palcoIds.forEach((id, i) => {
    const h = herois.find((x) => x.id === id);
    const b = document.createElement("button");
    b.type = "button";
    b.className = "retrato";
    b.setAttribute("role", "tab");
    b.setAttribute("aria-label", `Mostrar ${h.nome} no palco`);
    b.innerHTML = `<img src="${h.arte}" alt="" loading="lazy" style="object-position:${focoCss(h)}">`;
    b.addEventListener("click", () => { mostraPalco(i); reiniciaRotacao(); });
    caixa.appendChild(b);
  });
}

function mostraPalco(i) {
  palcoAtual = (i + palcoIds.length) % palcoIds.length;
  const h = herois.find((x) => x.id === palcoIds[palcoAtual]);
  document.documentElement.style.setProperty("--acento", h.cor);
  $("#palco-olho").textContent = `${rotuloPapeis(h)}, dificuldade ${h.dificuldade} de 3`;
  $("#palco-nome").textContent = h.nome.toUpperCase();
  $("#palco-titulo").textContent = h.titulo;
  $("#palco-frase").textContent = h.frase;
  $("#palco-letra").textContent = h.nome[0];
  const entra = camadaAtiva === "a" ? $("#palco-img-b") : $("#palco-img-a");
  const sai = camadaAtiva === "a" ? $("#palco-img-a") : $("#palco-img-b");
  entra.src = h.arte;
  entra.style.objectPosition = focoCss(h);
  entra.classList.add("ativa");
  sai.classList.remove("ativa");
  camadaAtiva = camadaAtiva === "a" ? "b" : "a";
  document.querySelectorAll(".retrato").forEach((r, j) => {
    r.classList.toggle("ativo", j === palcoAtual);
    r.setAttribute("aria-selected", j === palcoAtual ? "true" : "false");
  });
}

function reiniciaRotacao() {
  clearInterval(palcoTimer);
  if (palcoPausado) return;
  palcoTimer = setInterval(() => mostraPalco(palcoAtual + 1), 6000);
}

function ligaPalco() {
  const botao = $("#palco-pausa");
  const atualiza = () => {
    botao.textContent = palcoPausado ? "Retomar rotação" : "Pausar rotação";
    botao.setAttribute("aria-pressed", palcoPausado ? "true" : "false");
  };
  botao.addEventListener("click", () => { palcoPausado = !palcoPausado; atualiza(); reiniciaRotacao(); });
  atualiza();
  document.addEventListener("keydown", (e) => {
    if (e.target.matches("input,textarea") || !$("#ficha-fundo").hidden) return;
    if (e.key === "ArrowRight") { mostraPalco(palcoAtual + 1); reiniciaRotacao(); }
    if (e.key === "ArrowLeft") { mostraPalco(palcoAtual - 1); reiniciaRotacao(); }
  });
  const pedido = new URLSearchParams(location.search).get("heroi");
  const indice = palcoIds.indexOf(pedido);
  montaSeletor();
  mostraPalco(indice >= 0 ? indice : 0);
  reiniciaRotacao();
  palcoIds.forEach((id) => { const img = new Image(); img.src = herois.find((h) => h.id === id).arte; });
}

/* ---------- Grade e ficha ---------- */
function montaFiltros(caixaId, valores, atual, aoClicar) {
  const caixa = $(caixaId);
  caixa.innerHTML = "";
  valores.forEach((v) => {
    const b = document.createElement("button");
    b.type = "button";
    b.className = "chip" + (v === atual ? " ativo" : "");
    b.textContent = v;
    b.setAttribute("aria-pressed", v === atual ? "true" : "false");
    b.addEventListener("click", () => aoClicar(v));
    caixa.appendChild(b);
  });
}

function desenhaGrade() {
  const busca = semAcento($("#busca-heroi").value);
  const lista = herois.filter((h) =>
    (papelFiltro === "Todos" || papeisDe(h).includes(papelFiltro)) &&
    semAcento(`${h.nome} ${h.titulo} ${rotuloPapeis(h)}`).includes(busca));
  const grade = $("#grade-herois");
  grade.innerHTML = "";
  lista.forEach((h) => {
    const c = document.createElement("button");
    c.type = "button";
    c.className = "cartao";
    c.style.setProperty("--acento-cartao", h.cor);
    c.setAttribute("aria-label", `Abrir ficha de ${h.nome}`);
    c.innerHTML = `<span class="mini"><img src="${h.arte}" alt="Splash de ${h.nome}" loading="lazy" style="object-position:${focoCss(h)}"></span>
      <span class="corpo"><h3>${h.nome}</h3><p class="titulo">${h.titulo}</p><p class="frase">${h.frase}</p>
      <span class="meta"><b>${rotuloPapeis(h)}</b><span>Dificuldade ${h.dificuldade} de 3</span></span></span>`;
    c.addEventListener("click", () => abreFicha(herois.indexOf(h)));
    grade.appendChild(c);
  });
  $("#contagem-herois").textContent = lista.length === herois.length
    ? `Mostrando os ${herois.length} heróis.`
    : `Mostrando ${lista.length} de ${herois.length} heróis.`;
  $("#herois-vazio").hidden = lista.length > 0;
}

function abreFicha(i) {
  fichaIndice = (i + herois.length) % herois.length;
  const h = herois[fichaIndice];
  const img = $("#ficha-img");
  img.src = h.arte;
  img.alt = `Splash de ${h.nome}`;
  img.style.objectPosition = focoCss(h);
  $("#ficha-olho").textContent = `${rotuloPapeis(h)}, dificuldade ${h.dificuldade} de 3`;
  $("#ficha-olho").style.color = h.cor;
  $("#ficha-nome").textContent = h.nome.toUpperCase();
  $("#ficha-titulo").textContent = h.titulo;
  $("#ficha-frase").textContent = h.frase;
  $("#ficha-terra").textContent = h.terra ? `Terra: ${h.terra}` : "";
  $("#ficha-lore").textContent = h.lore;
  $("#ficha-habilidades").innerHTML = h.habilidades.map((s) =>
    `<li><span class="tecla">${s.tecla}</span><span class="nome">${s.nome}</span><span class="desc">${s.desc}</span></li>`).join("");
  $("#ficha-posicao").textContent = `${fichaIndice + 1} de ${herois.length}`;
  $("#ficha-fundo").hidden = false;
  document.body.style.overflow = "hidden";
  $("#fechar-ficha").focus();
}

function fechaFicha() {
  $("#ficha-fundo").hidden = true;
  document.body.style.overflow = "";
}

function ligaHerois() {
  const papeis = ["Todos", ...new Set(herois.flatMap(papeisDe))];
  const desenhaFiltros = () => montaFiltros("#filtros-papel", papeis, papelFiltro, (v) => {
    papelFiltro = v; desenhaFiltros(); desenhaGrade();
  });
  desenhaFiltros();
  desenhaGrade();
  $("#busca-heroi").addEventListener("input", desenhaGrade);
  $("#fechar-ficha").addEventListener("click", fechaFicha);
  $("#ficha-anterior").addEventListener("click", () => abreFicha(fichaIndice - 1));
  $("#ficha-proximo").addEventListener("click", () => abreFicha(fichaIndice + 1));
  $("#ficha-fundo").addEventListener("click", (e) => { if (e.target.id === "ficha-fundo") fechaFicha(); });
  document.addEventListener("keydown", (e) => {
    if ($("#ficha-fundo").hidden) return;
    if (e.key === "Escape") fechaFicha();
    if (e.key === "ArrowRight") abreFicha(fichaIndice + 1);
    if (e.key === "ArrowLeft") abreFicha(fichaIndice - 1);
  });
  const fichaPedido = new URLSearchParams(location.search).get("ficha");
  const indice = herois.findIndex((h) => h.id === fichaPedido);
  if (indice >= 0) abreFicha(indice);
}

/* ---------- Patch notes ---------- */
const TIPOS_MUDANCA = [
  { id: "buff", rotulo: "Buffs", selo: "Buff" },
  { id: "nerf", rotulo: "Nerfs", selo: "Nerf" },
  { id: "ajuste", rotulo: "Ajustes", selo: "Ajuste" },
  { id: "misto", rotulo: "Ajustes", selo: "Ajuste misto" },
  { id: "correcao", rotulo: "Correções", selo: "Correção" },
];
const rotuloTipo = (id) => (TIPOS_MUDANCA.find((t) => t.id === id) || {}).rotulo || id;
const heroiPorId = (id) => herois.find((h) => h.id === id);
const mudancasOrdenadas = (n) => [...(n.mudancas_herois || [])].sort((a, b) =>
  (heroiPorId(a.heroi_id)?.nome || a.heroi_id).localeCompare(heroiPorId(b.heroi_id)?.nome || b.heroi_id, "pt-BR"));

function contadoresNota(n) {
  const c = { buff: 0, nerf: 0, ajuste: 0, correcao: (n.correcoes || []).length };
  (n.mudancas_herois || []).forEach((m) => {
    if (m.direcao === "misto") c.ajuste += 1;
    else if (c[m.direcao] !== undefined) c[m.direcao] += 1;
  });
  return c;
}
function tiposDaNota(n) {
  const tipos = new Set((n.mudancas_herois || []).map((m) => rotuloTipo(m.direcao)));
  if ((n.correcoes || []).length) tipos.add("Correções");
  if ((n.sistema || []).length) tipos.add("Ajustes");
  return tipos;
}
function retratosNota(n, limite) {
  const afetados = mudancasOrdenadas(n).map((m) => heroiPorId(m.heroi_id)).filter(Boolean);
  if (!afetados.length) return "";
  const visiveis = limite ? afetados.slice(0, limite) : afetados;
  const resto = afetados.length - visiveis.length;
  return `<span class="nota-retratos">${visiveis.map((h) =>
    `<span class="mini-retrato" title="${h.nome}"><img src="${h.arte}" alt="${h.nome}" loading="lazy" style="object-position:${focoCss(h)}"></span>`).join("")}
    ${resto > 0 ? `<span class="mini-retrato mini-mais">+${resto}</span>` : ""}
    <span class="nota-afetados">${afetados.map((h) => h.nome).join(", ")}</span></span>`;
}
function selosContadores(n) {
  const c = contadoresNota(n);
  const partes = [["Buffs", c.buff], ["Nerfs", c.nerf], ["Ajustes", c.ajuste], ["Correções", c.correcao]]
    .filter(([, v]) => v > 0).map(([r, v]) => `<span class="contador-tipo">${r} <b>${v}</b></span>`);
  return partes.length ? `<span class="nota-contadores">${partes.join("")}</span>` : "";
}

function desenhaNotas() {
  const lista = notas.filter((n) =>
    (patchFiltro === "Todas" || n.categoria === patchFiltro) &&
    (patchHeroiFiltro === "Todos" || (n.mudancas_herois || []).some((m) => m.heroi_id === patchHeroiFiltro)) &&
    (patchTipoFiltro === "Todos" || tiposDaNota(n).has(patchTipoFiltro)));
  const caixa = $("#lista-notas");
  caixa.innerHTML = "";
  lista.forEach((n, i) => {
    const atual = n.id === notas[0].id;
    const b = document.createElement("button");
    b.type = "button";
    b.className = "nota" + (atual ? " nota-atual" : " nota-compacta");
    b.innerHTML = `<span class="cat">${atual ? "Versão atual" : n.categoria}</span>
      <span class="nota-texto"><h3>${n.titulo}</h3><p>${n.resumo}</p>
      <span class="nota-meta-linha">${n.versao} · ${n.data}</span>
      ${selosContadores(n)}${retratosNota(n, 6)}</span>
      <span class="fonte">${n.fonte}</span>`;
    b.addEventListener("click", () => abreNota(n));
    caixa.appendChild(b);
  });
  $("#contagem-notas").textContent = lista.length === notas.length
    ? `Mostrando as ${notas.length} notas, versão atual primeiro.`
    : `Mostrando ${lista.length} de ${notas.length} notas.`;
  $("#notas-vazio").hidden = lista.length > 0;
}

function mapaDaNota(n) {
  const mudancas = mudancasOrdenadas(n);
  if (!mudancas.length) return "";
  const grupos = ["Buffs", "Nerfs", "Ajustes", "Correções"].map((rotulo) => {
    const doGrupo = mudancas.filter((m) => rotuloTipo(m.direcao) === rotulo);
    const itens = doGrupo.length ? doGrupo.map((m) => {
      const h = heroiPorId(m.heroi_id);
      if (!h) return "";
      return `<a class="mapa-heroi" href="#nota-heroi-${h.id}" data-ancora="nota-heroi-${h.id}">
        <span class="mapa-retrato"><img src="${h.arte}" alt="" loading="lazy" style="object-position:${focoCss(h)}"></span>
        <span>${h.nome}</span><small>${m.selo}</small></a>`;
    }).join("") : `<p class="mapa-vazio">Nenhum nesta nota.</p>`;
    return `<div class="mapa-grupo mapa-${semAcento(rotulo)}"><h5>${rotulo} <b>${doGrupo.length}</b></h5><div class="mapa-itens">${itens}</div></div>`;
  }).join("");
  return `<section class="nota-secao" id="nota-mapa"><h4>Mapa da nota</h4>
    <p class="nota-comentario">Quem subiu, quem caiu e o que foi ajuste ou correção. Clique no retrato para ir direto ao herói.</p>
    <div class="mapa">${grupos}</div></section>`;
}

function cartaoHeroiNota(m) {
  const h = heroiPorId(m.heroi_id);
  if (!h) return "";
  const linhas = (m.alteracoes || []).map((a) => {
    const valores = a.antigo || a.novo
      ? `<span class="antes-depois"><span class="antes">${a.antigo || "Sem valor antigo na nota"}</span>
         <span class="seta" aria-hidden="true">→</span><span class="depois">${a.novo || "Sem valor novo na nota"}</span></span>` : "";
    return `<li><span class="alt-hab">${a.habilidade}</span><span class="alt-atr">${a.atributo}</span>
      ${valores}<span class="alt-texto">${a.texto || ""}</span></li>`;
  }).join("");
  return `<article class="cartao-heroi-nota" id="nota-heroi-${h.id}" tabindex="-1">
    <div class="cartao-heroi-topo">
      <span class="cartao-retrato"><img src="${h.arte}" alt="Splash de ${h.nome}" loading="lazy" style="object-position:${focoCss(h)}"></span>
      <div><h5>${h.nome.toUpperCase()}</h5><p class="cartao-papel">${rotuloPapeis(h)} · ${h.titulo}</p></div>
      <span class="selo-direcao selo-${m.direcao}">${m.selo}</span>
    </div>
    <p class="nota-comentario">${m.justificativa || ""}</p>
    <ul class="alteracoes">${linhas}</ul></article>`;
}

function abreNota(n) {
  $("#leitura-meta").textContent = `${n.categoria} · ${n.versao} · ${n.data} · ${n.fonte}`;
  $("#leitura-titulo").textContent = n.titulo;
  $("#leitura-resumo").textContent = n.resumo;
  const mudancas = mudancasOrdenadas(n);
  const secoes = [];
  let corpo = (n.introducao || []).filter((p) => p !== n.resumo).map((p) => `<p class="nota-intro">${p}</p>`).join("");
  if (mudancas.length) { corpo += mapaDaNota(n); secoes.push(["nota-mapa", "Mapa da nota", mudancas.length]); }
  if ((n.sistema || []).length) {
    corpo += `<section class="nota-secao" id="nota-sistema"><h4>Sistema e geral</h4>` +
      n.sistema.map((s) => `<div class="nota-bloco"><h5>${s.titulo}</h5><p>${s.texto}</p></div>`).join("") + `</section>`;
    secoes.push(["nota-sistema", "Sistema e geral", n.sistema.length]);
  }
  if (mudancas.length) {
    corpo += `<section class="nota-secao" id="nota-herois"><h4>Heróis</h4>` +
      mudancas.map(cartaoHeroiNota).join("") + `</section>`;
    secoes.push(["nota-herois", "Heróis", mudancas.length]);
    mudancas.forEach((m) => {
      const h = heroiPorId(m.heroi_id);
      if (h) secoes.push([`nota-heroi-${h.id}`, h.nome, (m.alteracoes || []).length]);
    });
  }
  if ((n.correcoes || []).length) {
    corpo += `<section class="nota-secao" id="nota-correcoes"><h4>Correções</h4>` +
      n.correcoes.map((s) => `<div class="nota-bloco"><h5>${s.titulo}</h5><p>${s.texto}</p></div>`).join("") + `</section>`;
    secoes.push(["nota-correcoes", "Correções", n.correcoes.length]);
  }
  $("#leitura-corpo").innerHTML = corpo;
  $("#leitura-sumario").innerHTML = secoes.map(([id, rotulo, qtd], i) =>
    `<a href="#${id}" data-ancora="${id}" class="${i === 0 ? "ativo" : ""}">${rotulo} <b>${qtd}</b></a>`).join("");
  $("#leitura-link").href = n.link;
  const leitura = $("#leitura-nota");
  leitura.hidden = false;
  document.querySelectorAll("[data-ancora]").forEach((a) => {
    a.addEventListener("click", (e) => {
      e.preventDefault();
      const alvo = document.getElementById(a.dataset.ancora);
      if (!alvo) return;
      alvo.scrollIntoView({ behavior: reduzMovimento ? "auto" : "smooth", block: "start" });
      alvo.classList.remove("destaque-ancora");
      void alvo.offsetWidth;
      alvo.classList.add("destaque-ancora");
      history.replaceState(null, "", `#${a.dataset.ancora}`);
    });
  });
  if (observadorSumario) observadorSumario.disconnect();
  observadorSumario = new IntersectionObserver((entradas) => {
    entradas.forEach((en) => {
      if (!en.isIntersecting) return;
      document.querySelectorAll("#leitura-sumario a").forEach((a) =>
        a.classList.toggle("ativo", a.dataset.ancora === en.target.id));
    });
  }, { rootMargin: "-30% 0px -55% 0px" });
  secoes.forEach(([id]) => {
    const el = document.getElementById(id);
    if (el) observadorSumario.observe(el);
  });
  leitura.scrollIntoView({ behavior: reduzMovimento ? "auto" : "smooth", block: "start" });
}

function ligaNotas() {
  const categorias = ["Todas", ...new Set(notas.map((n) => n.categoria))];
  const desenhaFiltros = () => montaFiltros("#filtros-patch", categorias, patchFiltro, (v) => {
    patchFiltro = v; desenhaFiltros(); desenhaNotas();
  });
  desenhaFiltros();
  const selHeroi = $("#filtro-heroi-patch");
  selHeroi.innerHTML = `<option value="Todos">Todos os heróis</option>` +
    herois.map((h) => `<option value="${h.id}">${h.nome}</option>`).join("");
  selHeroi.addEventListener("change", () => { patchHeroiFiltro = selHeroi.value; desenhaNotas(); });
  const selTipo = $("#filtro-tipo-patch");
  selTipo.innerHTML = `<option value="Todos">Todos os tipos</option>` +
    ["Buffs", "Nerfs", "Ajustes", "Correções"].map((t) => `<option value="${t}">${t}</option>`).join("");
  selTipo.addEventListener("change", () => { patchTipoFiltro = selTipo.value; desenhaNotas(); });
  desenhaNotas();
  $("#fechar-nota").addEventListener("click", () => { $("#leitura-nota").hidden = true; });
  const notaPedido = new URLSearchParams(location.search).get("nota");
  const nota = notas.find((n) => n.id === notaPedido);
  if (nota) abreNota(nota);
}

/* ---------- Download e links ---------- */
function ligaSite(site) {
  const d = site.download;
  document.querySelectorAll("[data-link-download]").forEach((a) => { a.href = d.link; });
  document.querySelectorAll("[data-link]").forEach((a) => {
    const url = site.links[a.dataset.link];
    if (url) a.href = url;
  });
  $("#palco-meta").textContent = `${d.versao} (${d.build}), ${d.data}, instalador de ${d.tamanho} para ${d.plataforma}.`;
  $("#download-versao").textContent = `${d.versao}, ${d.build}`;
  $("#download-dados").innerHTML =
    [d.plataforma, d.tamanho, d.data, d.arquivo].map((x) => `<li>${x}</li>`).join("");
  $("#link-release").href = d.link_release;
}

(async () => {
  try {
    const [dadosHerois, dadosNotas, site] = await Promise.all([
      carrega("dados/herois.json"), carrega("dados/patch-notes.json"), carrega("dados/site.json")]);
    herois = dadosHerois.herois;
    palcoIds = dadosHerois.palco;
    notas = dadosNotas.notas;
    ligaSite(site);
    ligaPalco();
    ligaHerois();
    ligaNotas();
  } catch (erro) {
    $("#palco-meta").textContent = "Não consegui carregar os dados do site. Recarregue a página.";
    console.error(erro);
  }
})();
