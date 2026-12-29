# Projeto Thais — Fase 01.1
## Instalação e continuidade
Versão completa independente; extraia em uma pasta nova. Para aplicar apenas o patch, faça backup de `phase01` e extraia os arquivos na pasta que contém `project.godot`. Não use sobre o projeto de 168 ilhas. A correção de pouso vulcânico anterior está incluída. Não execute GERAR_MUNDO para abrir esta revisão. Caso tenha um snapshot diferente de v001, execute ATUALIZAR_HIDROGRAFIA.bat após o patch. Nenhum arquivo existente em `generated/snapshots` foi alterado.

## Método
- Priority flood em vizinhança 8 da grade para encontrar cota de escape e depressão próxima à posição original. Nível escolhido abaixo da cota de escape e limitado à altura antiga, componente conectada. Lago sem depressão suficiente não é representado artificialmente.
- Rios: perfil original ajustado à cota do lago, leito local e margens; altura central não crescente. A união lago/rio privilegia a superfície do lago onde coincidem; não é simulação hidráulica. Clipping linear por profundidade no triângulo do terreno de cada LOD. A margem possui deslocamento visual de 1,5 cm para reduzir z-fighting. Pequenas diferenças de altura/área entre LODs e trechos secos podem ocorrer. Quedas celestes partem das arestas molhadas da malha, seguem para nível do oceano, sem simulação de impacto ou espuma.
- Texturas RGB originais e periódicas, 512x512, ruído multiescala e padrões de rocha/cristais. Shaders por ilha, triplanar para rocha, escalas em metros, mipmaps, rugosidade e máscaras de altitude, inclinação, umidade estimada por bioma e proximidade hídrica. Perfil editável por JSON; sem normal maps e sem deslocamento físico. Água/lava animadas, não simuladas.
- Memória: dados hidrológicos (~4,9 MiB em disco) lidos uma vez por ilha; malhas instanciadas somente com o proxy ou chunk correspondente. Texturas compartilhadas (17 RGB 512×512; aproximadamente 23 MiB caso GPU RGBA8 com cadeia completa de mipmaps, sem contabilizar overhead), sem duplicar textura por chunk. Nenhum novo corpo físico de água. Custo real não medido.

## Testes
`tests/validate_refinement.py` valida cada triângulo de água no LOD correspondente e reproduz sidecar; `tests/validate_data.py` valida geografia/topologia/determinismo. Logs anexos. `VALIDAR_REFINAMENTO.bat` testa no motor materiais, troca de LOD e raycast de água a solo em até 3 tiles por ilha; `VALIDAR_MUNDO.bat` testa pousos. Godot indisponível neste ambiente, ambos pendentes; a validação gráfica Forward+ deve ser feita manualmente.

## Arquivos alterados/adicionados
- scripts/island.gd, scripts/world.gd, scripts/material_library.gd, tests/validate_godot.gd (correção anterior), tests/validate_refinement.gd e .py.
- resources/terrain_materials.json, terrain_surface.gdshader, surface_water.gdshader; assets/terrain/textures/*.png.
- tools/generate.py, refine_hydrology.py, generate_textures.py; ATUALIZAR_HIDROGRAFIA.bat, VALIDAR_REFINAMENTO.bat; generated/hydrology/v001/**.
- README, ROADMAP, CHANGELOG, docs/ARCHITECTURE, DECISIONS, DEVELOPMENT_PROGRESS, KNOWN_ISSUES, TEST_RESULTS, NEXT_STEPS, WORLD_DESIGN, relatório e logs.

Commit sugerido (não realizado): `feat(terrain): refine biome textures and clip hydrology to terrain LODs`.
