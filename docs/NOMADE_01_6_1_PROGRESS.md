# Nômade 01.6.1 — progresso local

## 01.6.1 · Retomada · CP01, 02 e 04 · 2026-12-29 09:03

Recuperados scripts, shader, três materiais em cinco slots e 12 fontes locais com recibo. O estado efetivo na pasta ativa era 01.6.

Usar o pacote local 01.6.1 e somente as fontes, o manifesto e o suporte a ZIP compatíveis da cópia tst. Preservar as pastas originais e não tocar em generated/.

Backup ../Thais_pre_0161_local.zip verificado por CRC. 508 hashes de referência. Verificação local dos mapas e fontes passou. Download de Bermuda interrompido na resolução de caminho, em correção.

Inventário em docs/01_6_1/baseline.json e recuperação em recovery.log. O acompanhamento inclui este registro, ROADMAP, CHANGELOG, DEVELOPMENT_PROGRESS, DECISIONS, TEST_RESULTS, FILES_01_6_1 e checkpoints.log.

Concluir os dois downloads permitidos e processar cada variante separadamente.

## 01.6.1 · CP03 · aquisição concluída · 2026-12-29 09:04

Obtidos pine_tree_01 2K e grass_bermuda_01 1K do Poly Haven. As 12 fontes locais foram mantidas.

Preferência por Blend para isolar objetos dos arquivos de demonstração. Validar todos os caminhos antes das transferências paralelas, evitando concorrência ao criar a pasta de texturas no Windows.

Verificação do importador passou para os 17 IDs, ainda sem GLBs. Blender 4.5.9 portátil conferido por SHA-256. Logs acquire_pine_tree_01.log e acquire_bermuda_retry.log.

tools/import_nomade_assets.py, resources/nomade/allowed_assets.json e assets/nomade/source/polyhaven/{pine_tree_01,grass_bermuda_01}.

Processar os 14 modelos e testar os quatro níveis de detalhe no Godot.

## 01.6.1 · CP05 · processamento · 2026-12-29 09:08

Blender 4.5.9 em segundo plano produziu 56 GLBs, quatro níveis por modelo. Materiais PBR compartilham os PNGs dos LODs.

Carregar somente objetos escolhidos. Aproveitar a malha do tronco e dos galhos, distribuir cartões recortados do atlas nas copas amostradas e agrupar tufos reais de Bermuda. Guardar originais sem modificações.

13 modelos passaram no lote blender03.log. A malha aberta pine_roots excedeu a cota e foi corrigida isoladamente. blender04.log confirma o 14º modelo e a verificação do manifesto. Inspeção gráfica pendente.

tools/nomade_blend.py, tools/process_nomade_assets.py, assets/nomade/processed/models, resources/nomade/allowed_assets.json e respectivos recibos.

Inspecionar a galeria e verificar a integração na ilha.

## 01.6.1 · CP06 · galeria e diagnóstico · 2026-12-29 09:10

Executadas as 59 vistas da galeria em Vulkan Forward+ na RTX 4050. O primeiro teste da ilha não esperava o streaming. As imagens vista_*.png desse ensaio serão substituídas por pares sincronizados.

Excluir a documentação da importação de traduções CSV do Godot. Desligar simplificação automática adicional nos GLBs. Visualizar os quatro níveis na mesma escala.

gallery.log registra 59 vistas. runtime01.log registrou solo 1024 e biblioteca ativa. A contagem por nome omitiu nós renomeados, por isso a contagem será refeita por referência de malha.

docs/.gdignore, tests/nomade_gallery.gd, scripts/nomade/gallery.gd, scripts/nomade/official_assets.gd, arquivos GLB.import, docs/screenshots/01_6_1/gallery/.

Ajustar cobertura, materiais e capturas com streaming real.

## 01.6.1 · CP07–13 · integração e LOD · 2026-12-29 09:13

Solo com transição contínua, sombra na base dos troncos e PBR conferido. Distribuição com Bermuda, dois capins, coníferas, flores, musgo, raízes, tocos, arbustos e samambaias. F8 alterna a biblioteca e Shift+C controla também as copas externas.

