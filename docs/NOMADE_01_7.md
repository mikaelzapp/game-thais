# Ilha do Nômade · Reborn 01.7

Abra **INICIAR.bat** na raiz, selecione o Godot 4.8 local e execute com **F5**. A biblioteca otimizada acompanha o projeto. Para jogar, basta o motor importar os recursos. O mundo existente e os arquivos de pintura continuam em uso.

[Comparar as 14 câmeras e abrir a galeria](NOMADE_COMPARAR_01_7.html) · [Desempenho](NOMADE_BENCHMARK_01_7.md) · [Testes](01_7/validation.txt) · [Checkpoints](NOMADE_01_7_PROGRESS.md) · [Arquivos](01_7/files.txt)

## Inspeção

| Tecla | Ação |
|---|---|
| I | Avançar pelos dez pontos de inspeção. O painel também tem quatro vistas de detalhe. |
| F9 | Alternar Reborn e 01.6.1 na mesma câmera. |
| F2 | Alternar voo e movimento físico. A colisão exige a vegetação correspondente ligada. |
| F3 | Mostrar os contadores da vista, inclusive as células de grama pendentes. |
| Y | Alternar os quatro níveis de qualidade local. |
| V, L, G | Alternar vegetação, grama curta e tufos altos, respectivamente. |
| C, Shift+C | Isolar componentes do Nômade e alternar folhagem. |
| F8, N | Alternar biblioteca oficial e visual original. |
| P, H, R | Mudar a iluminação, esconder a interface e salvar uma captura. |
| U | Medir dez segundos. Com Reborn ativo, salva em `user://benchmark_nomade_017.jsonl`. |

## Paisagem

A extensão usa a ilha `nomade` com semente 12001 da base v001. O relevo, a colisão do terreno e a hidrografia continuam sendo os do projeto. Os arquivos independentes em `assets/nomade/reborn` contêm posições, células de grama e uma máscara local de solo. As áreas da praia, acampamento, caverna e jangada permanecem abertas para a narrativa. O shader do solo mistura terra exposta e vegetação nas bordas dessas áreas.

O campo foi calculado sobre os triângulos físicos. Há 896.825 posições potenciais de tufos em 1.098 células de 12 m. O motor seleciona uma fração por distância e qualidade. Cada tufo tem 48, 23, 12 ou 8 lâminas conforme o LOD. Curvatura, largura, direção, variação de cor, espigas, rajadas e sombra de contato dão forma ao campo. A altura teórica máxima é 1,58 m. A camada nova convive com o tapete e os tufos da versão anterior. Na vista de grama com qualidade média, o motor registrou 44.897 tufos da extensão.

As 17.004 posições de objetos incluem 1.271 árvores, 1.843 rochas e 13.890 plantas menores. Há 163 árvores entre 18 e 27,78 m. Cada objeto usa escala uniforme. As quatro distâncias de detalhe são alternativas por instância. A margem combina pedras agrupadas, líquen, musgo e transição de umidade. O lago mantém o contorno físico e usa profundidade, ondas e reflexo aproximado do céu. A iluminação geral do mundo foi preservada.

Troncos pequenos, médios e grandes recebem cilindros. As pedras a partir de 33 cm de altura ou 80 cm de extensão horizontal recebem envoltórias convexas do LOD mais simples. Os 2.844 volumes aproximam as formas e evitam a física de cada triângulo. A camada 3 é ativada no Nômade próximo. A máscara do jogador volta à base nas demais ilhas.

## Fontes locais e escolhas

Os [11 ZIPs inventariados](01_7/inventory.json) ocupam 1.366.454.012 bytes. A [auditoria de cenas](01_7/blender_inventory.json) complementa a lista de formatos, variantes, mapas e referências. Os arquivos auxiliares FBX, USDC e MaterialX ficam como referência. A inspeção de dependências desses formatos se limita às referências detectáveis. A geometria usada no jogo vem dos glTF e buffers locais. As esferas de demonstração dos três materiais de superfície ficam fora do jogo.

| Origem Poly Haven | Aproveitamento |
|---|---|
| fir_sapling_medium, pine_sapling_small | 3 variantes de cada |
| shrub_03, weed_plant_02 | 4 e 5 variantes |
| rock_07, rock_moss_set_01, rock_moss_set_02 | 1, 6 e 7 variantes |
| leafy_grass, lichen_rock, mossy_rock | 3 materiais PBR |

