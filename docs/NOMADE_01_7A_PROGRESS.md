# Nômade · Floresta ancestral 01.7A

## 01.7A · CP01 · Inventário · 2026-12-30 09:06

Base local efetiva CP06 01.7, 1.271 árvores, quatro IDs arbóreos. Auditados 25 arquivos de 4.227.521.927 bytes. As 14 fotos em docs/screenshots/01_7/reborn e os JSONL em docs/01_7 são as referências reais.

Os dois ZIPs island_tree_03 têm SHA-256 diferentes por metadados de empacotamento. Os hashes de todos os membros coincidem. Processar somente o nome sem sufixo. Manter a escolha anterior de rock_moss_set_01.

audit.log registra dependências, 10 GLBs com CC BY 4.0 e 15 ZIPs. Contados 4.635.119 pontos no carvalho de 200 anos, sem faces. Validação offline.

tools/import_forest_017a.py, docs/01_7a/{inventory,baseline}.json e resources/nomade/forest/allowed_assets_017a.json.

## 01.7A · CP02 · Separação e processamento · 2026-12-30 09:08

Separados os exemplares de cada pacote pelas hierarquias de nós. Identificados 17 carvalhos, nove abetos, cinco bétulas e três exemplares Mighty Oak. O pacote misto tem macieira, cerejeira, ameixeira e framboeseira com frutos nos atlas.

Preservar troncos e atlas originais. Excluir os pisos de exposição, exemplos de estação, referências humanas e rochas do pacote misto. Reservar a nuvem de pontos para referência sem fabricar faces.

stage.log e stage_ph.log registram a separação e a correção da opacidade de 16 bits. Blender 4.5.9 processou em segundo plano 999.926 faces de old_oak e 314.615 faces recortadas da base com cavidade, conforme decimate.log e decimate_ph.log.

tools/stage_forest_017a.py, tools/blender_forest_017a.py e assets/nomade/forest/maps.

## 01.7A · CP03 · Biblioteca e níveis de detalhe · 2026-12-30 09:11

Construída biblioteca candidata de 69 modelos com três malhas alternativas e quarto nível por retrato do motor.

Usar níveis separados nos pacotes e redução por componente nas copas. Atlas de retratos único com recorte alfa, mipmaps e compressão VRAM. O primeiro Mighty Oak tem um segundo contato deslocado e fica fora da população. As duas bétulas de outono ficam como referências de estação.

library.log registra 62 mapas referenciados. portraits.log registrou 69 retratos no Forward+. A inspeção visual inclui o atlas de cada silhueta.

tools/process_forest_017a.py, scripts/nomade/forest_bank.gd, resources/nomade/forest, assets/nomade/forest e tests/bake_forest_atlas.gd.

## 01.7A · CP04 · Reconstrução · 2026-12-30 09:11

Tronco antigo e bifurcação com cavidade receberam enxertos de carvalhos compatíveis. Ramos retorcidos e folhagem adicional receberam grupos de folhas orientados sobre a geometria original.

Preservar as UVs da casca, aparar o chão do escaneamento e sobrepor a junção da copa. Manter a cavidade como detalhe visual fechado para o personagem.

Primeiro nível com 69.945 e 72.308 triângulos nos dois enxertos. O recorte e a silhueta passaram pela inspeção de atlas. Verificação em jogo pendente.

tools/{stage_forest_017a,process_forest_017a}.py e recursos locais da biblioteca.

## 01.7A · CP05 · Raízes · 2026-12-30 09:14

6.430 trajetórias conectadas em 873 árvores, incluindo dez sobre rochas. Malha de raízes e folhas secas dividida em 153 setores.

Amostrar terreno real ao longo de cada bifurcação. Usar as envoltórias das rochas locais e enterrar as pontas. Comprimir por setor para leitura incremental.

roots.log confirma 13.672.762 bytes, 18.900 folhas e 6.321 segmentos físicos candidatos. A validação de contato no motor fica no CP13.

tools/nomade_ground.py, tools/bake_nomade_017.py, tools/roots_forest_017a.py, assets/nomade/forest/{roots.bin,regions.json}.

## 01.7A · CP06 · Centenárias · 2026-12-30 09:14

Plantados 122 carvalhos de grande porte por estágio, com exemplares adicionais de referência.

Espaçamento baseado nas dimensões da copa e do tronco, com exclusão dos marcadores e corredores.

distribution.log confirma 122/122 no grupo superior e 295/295 no grupo adulto. Conferência offline.

tools/bake_forest_017a.py e docs/01_7a/distribution.json.

## 01.7A · CP07 · Marcos · 2026-12-30 09:14

Três árvores monumentais com 56, 52 e 50,5 m, mais duas silhuetas especiais de 44 e 34 m.

Usar clareiras naturais selecionadas antes do povoamento. A cavidade é cenográfica.

Posições individuais registradas sob landmarks. Os cinco locais passaram pelas máscaras de água, marcadores e espaço.

assets/nomade/forest/instances.json.

## 01.7A · CP08 · Árvore Ancestral do Nômade · 2026-12-30 09:14

Posicionada na encosta em (-86,5, 36,0, -73,5) com copa reforçada, raízes, musgo e flores.

Preservar a silhueta do tronco envelhecido. A base com cavidade foi usada como um marco distinto no leste.

Altura de referência 56 m, diâmetro estimado 9,13 m. Alcance máximo de raiz de 14,90 m na base offline.

assets/nomade/forest/{ancient.bin,details.json}.

## 01.7A · CP09 · Distribuição · 2026-12-30 09:14

