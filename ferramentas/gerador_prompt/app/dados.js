// Dados do gerador. Para mudar o estilo ou um herói, edite aqui e rode compilar.sh.
// Os textos que vão para o prompt ficam em inglês (os geradores de imagem entendem melhor).
const DNA =
  "Original fantasy art style: stylized hand-painted 2D illustration built from faceted, low-poly-inspired planes; " +
  "chunky, sturdy proportions with oversized hands, boots, shoulders and weapons; instantly readable silhouette; " +
  "grounded medieval materials (forged iron, worn leather, heavy cloth, fur, carved stone) with visible hand-painted texture; " +
  "rich saturated colors, warm metal trims, crisp clean edges, soft top-left key light and a colored rim light.";

const PROIBIDO = "text, letters, numbers, logo, watermark, signature, UI, frame, photorealism, 3D render look, blurry, extra fingers, extra limbs, copied characters from existing games";

const TIPOS = {
  splash: { nome: "Splash art (cinematográfica)", ar: "16:9", tamanho: "1920x1080",
    anexar: "a arte de seleção do herói (assets/<id>/splash_padronizada.png) para manter o mesmo personagem",
    base: "Epic champion splash art. Dynamic action pose caught at the peak of movement, strong diagonal composition, low camera angle, dramatic foreshortening toward the viewer. The face is the focal point with the highest detail; painterly brushwork gets looser toward the edges. Cinematic lighting with a strong key light and a saturated rim light, volumetric atmosphere, sparks, debris and elemental particles, depth of field, full painted background that tells where the hero comes from. Keep the character design and faceted shapes, only the rendering becomes richer." },
  selecao: { nome: "Arte de seleção (corpo inteiro, fundo transparente)", ar: "2:3", tamanho: "768x1152",
    anexar: "uma arte de seleção já aprovada, por exemplo assets/brom/splash_padronizada.png, como referência de estilo",
    base: "Full-body character select art. Standing confident three-quarter pose, whole body and weapon inside the canvas with a small margin, feet aligned near the bottom edge, transparent background, no ground, no cast shadow." },
  retrato: { nome: "Retrato (busto, fundo transparente)", ar: "1:1", tamanho: "768x768",
    anexar: "a arte de seleção do herói (assets/<id>/splash_padronizada.png)",
    base: "Character portrait, head and shoulders, three-quarter view, expressive eyes looking slightly past the camera, face large and centered, transparent background." },
  icone: { nome: "Ícone (item, moeda, interface)", ar: "1:1", tamanho: "512x512",
    anexar: "um ícone já aprovado do jogo, se houver um parecido",
    base: "Game item icon. One single object, centered, tilted about 45 degrees, filling about 80 percent of the canvas, thick readable shapes, darker outline, bright highlights, transparent background, still readable at 64 pixels." },
  skill: { nome: "Ícone de skill (círculo sem moldura)", ar: "1:1", tamanho: "512x512",
    anexar: "3 ícones do mesmo herói em assets/ui/icones_skill_pintados/<nome>/",
    base: "Ability icon painted inside a perfect circle with transparent corners, no border or frame. One clear symbolic subject, bold diagonal motion, flat dark background in a deep shade of the element color, bright glowing core, two or three main colors, very high contrast, readable at 48 pixels." }
};

const AMBIENTES = {
  "": "",
  "Ilha flutuante de Asterion": "floating sky island above a sea of clouds, ancient sanctuary arches",
  "Arena de pedra": "ancient stone tribunal arena, braziers and hanging banners",
  "Fortaleza caída": "ruined frontier fortress at dusk, broken walls and embers",
  "Picos de gelo": "frozen peaks with giant blue crystals and drifting snow",
  "Terra de lava": "volcanic crown of black rock with rivers of lava",
  "Ruínas em névoa": "misty ruins with floating rubble and a violet vortex sky",
  "Floresta suspensa": "suspended forest islands linked by roots and wind currents"
};

const CLIMAS = {
  "": "", "Heroico": "heroic and triumphant mood", "Sombrio": "dark and ominous mood",
  "Furioso": "explosive, furious mood", "Sereno": "calm, solemn mood", "Divino": "radiant, sacred mood"
};

const SLOTS = { b: "Básico", q: "Q", e: "E", s: "Shift", r: "R (suprema)", p: "Passiva" };

