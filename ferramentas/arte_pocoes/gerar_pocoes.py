# Arte das poções, original do projeto, desenhada em vetor por código.
#   pocao_cura ..... frasco redondo, líquido vermelho, pingente de coração no cordão
#   pocao_escudo ... frasco com a silhueta de um escudo, líquido azul, colar de metal
# As duas têm FORMAS diferentes de propósito: dá para distinguir sem depender da cor.
# Luz sempre de cima à esquerda, sombra fria (roxa), nunca preta. Poucos detalhes, em grupos, para ler a 30 px.
#
# Uso: python3 ferramentas/arte_pocoes/gerar_pocoes.py [pasta de saída]
# Precisa do pacote playwright (navegador Chromium) e do Pillow. Sai em 256x256 com fundo transparente.
import io, os, sys
from PIL import Image
from playwright.sync_api import sync_playwright

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SAIDA = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "assets", "ui", "icones")
CONTORNO = "#1b1024"

# corpo = silhueta do vidro; dentro = parte oca, onde fica o líquido (quadro de 512 x 512)
FRASCOS = {
    "pocao_cura": {
        "corpo": "M212 168 C212 196 196 204 168 218 C112 246 82 292 82 342 C82 428 158 486 256 486 C354 486 430 428 430 342 C430 292 400 246 344 218 C316 204 300 196 300 168 Z",
        "dentro": "M230 176 C230 212 210 220 180 235 C130 260 104 298 104 342 C104 414 170 464 256 464 C342 464 408 414 408 342 C408 298 382 260 332 235 C302 220 282 212 282 176 Z",
        "sombra": "M408 250 C396 372 320 440 128 420 L150 500 L440 500 L440 250 Z",
        "luz": "M80 320 C150 330 210 380 300 372 C350 368 390 350 430 318 L430 270 L80 270 Z",
        "nivel": 292, "meia": 146,
        "brilho": "M126 330 C128 288 152 262 186 246 C196 242 200 252 192 259 C166 280 154 304 153 338 C152 354 127 352 126 330 Z",
        "brilho2": "M137 372 C142 362 156 366 159 376 C163 390 148 396 142 388 Z",
        "rebote": "M392 372 C380 414 344 440 300 448",
        "bolhas": [(214, 398, 13), (246, 352, 8), (312, 408, 9), (336, 340, 12), (286, 326, 6)],
        "cores": {"fundo": "#3d1230", "escuro": "#8c1238", "medio": "#d3243c", "claro": "#f4513f", "topo": "#ff9468", "miolo": "#ffc27a", "vidro": "#ffd9cf"},
    },
    "pocao_escudo": {
        "corpo": "M212 168 C212 190 204 198 184 200 C146 204 112 200 84 188 C76 292 92 412 256 494 C420 412 436 292 428 188 C400 200 366 204 328 200 C308 198 300 190 300 168 Z",
        "dentro": "M230 176 C230 208 214 218 188 221 C158 225 130 223 105 217 C104 302 124 398 256 468 C388 398 408 302 407 217 C382 223 354 225 324 221 C298 218 282 208 282 176 Z",
        "sombra": "M256 200 L256 500 L450 440 L450 200 Z",
        "luz": "M90 262 L256 292 L256 400 C190 370 140 330 104 296 Z",
        "nivel": 262, "meia": 151,
        "brilho": "M124 246 C140 251 158 250 172 247 C180 246 181 257 173 260 C160 266 152 280 156 306 C158 324 138 326 133 308 C128 288 124 268 124 246 Z",
        "brilho2": "M148 340 C155 333 166 340 170 350 C176 364 162 368 156 358 Z",
        "rebote": "M386 300 C376 352 344 396 292 428",
        "bolhas": [(214, 344, 12), (238, 392, 8), (300, 350, 9), (330, 304, 12), (284, 300, 6)],
        "cores": {"fundo": "#1a1c4c", "escuro": "#1c3f9c", "medio": "#2272d8", "claro": "#39a9f0", "topo": "#8fe6ff", "miolo": "#a8f4ff", "vidro": "#d6f4ff"},
    },
}