2.798 árvores individuais após expansão, 2,20 vezes a referência. 1.527 árvores, 315 arbustos e 62 troncos caídos adicionais.

Seed 12001701. Os 1.271 troncos anteriores, gramíneas, lago e pedras mantêm suas posições.

distribution.log registra a seleção das 65 variantes aprovadas. Validação de exclusões e desempenho pendente.

tools/bake_forest_017a.py, assets/nomade/forest/instances.json e docs/01_7a/distribution.json.

## 01.7A · CP10 · Colisões · 2026-12-30 14:14

Ajuste local de perfis Y para 1.456 árvores e 62 troncos caídos. 5.692 cápsulas de madeira e 6.274 de raízes distribuídas por 345 células. Cavidade apenas visual.

Ativação a 70 m com saída a 87 m, camada 4 e reutilização independente das trocas visuais. Colisões 01.7 preservadas.

Godot Forward+ physics.log, zero falhas. Contato lateral na Ancestral e 24/24 passos com contato na raiz, 0,629 m. Os quatro perfis conservaram 1.869 formas ativas no ponto de prova. isolation.log validou 15 controles e 24 combinações de terreno.

tools/seal_forest_017a.py, scripts/nomade/forest_physics.gd, assets/nomade/forest/collisions.json, tests/validate_forest_017a.gd.

## 01.7A · CP11 · Flores e frutas · 2026-12-30 14:18

6.984 flores em manchas e 3.448 outros detalhes. 714 maçãs, 748 cerejas, 748 ameixas e 2.652 framboesas com identificadores persistentes no conjunto gravado.

Frutos em escala natural com pedúnculo, ancorados em vértices dos galhos. Apenas no LOD próximo e sem lógica de inventário. Preservados shrub_03 e weed_plant_02 da 01.7.

offline2.log verifica coordenadas, unicidade e correspondência com a malha. physics3.log verificou no Godot as 4.862 transformações e 306 instâncias na vista do pomar.

assets/nomade/forest/{details,fruit}.json, scripts/nomade/forest_fruit.gd, scripts/nomade/forest.gd e tools/check_forest_017a.py.

## 01.7A · CP12 · Otimização · 2026-12-30 14:18

Após revisão das linhas de visão, a população final é de 2.727 árvores, 2,15 vezes a base. Quatro níveis visuais, leitura por intervalo e páginas de 32 formas físicas.

Evitar a reconstrução de um único corpo composto com milhares de formas. Restringir os efeitos das trocas de perfil aos lotes visuais. As 65 variantes incluem 59 modelos arbóreos, quatro arbustos e dois troncos.

Rota de desenvolvimento em Forward+ médio 1080p. A divisão das colisões reduziu o pico observado de 42,53 para 23,78 ms e o p99 de 29,67 para 19,30 ms entre route.log e route2.log. Séries finais registradas separadamente.

scripts/nomade/{forest,forest_bank,forest_physics}.gd, tests/nomade_route_017.gd, resources/nomade/forest e docs/01_7a/verification.json.

## 01.7A · CP13 · Testes e capturas · 2026-12-30 14:21

102 PNGs reais conferidos em 1920 × 1080. 15 pares com câmera e luz idênticas, 65 modelos da galeria, três LODs adicionais e quatro sobreposições físicas.

O comparador mantém as capturas diretamente do Godot. A revisão corrigiu o desalinhamento de pivôs dos pacotes, as transições de casca e a obstrução de enquadramentos. A importação de teste usa o modo de recuperação para isolar o editor externo.

Godot 4.8 Forward+ na RTX 4050 Laptop. Percurso com 122,68 FPS, p95 16,18 ms, p99 20,02 ms e pico de 26,54 ms. 15 ilhas de controle. 199 hashes de generated e 330 arquivos Reborn preservados. validation.txt contém os logs consolidados.

VALIDAR_FLORESTA_NOMADE.bat, tools/validate_forest_017a.py, tests/{forest_capture,gallery_forest_017a,validate_forest_017a}.gd, docs/01_7a/{screenshots.json,validation.txt}, docs/screenshots/01_7a/{forest,before,gallery} e docs/NOMADE_BENCHMARK_01_7A.md.

## 01.7A · CP14 · Documentação e entrega local · 2026-12-30 23:49

Guia de operação, galeria navegável, comparador offline, licença por arquivo, registros de testes e medição consolidados. Os 14 checkpoints da 01.7A estão registrados.

A lista da 01.7A mantém os 25 originais previstos. O inventário separado registra os 76 arquivos adicionais encontrados localmente sem extração, autorização de uso ou incorporação. Mantida a alteração externa que habilitou o editor Thais World. Nenhum push executado.

Retomada após CP13. Nova conferência dos 25 originais e 529 arquivos protegidos, 102 PNGs e links do guia. Teste da navegação do comparador por script em Node com DOM simulado. Os 101 brutos de novos_assets estão ignorados pelo Git. Nenhuma alteração nas demais ilhas.

README.md, ROADMAP.md, CHANGELOG.md, docs/{ARCHITECTURE,KNOWN_ISSUES,NEXT_STEPS,NOMADE_01_7A,THIRD_PARTY_ASSETS}.md, docs/NOMADE_COMPARAR_01_7A.html, docs/01_7a/{attributions,unlisted}.json, tools/{credits_forest_017a,import_forest_017a}.py, GALERIA_FLORESTA_NOMADE.bat, scenes/debug/forest_gallery.tscn e scripts/nomade/forest_gallery.gd.