No conjunto 01 de rochas, as duas cenas Blender têm o mesmo SHA-256. As três entradas comuns aos ZIPs coincidem em tamanho e CRC. O pacote completo `rock_moss_set_01_2k.zip` fornece os seis modelos e os mapas necessários. O conjunto 02 contém sete modelos no ZIP com sufixo `.blend.zip`. Os dois originais da versão 01 permanecem guardados.

Há referências a JPGs com equivalentes PNG e a canais de rugosidade presentes no ARM. O processamento usa a normal OpenGL, a oclusão no vermelho e a rugosidade no verde do ARM, com alfa separado quando disponível. As superfícies conservam também a altura. Os HDRIs de apresentação e alguns mapas individuais de máscara e deslocamento ausentes nas cenas Blender ficaram fora do material de jogo. As mudas de pinheiro reutilizam o atlas de agulhas autorizado da árvore adulta.

O total de 42 mapas otimizados inclui 33 dos arquivos novos e nove derivados do pinheiro anterior. As rochas, superfícies, o abeto médio e o pinheiro próximo usam 2K. A vegetação menor usa 1K. Os materiais são compartilhados, com mipmaps e compressão de VRAM. A distância usa mipmaps e os mapas anteriores do pinheiro distante. Não foi demonstrado benefício de duplicar os outros mapas para distâncias longas. A execução usa somente os derivados locais.

A lista original de 17 IDs permanece em `resources/nomade/allowed_assets.json`. A [lista 01.7](../resources/nomade/reborn/allowed_assets_017.json), o [manifesto](../resources/nomade/reborn/manifest_017.json) e o [índice de posições](../resources/nomade/reborn/landscape_017.json) vinculam a extensão à base, aos dez IDs novos e aos arquivos por SHA-256. Uma falha de integridade na extensão mantém a 01.6.1 disponível se a base estiver íntegra. O teste de falha foi feito em cópia separada.

## Reprodução local

Foi usado Windows, Godot 4.8 Forward+ em Vulkan, Blender 4.5.9 LTS e Python 3.12.10 com NumPy 2.6.0, SciPy 1.18.1 e Pillow 13.0.0. Para preservar os registros desta rodada, use uma cópia para repetir as capturas. O procedimento abaixo trabalha na raiz da cópia com os executáveis já instalados. Defina `$godot` e `$blender` com os caminhos dos executáveis locais. Use o Python do ambiente que contém as dependências.

```powershell
python -B tools/validate_nomade_017.py $godot
node tests/check_nomade_017_ui.cjs
```

O parâmetro `--only` seleciona `offline`, `import`, `legacy`, `runtime`, `gallery`, `photos`, `route` ou `evidence`. A verificação de evidências depende dos logs e PNGs correspondentes. A referência entregue foi registrada antes da integração. Uma nova execução de `photos` usa o controle F9 para a referência. O teste Node simula o DOM do painel e confere arquivos, navegação e divisor. As imagens foram produzidas pelo Godot.

### Reconstrução opcional dos derivados

Com o editor fechado, em uma cópia contendo os 11 ZIPs e as fontes locais de 01.6.1, use a sequência abaixo. A primeira operação inspeciona todos os arquivos antes de preparar os dados. O Blender reutiliza recibos válidos. O cache de geometria fica fora do projeto em `../nomade_tools_017/cache`.

```powershell
python -B tools/import_nomade_017.py --stage
& $blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/audit_nomade_blends_017.py
& $blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/process_nomade_017.py
python -B tools/nomade_017_pine.py
python -B tools/bake_nomade_017.py
python -B tools/import_settings_017.py
python -B tools/validate_nomade_017.py $godot --only import
```

Os ZIPs ficam em `novos_assets`, com `.gdignore` visível ao Git e os brutos ignorados. As terminações de linha dos JSONs verificados por hash estão fixadas no Git. Os arquivos PNG e GLB seguem as regras LFS existentes. Antes de eventual publicação autorizada, conferir os limites vigentes de arquivo e as cotas LFS do GitHub. Nenhuma publicação foi feita.

## Alcance da validação

A conferência offline cobre todas as posições. No Godot foram usados raycasts nas 17.004 posições e em 1.288 raízes de grama, consultas de física nos 2.844 volumes e uma varredura de personagem contra um tronco. Houve verificações de uma região em cada uma das outras 15 ilhas e das 24 combinações de terreno no Nômade. O comparador cobre 14 pares em 1080p e 119 vistas de galeria agrupadas em 32 PNGs. O teste de voo mede carregamento em movimento. A caminhada física foi verificada separadamente. Veja os [limites das medições](NOMADE_BENCHMARK_01_7.md) antes de extrapolar para outras máquinas.