ROLHA = """
<path d="M214 62 C214 48 298 48 298 62 L292 116 L220 116 Z" fill="#a9713f"/>
<path d="M262 50 C284 50 298 54 298 62 L292 116 L258 116 Z" fill="#74452f"/>
<path d="M214 62 C214 48 298 48 298 62 C298 76 214 76 214 62 Z" fill="#d9a566"/>
<path d="M232 88 l12 4 M238 102 l8 -2 M270 90 l10 -3" stroke="#5a3230" stroke-width="6" stroke-linecap="round"/>"""

ENFEITES = {
    # boca de vidro grossa, cordão de couro (o pingente vem depois)
    "pocao_cura": """
<path d="M196 122 C196 104 316 104 316 122 L316 136 C316 152 196 152 196 136 Z" fill="#f0a08e"/>
<path d="M270 109 C300 111 316 116 316 122 L316 136 C316 144 298 148 270 149 Z" fill="#a8435c"/>
<path d="M208 122 C222 114 244 113 254 113" stroke="#fff3e6" stroke-width="8" stroke-linecap="round" fill="none"/>
<path d="M206 168 C228 180 284 180 306 168 L306 192 C284 206 228 206 206 192 Z" fill="#a8683a"/>
<path d="M268 177 C284 176 298 173 306 168 L306 192 C296 198 282 202 268 203 Z" fill="#6b3a30"/>
<path d="M210 181 C232 192 280 192 302 181" stroke="#5a2e2c" stroke-width="5" fill="none"/>
<path d="M212 174 C222 178 236 180 246 180" stroke="#e0a468" stroke-width="5" stroke-linecap="round" fill="none"/>
""",
    # colar de metal com faces e um cravo no meio
    "pocao_escudo": """
<path d="M196 122 C196 104 316 104 316 122 L316 136 C316 152 196 152 196 136 Z" fill="#a9d4ec"/>
<path d="M270 109 C300 111 316 116 316 122 L316 136 C316 144 298 148 270 149 Z" fill="#54709f"/>
<path d="M208 122 C222 114 244 113 254 113" stroke="#f6feff" stroke-width="8" stroke-linecap="round" fill="none"/>
<path d="M200 162 L312 162 L320 206 L256 222 L192 206 Z" fill="#c08a3c"/>
<path d="M200 162 L238 162 L232 216 L192 206 Z" fill="#f0c667"/>
<path d="M280 162 L312 162 L320 206 L284 215 Z" fill="#7d4f38"/>
<path d="M200 162 L312 162 L313 169 L199 169 Z" fill="#ffe7a3"/>
<path d="M256 174 L270 191 L256 208 L242 191 Z" fill="#8fe6ff" stroke="#1b1024" stroke-width="5"/>
<path d="M256 178 L256 191 L246 191 Z" fill="#ffffff"/>
""",
}
# pingente de coração, preso no cordão, por cima do vidro
CORACAO = "M256 250 C226 232 216 216 220 200 C225 184 246 182 256 197 C266 182 287 184 292 200 C296 216 286 232 256 250 Z"
CORACAO_DENTRO = f"""
<path d="{CORACAO}" fill="#e9b653" stroke="{CONTORNO}" stroke-width="9" stroke-linejoin="round"/>
<path d="M256 250 C286 232 296 216 292 200 C287 184 266 182 256 197 Z" fill="#a4643a"/>
<path d="M230 204 C233 196 240 195 245 199" stroke="#fff0b8" stroke-width="7" stroke-linecap="round" fill="none"/>
"""
BOCA = "M214 62 C214 48 298 48 298 62 L294 107 C308 110 316 115 316 122 L316 136 C316 146 306 149 300 150 L306 168 L306 196 L206 196 L206 168 L212 150 C206 149 196 146 196 136 L196 122 C196 115 204 110 218 107 Z"
COLAR = "M200 162 L312 162 L320 206 L256 222 L192 206 Z"


