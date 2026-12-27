# Contas em C++

Contas que se repetem centenas de vezes por quadro, tiradas do GDScript. As regras do jogo continuam em GDScript.

| C++ | O que faz | Versão em GDScript |
|---|---|---|
| `src/faiscas.cpp` | faíscas dos golpes | `mundo/fx.gd` |
| `src/mapa.cpp` | perguntas aos obstáculos do mapa, linha livre e desvio dos bots | `nucleo/bot.gd` e `colidir_cenario` em `main.gd` |
| `src/nevoa.cpp` | névoa de guerra, célula por célula | `LoteVisao` e `_fog_*` em `arena3d/jogo_base.gd` |
| `src/pano.cpp` | balanço de roupa e cabelo | `_balancar_tecido` em `arena3d/heroi_visual_3d.gd` |

Para usar uma classe daqui: `nucleo/contas.gd`.

- Quem carrega: `nucleo/contas.gdextension`. No jogo publicado, `contas.windows.x86_64.dll` fica ao lado do `.exe`.
- Se a biblioteca não abrir, o jogo usa a versão em GDScript e continua igual, só mais pesado.
- Mudou a conta em um lado, mude no outro. `teste_faiscas_nativas.gd`, `teste_contas_nativas.gd` e `teste_nevoa_rapida.gd` comparam os dois; o primeiro também
  acusa quando `src/` mudou e a biblioteca não foi compilada de novo.

- Projeto recém-baixado, aberto pelo terminal com `--import`: o Godot 4.7 fecha com erro no fim se descobrir a
  biblioteca durante essa primeira importação (a importação em si termina). Os workflows evitam isso escrevendo
  `.godot/extension_list.cfg` antes; abrir o projeto de novo também resolve.
- `.github/workflows/contas-windows.yml` abre a biblioteca num Windows de verdade quando algo daqui muda.

## Compilar (Linux)

Precisa de `g++`, `g++-mingw-w64-x86-64-posix` e `pip install scons`.

```
git clone --depth 1 -b godot-4.5-stable https://github.com/godotengine/godot-cpp /tmp/godot-cpp
cd nativo
export GODOT_CPP=/tmp/godot-cpp
scons platform=linux
scons platform=windows use_mingw=yes
cd ..
godot --headless --path . -s res://ferramentas/marcar_nativo.gd
```

Os arquivos de `bin/` vão para o git. O mesmo código compilado na mesma máquina dá o mesmo arquivo; só compile de novo
quando `src/` mudar, porque biblioteca diferente faz o launcher baixar o jogo inteiro uma vez.

Classe nova: arquivo em `src/`, uma linha em `src/registro.cpp` e, se usar outra classe do Godot, o nome dela em
`classes_usadas.json`.