A distância de cada árvore determina o LOD. Toda âncora ativa recebe antes uma reserva para LOD3. Filas de terreno e cotas compartilhadas continuam com seleção legada. Mipmaps e compressão de VRAM para 57 mapas compartilhados.

Importação final desta etapa sem erros em import03.log. Em preview02.log, cinco câmeras reais 1280×720 com streaming concluído. Revisão das imagens levou a ajustes de sombreamento, raízes e cobertura. Medição formal pendente.

scripts/{island,world,carpet_grass,micrograss,controller}.gd, scripts/nomade/{assets,official_assets}.gd, resources/nomade/{terrain,official_foliage}.gdshader, perfis visual_profile e quality_profiles, importações PNG, tests/nomade_capture.gd e tools/validate_nomade_suite.py.

Medir em 1080p, conferir contato físico, integridade das fontes, controles e isolamento das 15 ilhas.

## 01.6.1 · CP14 · regressão e correção de captura · 2026-12-29 14:06

Seis validadores legados passaram no Godot headless. A primeira série de benchmark foi descartada porque recebeu entrada da câmera e o Windows limitou a altura da janela.

Travar entradas apenas no executor de testes. Exigir textura real de 1920×1080, câmera imóvel, mesma luz e filas vazias. Preservar as sessões interativas abertas.

Logs legacy_*.log mostram física nas 16 ilhas, 43 raycasts sob água, 16 de vegetação, 120 de micrograma, 110 de tapete e zero falhas. Os avisos no tapete correspondem à injeção de malha vazia no teste. benchmark_rejected.* não é evidência de desempenho.

tests/nomade_capture.gd, tools/validate_nomade_suite.py e docs/01_6_1/legacy_*.log.

Conferir pares de capturas e medir novamente apenas com a câmera e a resolução corretas.

## 01.6.1 · CP14 · validação Forward+ · 2026-12-29 14:07

Os 14 modelos oficiais foram instanciados em teste real com todos os chunks do Nômade em LOD0. A contagem agora identifica as malhas por referência.

Verificar as 354 âncoras de árvores e amostras de tufo e tapete diretamente na física. Conferir a mesma instância de vegetação e o mesmo material antes e depois em um chunk de cada ilha de controle.

runtime_final.log passou sem erros. 381 testes de contato, 24 combinações de chunk e LOD, quatro reservas, controles em 15 ilhas, F8, copas e retorno à base. Foram 787.547 triângulos nas árvores ativas do ensaio médio, com limite local de 880.000.

tests/validate_nomade.gd, docs/01_6_1/runtime_final.log.

Completar auditoria offline, galeria após compressão e séries 1080p.

## 01.6.1 · CP14 · integridade e imagens · 2026-12-29 14:10

Concluídas 42 capturas a 1920×1080 em 14 posições, cada uma nos modos 01.5.1, biblioteca 01.6 com PBR e 01.6.1. Galeria definitiva com 59 vistas. A caminhada executou 20 passos físicos.

Rejeitar nomes de arquivo normalizados pelo Windows antes da extração e corrigir a fixture que trocava a barra antes do teste. A extração local usa pasta temporária, limites e lista de nomes por ID.

25 testes passaram em unit_final.log. integrity.log verificou os 56 GLBs e 391 arquivos preservados, incluindo os 177 arquivos gerados. evidence.log verificou câmera, luz, filas e resolução. Digests em images.sha256.

tests/{nomade_integrity,check_nomade_evidence,test_nomade_assets,test_import_ambientcg}.py, tools/import_{nomade_assets,ambientcg}.py, docs/screenshots/01_6_1/{gallery,captures} e docs/01_6_1/.

Terminar o protocolo de benchmark e consolidar a documentação de entrega.

## 01.6.1 · CP15 · desempenho e comparação · 2026-12-29 14:16

