// Desenha as molduras e adornos em SVG e salva PNG. Uso: node gerar.js <pasta svg> <pasta png>
const {chromium}=require('playwright');const fs=require('fs');const [,,S,P]=process.argv;
const defs=`<defs>
<linearGradient id="ouro" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffe9ad"/><stop offset=".45" stop-color="#e8b04a"/><stop offset="1" stop-color="#8a5210"/></linearGradient>
<linearGradient id="ouroV" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff1c4"/><stop offset=".5" stop-color="#e8b04a"/><stop offset="1" stop-color="#9a5e14"/></linearGradient>
<linearGradient id="azul" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3f86ff"/><stop offset="1" stop-color="#0c2a78"/></linearGradient>
<linearGradient id="ciano" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c9fbff"/><stop offset=".5" stop-color="#2fc4f2"/><stop offset="1" stop-color="#0b5fae"/></linearGradient>
<linearGradient id="marfim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fffdf2"/><stop offset="1" stop-color="#dcbf86"/></linearGradient>
<radialGradient id="sol" cx=".5" cy="1" r="1"><stop offset="0" stop-color="#ffffff"/><stop offset=".45" stop-color="#fff0b0"/><stop offset="1" stop-color="#ffb52e"/></radialGradient>
<linearGradient id="placa" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#143a96"/><stop offset=".55" stop-color="#081c54"/><stop offset="1" stop-color="#050f30"/></linearGradient>
<linearGradient id="aurora" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#7a4a10"/><stop offset=".4" stop-color="#2c2140"/><stop offset="1" stop-color="#0a1233"/></linearGradient>
</defs>`;
const T='#070c1e';
const oct=(a,b,c)=>`M${a+c} ${a}H${b-c}L${b} ${a+c}V${b-c}L${b-c} ${b}H${a+c}L${a} ${b-c}V${a+c}Z`;
// anel de 20 a 236, abertura de 46 a 210
const anel=(meio,fio)=>`<path fill-rule="evenodd" fill="${T}" d="${oct(16,240,26)}${oct(50,206,12)}"/>
<path fill-rule="evenodd" fill="url(#ouro)" d="${oct(20,236,24)}${oct(46,210,14)}"/>
<path fill-rule="evenodd" fill="${meio}" d="${oct(27,229,21)}${oct(40,216,16)}"/>
<path fill="none" stroke="${fio}" stroke-width="2" d="${oct(28,228,20.6)}"/>`;
const beta=(x,y,k)=>`<g transform="translate(${x} ${y}) scale(${k})">
<path d="M0-54L50-27V27L0 54L-50 27V-27Z" fill="${T}"/><path d="M0-48L44-24V24L0 48L-44 24V-24Z" fill="url(#ouroV)"/>
<path d="M0-38L35-19V19L0 38L-35 19V-19Z" fill="#071a4e"/>
<path d="M-11 31V-13C-11-23-4-27 3-27C11-27 16-22 16-15C16-8 11-4 5-4C13-4 19 2 19 10C19 19 12 24 4 24C-2 24-7 21-11 17" fill="none" stroke="url(#ciano)" stroke-width="11" stroke-linecap="butt" stroke-linejoin="round"/></g>`;
const raios=(n,r1,r2,w,a0,a1)=>{let s='';for(let i=0;i<n;i++){const a=(a0+(a1-a0)*i/(n-1))*Math.PI/180,l=i%2?r2*.86:r2;const p=(r,d)=>`${(Math.cos(a)*r-Math.sin(a)*d).toFixed(1)} ${(-Math.sin(a)*r-Math.cos(a)*d).toFixed(1)}`;s+=`M${p(r1,-w)}L${p(l,0)}L${p(r1,w)}Z`}return s};
const sol=(x,y,k)=>`<g transform="translate(${x} ${y}) scale(${k})">
<path d="${raios(7,30,68,13,8,172)}" fill="${T}" stroke="${T}" stroke-width="9" stroke-linejoin="round"/><path d="M-44 6A44 44 0 0 1 44 6Z" fill="${T}" stroke="${T}" stroke-width="7"/>
<path d="${raios(7,30,66,11,8,172)}" fill="url(#ouroV)"/><path d="M-38 2A38 38 0 0 1 38 2Z" fill="url(#sol)" stroke="#c57a14" stroke-width="4"/>
<path d="M-58 2H58L50 14H-50Z" fill="url(#ouroV)" stroke="${T}" stroke-width="4"/></g>`;
const placa=(f,emb,cor)=>`<path d="M44 10H470L500 44L470 78H44L20 44Z" fill="${T}"/><path d="M46 14H468L494 44L468 74H46L25 44Z" fill="url(#ouro)"/><path d="M48 19H465L487 44L465 69H48L31 44Z" fill="url(#${f})"/><path d="M96 24H461" stroke="${cor}" stroke-width="2" opacity=".55"/><path d="M96 64H461" stroke="${cor}" stroke-width="2" opacity=".55"/>${emb}`;
const pecas={
'moldura-beta':[256,256,anel('url(#azul)','#8fd0ff')+beta(128,207,.94)],
'moldura-primeira-luz':[256,256,`<g transform="translate(4.6 23.6) scale(.964)">${anel('url(#marfim)','#ffffff')}</g>`+sol(128,62,.84)],
'adorno-beta':[512,88,placa('placa',beta(48,44,.80),'#8fd0ff')],
'adorno-primeira-luz':[512,88,placa('aurora',sol(52,62,.80),'#ffd98a')]};
(async()=>{const b=await chromium.launch();const p=await b.newPage({deviceScaleFactor:4});
for(const [n,[w,h,c]] of Object.entries(pecas)){const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${defs}${c}</svg>`;
fs.writeFileSync(`${S}/${n}.svg`,svg);await p.setViewportSize({width:w,height:h});await p.setContent(`<body style="margin:0;background:transparent">${svg}`);
await p.screenshot({path:`${P}/${n}.png`,omitBackground:true,clip:{x:0,y:0,width:w,height:h}})}await b.close()})();