def svg(nome):
    f = FRASCOS[nome]
    c = f["cores"]
    n, m = f["nivel"], f["meia"]
    extra = CORACAO if nome == "pocao_cura" else COLAR
    bolhas = "".join(
        f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c["topo"]}" opacity=".55"/><circle cx="{x - r * .3}" cy="{y - r * .3}" r="{r * .42}" fill="#fff" opacity=".9"/>'
        for x, y, r in f["bolhas"])
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
<defs>
 <clipPath id="d"><path d="{f['dentro']}"/></clipPath>
 <clipPath id="l"><path d="M0 {n} C120 {n - 6} 200 {n + 12} 270 {n + 4} S420 {n - 8} 512 {n + 2} L512 512 L0 512 Z"/></clipPath>
 <radialGradient id="m" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="{c['miolo']}" stop-opacity=".95"/><stop offset=".45" stop-color="{c['claro']}" stop-opacity=".6"/><stop offset="1" stop-color="{c['claro']}" stop-opacity="0"/></radialGradient>
 <linearGradient id="v" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{c['vidro']}"/><stop offset=".5" stop-color="{c['claro']}"/><stop offset="1" stop-color="{c['escuro']}"/></linearGradient>
</defs>
<g fill="{CONTORNO}" stroke="{CONTORNO}" stroke-width="30" stroke-linejoin="round"><path d="{f['corpo']}"/><path d="{BOCA}"/><path d="{extra}"/></g>
<path d="{f['corpo']}" fill="url(#v)"/>
<path d="{f['dentro']}" fill="{c['fundo']}"/>
<g clip-path="url(#d)">
 <g clip-path="url(#l)">
  <rect width="512" height="512" fill="{c['medio']}"/>
  <path d="{f['luz']}" fill="{c['claro']}" opacity=".75"/>
  <path d="{f['sombra']}" fill="{c['escuro']}" opacity=".8"/>
  <ellipse cx="244" cy="392" rx="120" ry="82" fill="url(#m)"/>
  {bolhas}
 </g>
 <ellipse cx="256" cy="{n + 2}" rx="{m}" ry="17" fill="{c['claro']}"/>
 <ellipse cx="240" cy="{n - 1}" rx="{m - 34}" ry="9" fill="{c['topo']}"/>
</g>
<path d="{f['rebote']}" stroke="{c['topo']}" stroke-width="11" stroke-linecap="round" fill="none" opacity=".85"/>
<path d="{f['brilho']}" fill="#fff" opacity=".94"/><path d="{f['brilho2']}" fill="#fff" opacity=".85"/>
{ROLHA}
<path d="M220 112 L292 112" stroke="{CONTORNO}" stroke-width="7"/>
{ENFEITES[nome]}
{CORACAO_DENTRO if nome == "pocao_cura" else ""}
</svg>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    with sync_playwright() as p:
        nav = p.chromium.launch(executable_path=os.environ.get("CHROMIUM") or None)
        pg = nav.new_page(viewport={"width": 1024, "height": 1024})
        for nome in FRASCOS:
            pg.set_content(f'<body style="margin:0;background:transparent"><div style="width:1024px;height:1024px">{svg(nome)}</div>')
            im = Image.open(io.BytesIO(pg.screenshot(omit_background=True))).convert("RGBA")
            im = im.resize((256, 256), Image.LANCZOS)
            im.save(os.path.join(SAIDA, nome + ".png"))
            cinza = im.convert("L").point(lambda v: min(255, int(v * 1.25)))   # versão da recarga no HUD
            Image.merge("RGBA", (cinza, cinza, cinza, im.getchannel("A"))).save(os.path.join(SAIDA, nome + "_pb.png"))
            print("gravado:", nome)
        nav.close()


main()