Concluídas 33 medições de 10 s em quatro vistas, totalizando 42.084 quadros. Medianas em qualidade média de 111,4 FPS nas coníferas, 152,8 na clareira, 119,6 no lago e 175,3 no panorama. A meta de 60 FPS foi superada nessas vistas.

Manter o mesmo solo PBR nas comparações com a vegetação 01.6 e informar a carga compartilhada da GPU. As cenas fixas não estimam a pior travessia. O p95 de 19,26 ms em Ultra nas coníferas indica variação mesmo com mediana de 87,7 FPS.

benchmark.log e benchmark.jsonl passaram no verificador de matriz, duração, câmera, luz, resolução e filas em Forward+ 1080p. Pico residente de 1.055,6 MiB no Windows. comparador.log confirmou os 42 caminhos e controles via DOM simulado.

tools/report_nomade_benchmark.py, tools/validate_nomade_suite.py, VALIDAR_NOMADE_ASSETS.bat, docs/NOMADE_ASSET_BENCHMARK.md, docs/NOMADE_COMPARAR_01_6_1.html, docs/01_6_1/{benchmark.log,benchmark.jsonl,working_set.log,comparador.log}.

Verificar importação sem cache e fechar o inventário e pacote local.

## 01.6.1 · CP16 · entrega local · 2026-12-29 14:19

Integração técnica concluída para os 17 IDs autorizados do Nômade. O projeto editável abre no Godot 4.8 com os materiais, 14 modelos e quatro LODs por modelo. Comparador local, créditos, relatórios e guia de reprodução atualizados.

Incluir fontes, recibos, configurações de importação e logs da validação no ZIP. Excluir caches, metadados Git, capturas preliminares e a medição rejeitada. Preservar os originais e manter a entrega local. O arquivo SHA-256 externo e o log de empacotamento são gerados após fechar o ZIP.

A cópia sem .godot importou e passou em Forward+ com os 14 modelos, 381 contatos e controles nas 15 ilhas. Um teste isolado de hash divergente desativou o banco 3D e manteve o PBR e os modelos 01.6. Manifesto da cópia restaurado. Logs clean_import.log, clean_runtime.log e fallback.log. Links internos e contagens do inventário conferidos.

README, ROADMAP, CHANGELOG, docs/{ARCHITECTURE,DECISIONS,DEVELOPMENT_PROGRESS,KNOWN_ISSUES,NEXT_STEPS,TEST_RESULTS,WORLD_DESIGN,FILES_01_6_1}, guias NOMADE_ASSET*, docs/screenshots/01_6_1/README.md, docs/01_6_1/credits.json, docs/01_6_1/files.txt, tools/process_nomade_assets.py.

Entrega local em ../Projeto_Thais_01_6_1_Nomade_validado.zip com SHA-256 ao lado. Sem publicação, geração do mundo ou alteração dos snapshots. Os limites das medições e da verificação visual constam de KNOWN_ISSUES.md.

Conferência após o fechamento do ZIP em docs/01_6_1/package.log. Os 1.217 arquivos passaram por CRC e comparação SHA-256 com a origem. Tamanho de 2.044.658.811 bytes. SHA-256 do pacote 47447817017c75429eb436cd46afff66b9da70265a48b25888693c0ccfa6aaff.

## Continuidade em 01.7

A versão 01.6.1 permanece disponível pelo F9. A integração local dos dez novos IDs e seus testes estão nos [checkpoints da 01.7](NOMADE_01_7_PROGRESS.md). O pacote e os resultados históricos da 01.6.1 foram preservados.

## Continuidade em 01.7A

A [floresta ancestral](NOMADE_01_7A_PROGRESS.md) acrescenta os 14 checkpoints da expansão local. Os IDs e arquivos das etapas anteriores permanecem na biblioteca. O F11 compara a expansão com a 01.7 e o F9 volta à 01.6.1.

## Continuidade 01.8 · 2026-12-31 09:53

A biblioteca de 17 IDs permanece intacta. A continuação dos trabalhos de gráficos, máscaras e World Editor está no [registro da 01.8](NOMADE_GRAPHICS_PROGRESS.md).
