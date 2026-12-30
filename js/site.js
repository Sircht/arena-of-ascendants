// Arena of Ascendants, site. Dados em dados/herois.json, dados/patch-notes.json e dados/site.json.
// Trocar heroi, nota ou versao do download e editar o JSON, sem mexer aqui.
"use strict";
const $ = (s) => document.querySelector(s);
const semAcento = (t) => (t || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
const reduzMovimento = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
const focoCss = (h) => `${Math.round(h.foco[0] * 100)}% ${Math.round(h.foco[1] * 100)}%`;

let herois = [], palcoIds = [], notas = [];
let palcoAtual = 0, palcoTimer = null, palcoPausado = reduzMovimento, camadaAtiva = "a";
let papelFiltro = "Todos", patchFiltro = "Todas", fichaIndice = 0;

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
  $("#palco-olho").textContent = `${h.papel}, dificuldade ${h.dificuldade} de 3`;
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
    (papelFiltro === "Todos" || h.papel === papelFiltro) &&
    semAcento(`${h.nome} ${h.titulo} ${h.papel}`).includes(busca));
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
      <span class="meta"><b>${h.papel}</b><span>Dificuldade ${h.dificuldade} de 3</span></span></span>`;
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
  $("#ficha-olho").textContent = `${h.papel}, dificuldade ${h.dificuldade} de 3`;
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
  const papeis = ["Todos", ...new Set(herois.map((h) => h.papel))];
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
function desenhaNotas() {
  const lista = notas.filter((n) => patchFiltro === "Todas" || n.categoria === patchFiltro);
  const caixa = $("#lista-notas");
  caixa.innerHTML = "";
  lista.forEach((n) => {
    const b = document.createElement("button");
    b.type = "button";
    b.className = "nota";
    b.innerHTML = `<span class="cat">${n.categoria}</span>
      <span><h3>${n.titulo}</h3><p>${n.resumo}</p></span>
      <span class="fonte">${n.fonte}</span>`;
    b.addEventListener("click", () => abreNota(n));
    caixa.appendChild(b);
  });
}

function abreNota(n) {
  $("#leitura-meta").textContent = `${n.categoria}, ${n.fonte}`;
  $("#leitura-titulo").textContent = n.titulo;
  $("#leitura-corpo").innerHTML = n.corpo.map((p) => `<p>${p}</p>`).join("");
  $("#leitura-link").href = n.link;
  const leitura = $("#leitura-nota");
  leitura.hidden = false;
  leitura.scrollIntoView({ behavior: reduzMovimento ? "auto" : "smooth", block: "start" });
}

function ligaNotas() {
  const categorias = ["Todas", ...new Set(notas.map((n) => n.categoria))];
  const desenhaFiltros = () => montaFiltros("#filtros-patch", categorias, patchFiltro, (v) => {
    patchFiltro = v; desenhaFiltros(); desenhaNotas();
  });
  desenhaFiltros();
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
