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