// skills: [nome no jogo, desenho do ícone]
const HEROIS = {
  war: { nome: "Valeron", pasta: "valeron", elemento: "fire: deep red, orange and gold",
    visual: "Valeron, a young knight with spiky dark brown hair and amber eyes; faceted crimson and gold armor, lion head on the belt and pauldron, white fur collar, long red cape, broad flaming greatsword with a red gem.",
    skills: { b: ["Combo", "a flaming greatsword tracing three stacked sweeping arcs"], q: ["Golpe Sísmico", "a greatsword slamming down and splitting the ground in a glowing cone"], e: ["Guarda de Ferro", "a heavy golden shield raised, deflecting a burst of sparks"], s: ["Investida", "an armored shoulder charging forward with speed streaks"], r: ["Quebra-Terra", "a knight's blade crashing from the sky into a cratered ground ring of fire"], p: ["Postura de Vanguarda", "a lion crest glowing with three small ember charges"] } },
  arc: { nome: "Lyra", pasta: "lyra", elemento: "nature and wind: leaf green, ivory and gold",
    visual: "Lyra, an elf archer with long wavy sage-green hair, white flowers and golden leaf ornaments; ivory and green leaf-layered outfit with white feather shoulders, golden trims, living wooden longbow with green gems.",
    skills: { b: ["Tiro", "a single glowing green arrow drawn on a wooden bow"], q: ["Flecha Perfurante", "a long piercing arrow of green light punching through rings of air"], e: ["Armadilha", "a ring of thorny vines snapping shut"], s: ["Rolamento", "an elf silhouette tumbling backwards while releasing an arrow"], r: ["Chuva de Flechas", "a volley of green arrows raining onto a circle"], p: ["Ressonância Astral", "an arrowhead orbited by star-like motes"] } },
  mag: { nome: "Boreas", pasta: "boreas", elemento: "ice: cobalt blue, cyan and white",
    visual: "Boreas, a young frost mage with tousled pale blue hair; layered royal blue and white robes with snowflake emblems, thick white fur collar, tall silver staff crowned with a cluster of blue crystals.",
    skills: { b: ["Estilhaço", "an ice shard falling and bursting into a frost ring"], q: ["Lança de Gelo", "a heavy ice lance flying diagonally with a frozen trail"], e: ["Muralha de Gelo", "a wall of faceted ice blocks"], s: ["Blink", "a silhouette dissolving into snowflakes and reappearing"], r: ["Zero Absoluto", "a giant frozen crystal erupting inside a blizzard vortex"], p: ["Ritmo Glacial", "a snowflake with concentric ticking rings"] } },
  dk: { nome: "Nocthar", pasta: "nocthar", elemento: "void: violet, magenta and antique gold",
    visual: "Nocthar, a pale sorcerer with silver-lilac hair, violet eyes and curved purple horns; long dark plum coat with gold geometric trims and chains, white fur collar, a floating black orb with a violet ring above his hand.",
    skills: { b: ["Orbes", "a homing dark orb with a violet tail"], q: ["Corrente de Almas", "a spectral purple chain hooking a soul and pulling it"], e: ["Passo Sombrio", "a violet rune mark with a shadow figure teleporting onto it"], s: ["Névoa", "a figure turning into violet mist that trails behind"], r: ["Eclipse", "a black hole eclipse with a burning violet corona pulling debris"], p: ["Relíquia de Vaerun", "an ancient relic with an eye-like violet core"] } },
  brom: { nome: "Magnus", pasta: "brom", elemento: "magma: dark basalt, bronze and molten orange",
    visual: "Brom, a massive dwarf-like warrior with a huge braided red beard with bronze rings, horned iron helmet; blocky basalt and bronze armor with glowing lava cracks, enormous stone hammer.",
    skills: { b: ["Martelada", "a stone hammer swinging with an orange shock arc"], q: ["Terremoto", "a hammer planted in cracked ground with a ring of lava fissures"], e: ["Rugido", "a red-bearded face roaring with orange sound waves"], s: ["Avalanche", "a horned shoulder ramming forward through flying rocks"], r: ["Colosso de Fúria", "a towering molten colossus erupting in flames"], p: ["Fúria", "a fiery horned dwarf emblem filling with magma"] } },
  ves: { nome: "Vesper", pasta: "vesper", elemento: "shadow: dark plum, black and cyan",
    visual: "Vesper, a hooded assassin wearing a smooth white mask with a single vertical slit (it must never look like an eye); black hood, plum feathered shoulders, dark leather armor with silver studs, two curved glowing cyan daggers, torn purple cape.",
    skills: { b: ["Corte Duplo", "two crossing cyan dagger slashes"], q: ["Corte em X", "a bright X-shaped cyan cut"], e: ["Marca da Morte", "a skull-like death sigil branded over a target silhouette"], s: ["Passo Sombrio", "a hooded figure stepping out of purple smoke"], r: ["Dança das Lâminas", "a whirlwind of many cyan blades around a masked face"], p: ["Caça Silenciosa", "a dagger striking a silhouette from behind, three small shadow pips"] } },
  aion: { nome: "Aion", pasta: "aion", elemento: "time: royal purple, sand gold and warm white",
    visual: "Aion, a mature time primordial with long dark hair with a white streak, short grizzled beard and golden glowing eyes; long faceted purple and cream coat with gold clockwork plates, a clock on the chest; wields a golden clock-hand sword or a floating ring of time, with golden clock hands fanned behind his back.",
    skills: { b: ["Ponteiro", "a golden clock-hand blade with a sand trail"], q: ["Corte do Segundo", "a crescent cut shaped like a sweeping second hand"], e: ["Bolha de Duração", "a translucent dome over a golden gear"], s: ["Passo Anterior", "a blue hologram echo behind a figure with a backward arrow"], r: ["Fim das Eras", "a golden hourglass shattering inside a stopped clock ring"], p: ["Última Hora", "a clock face with one glowing last hour"] } },
  atlas: { nome: "Atlas", pasta: "atlas", elemento: "firmament: grey stone, deep sky blue and gold",
    visual: "Atlas, a colossal golem of faceted grey stone plates with glowing cyan eyes and huge fists; blue geometric sash, golden seal on the chest, carrying on his back a deep blue celestial sphere with constellations and golden rings. The stone has no color; only the sphere, sash and gold are colored.",
    skills: { b: ["Socos do Firmamento", "a giant grey stone fist punching with a blue arc"], q: ["Órbita Celeste", "a blue sphere with a golden ring dragging rocks into its orbit"], e: ["Pilares do Firmamento", "grey stone pillars bursting from the ground"], s: ["Marcha do Colosso", "a stone giant running and accelerating, rubble flying"], r: ["Queda do Firmamento", "a huge celestial sphere crashing down on the ground"], p: ["Placas do Firmamento", "a stone shield plate wrapped by a golden ring"] } },
  daiken: { nome: "Daiken", pasta: "daiken", elemento: "sound waves: blue, white and gold",
    visual: "Daiken, a muscular monk whose head is a wooden bucket with two glowing eye holes and a blue headband; big wooden prayer beads, blue sash and vest with gold trim, baggy white trousers, bandaged fists, sandals.",
    skills: { b: ["Palmas em Ritmo", "an open bandaged palm striking with a ripple"], q: ["Três Badaladas", "three concentric golden sound rings from a clap"], e: ["Toque que Para o Ar", "a spinning monk releasing a circular shockwave"], s: ["Passo do Sino", "a somersaulting monk with a curved blue shield wave"], r: ["Grande Badalada", "a giant golden bell-like aura and a cone of sound"], p: ["Ressonância", "a palm charged with a golden wave"] } },
  vorana: { nome: "Ember", pasta: "vorana", elemento: "playful fire: red, orange and cream",
    visual: "Vorana, a cheeky young gunslinger with a high platinum ponytail, goggles on a red headband and amber eyes; red scarf, cropped dark jacket with flame patterns, baggy two-tone trousers, fire comes straight from her finger-guns.",
    skills: { b: ["Dedo no Gatilho", "a finger-gun firing small fire bullets"], q: ["Tiro Engatilhado", "a charged finger-gun shot, a large piercing flame bolt"], e: ["Aro de Fogo", "a spinning ring of fire"], s: ["Risca-Fósforo", "a boot striking the ground like a match, leaving a burning trail"], r: ["Pião de Fogo", "a girl spinning like a top inside a fire tornado"], p: ["Pavio Aceso", "a lit fuse with a bursting ember"] } },
  mori: { nome: "Mori", pasta: "mori", elemento: "vigil: slate blue, lantern amber and lily white",
    visual: "Mori, a gentle gravedigger giant with a skull face and long braided white beard; heavy slate armor with white lilies and a candle on the shoulders, hanging amber lantern, iron shovel and a huge coffin-lid shield painted with a lily.",
    skills: { b: ["Pá Fúnebre", "a shovel swing releasing a white petal"], q: ["Jazigo de Lírios", "a shovel planted in opening earth with a garden of white lilies"], e: ["Elo da Lanterna", "an amber lantern linked by beams of light to allies"], s: ["Marcha Fúnebre", "a coffin-lid shield charging forward"], r: ["Vigília Eterna", "a circle of lit candles around a planted shovel"], p: ["Chama Teimosa", "a small stubborn candle flame refusing to die"] } },
  aurelia: { nome: "Aurelia", pasta: "aurelia", elemento: "dawn light: white, gold and soft blue",
    visual: "Aurelia, a tall paladin with long golden hair and a closed golden helmet; white and gold faceted armor, small angular white wing-like capes, spiked sun mace and a large round shield with a sun emblem and green gem.",
    skills: { b: ["Maça da Aurora", "a sun mace swinging with a golden crescent"], q: ["Golpe Solar", "a circle of sunlight falling on the ground"], e: ["Égide da Aurora", "a golden hexagonal light barrier around a shield"], s: ["Queda do Julgamento", "a mace slamming down with a golden shockwave"], r: ["Ascensão Seráfica", "a paladin spreading huge white wings under a halo"], p: ["Luz da Aurora", "a sunrise emblem with three small light pips"] } },
  gravion: { nome: "Gravithar", pasta: "gravion", elemento: "gravity: royal blue, silver and violet",
    visual: "Gravion, a lean confident duelist with short dark hair and a scar on his face; sleeveless royal blue and black coat with gold diamond motifs, dark gauntlets, six curved silver blades with violet edges floating behind him like wings.",
    skills: { b: ["Lâmina Cravada", "a curved blade stuck into the ground"], q: ["Desvio", "a guided sphere bending its path sharply"], e: ["Retorno", "six blades flying back toward an open hand"], s: ["Atração", "a figure being yanked toward a planted blade"], r: ["Suspensão", "six blades falling around a levitating silhouette"], p: ["Seis Lâminas", "six blades arranged in a fan"] } },
  anthares: { nome: "Anthares", pasta: "anthares", elemento: "red star: crimson, black and molten gold",
    visual: "Anthares, a muscular warrior king with a winged golden closed helmet and black beard; red cape and tabard with gold embroidery, golden greaves and one golden pauldron, long black spear-blade burning with red-orange fire.",
    skills: { b: ["Corte Real", "a burning spear-blade making a wide royal slash"], q: ["Maré de Fogo", "a straight wave of fire racing forward"], e: ["Exílio", "a long thrust impaling and hurling a silhouette"], s: ["Marcha do Rei", "a golden boot walking and leaving burning ground"], r: ["Duelo Real", "two duelists facing each other inside a red plane under a huge red star"], p: ["Lâmina Acesa", "a blade lighting up segment by segment"] } },
  solenne: { nome: "Selenne", pasta: "solenne", elemento: "sunrise: teal, ivory and warm gold",
    visual: "Solenne, a dark-skinned lighthouse keeper with long platinum dreadlocks in a high ponytail; teal and ivory coat with golden sunburst patterns, glowing glass vials on the belt, ornate white and gold double-barrel shotgun.",
    skills: { b: ["Fragmentos Solares", "two golden light shots fanning out from two barrels"], q: ["Luz Concentrada", "a straight beam of concentrated sunlight"], e: ["Essência do Alvorecer", "a glass vial of liquid dawn breaking into a pool of light"], s: ["Propulsão Solar", "a shotgun blast with recoil pushing the shooter back"], r: ["Nascer do Sol", "a gigantic sunrise cone bursting from a shotgun"], p: ["Luz Atravessada", "a ray of light passing through a prism heart"] } },
  tekton: { nome: "Tekton", pasta: "tekton", elemento: "astral: indigo, gold and electric cyan",
    visual: "Tekton, a floating astral architect with no face: the head is a golden armillary of rings around a glowing gold octahedron; slender indigo body with gold trims and cyan cracks of light, long flowing indigo ribbons, small floating crystals.",
    skills: { b: ["Prisma", "a fast bolt of light bending through a prism"], q: ["Erguer Obelisco", "an indigo and gold obelisk slamming into the ground"], e: ["Fechar a Linha", "lines of light connecting three obelisks"], s: ["Trânsito Astral", "a figure streaking toward a shattering obelisk"], r: ["Pirâmide Celeste", "a celestial light pyramid imprisoning a silhouette"], p: ["Geometria Viva", "a living geometric constellation of three points"] } }
};
