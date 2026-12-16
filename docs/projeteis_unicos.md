# Projétil único — integração e validação

Base: `9167529`. Um disparo autorizado cria um dicionário de simulação com id único e uma única entrada visual. O cliente consome snapshots e não cria disparos de combate locais. O visual permanece associado ao mesmo id até completar a erosão; não é instanciado um segundo efeito de impacto. O pool visual legado de flechas foi desativado. Não existem AnimationPlayer/notify de disparo nos kits auditados: a liberação vem da lógica de ataque/skill. Não conecte um novo notify diretamente ao spawn: transporte o mesmo id de ativação, ou deixe o notify apenas animar.

## Matriz de auditoria

| Herói | Básico | Q | E | Ultimate |
|---|---|---|---|---|
| Lyra (arc) | Flecha 1/1 | Perfurante 1/1 | Armadilha, sem projétil | Área de chuva, sem projétil |
| Thalion (mag) | Estilhaço 1/1 | Lança 1/1 | Muralha, sem projétil | Área de gelo, sem projétil |
| Nyxar (dk) | Orbe 1/1 | Corrente 1/1 | Fenda/teleporte, sem projétil | Eclipse em área, sem projétil |
| Vesper (ves) | Corte melee, sem projétil | Corte X melee, sem projétil | Marca, sem projétil | Dança em área, sem projétil |
| Aion (aion, Tecelão) | Temporal 1/1 | Corte temporal 1/1 | Bolha, sem projétil | Fim das Eras, área |

1/1 = um projétil de simulação e um visual de projétil. Além da matriz: Shift de Lyra, Q ampliado de Aion (ida e retorno com o mesmo id), E do Aion Ponteiro. Os 12 casos sem projétil têm 0/0 no registro de projéteis, não significando remoção do VFX de área/corte. Valeron, Vesper e Atlas recebem arte modular de projétil, sem inventar novas mecânicas em seus kits melee atuais.

## Arquivos

- `nucleo/projeteis.gd`: registro de identidade, guarda de reentrada, apresentação, erosão e dedup de snapshots.
- `main.gd`: ponto único de entrada de spawn, simulação, fim e draw. `rede/net.gd`: réplica idempotente.
- `arena3d/synty_fx.gd`: remoção do segundo render legacy de flechas.
- `herois/skills_{arc,mag,dk,aion}.gd`: retirar sobreposições de disparo e manter o retorno de Aion na mesma instância.
- `assets/vfx/projeteis/`: conceito original e 16 atlas PNG (8 peles x 2 equipes, 4 quadros de voo + 4 quadros de erosão). Cada quadro tem 128x72; o corpo e o contorno distinguem herói/equipe sem símbolos. `data/projeteis.json`: tamanho visual e duração de erosão. `ferramentas/vfx_skills/preparar_projeteis.py`: geração de atlas a partir da arte pintada.
- `data/cartas.json` e `data/idioma_en.json`: modificadores de múltiplos tiros passam a perfuração/área mantendo o ID. Mudança de balanceamento necessária para cumprir 1/1; revalidar no playtest. Velocidades e colisões base preservadas.

## Como verificar

Com Godot 4, importar o projeto (`godot --headless --editor --import --path .`), então:

```sh
godot --headless --path . --script ferramentas/testar.gd
godot --path . --script ferramentas/print_projeteis_unicos.gd
```

O teste `ferramentas/testes/teste_disparo_unico.gd` executa as skills reais; força múltiplas entradas, id reapresentado atrasado, snapshot repetido, cliente sem autoridade, fim/erosão, e nova ativação. O script de prints registra ids/contagens em cenas reais dos biomas Jardim e Lava, câmera inclinada a 60 graus; as amostras Valeron, Vesper e Atlas são prévias da arte por spawn de demonstração. Testar em LAN com dois jogadores: alternar B/Q/E/R, repetir input e conferir registro tanto no host como convidado; verificar especialmente o Q ampliado do Aion, perfuração e reconexão. Não confundir área com projétil.
