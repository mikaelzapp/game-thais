# Progresso da revisão gráfica do Nômade 01.8

**Último checkpoint concluído · CP08.** Os registros em andamento abaixo são históricos. O pacote está validado localmente com a ressalva de estabilidade do Vulkan descrita no CP08. Sem publicação ou alteração de snapshot.

## 01.8 · CP01 · Diagnóstico · 2026-12-31 00:12

Base 2741aca, FOREST CP14 e Thais World Editor ativo. 101 originais inventariados e 737 arquivos de referência.

Reutilizar as bibliotecas 01.6.1, 01.7 e 01.7A com as duas correções do editor. Inspeção do ZIP 01.6 em memória.

Godot 4.8 Forward+ em 1080p. 16 vistas e painel antes da intervenção. Cinco médias entre 98,49 e 284,43 FPS. Editor com 16 ilhas e 43 entradas.

docs/01_8/{baseline.json,before.jsonl}, docs/screenshots/01_8/before, tests/{graphics_018,editor_018}.gd, resources/nomade/graphics/{views,night}.json.

## 01.8 · CP02 · Solo e rochas · 2026-12-31 00:15

Campos de copas, coníferas e pedras, umidade, insolação, declive e exclusões locais. POM próximo e deslocamento de pedras por FBM com limite de 5,3 cm.

Reutilizar as 13 camadas PBR e os mapas OpenGL. Sem tesselação ou edição das superfícies físicas. O cálculo de copa é regional, com envio da textura de 600 × 500.

fields.log registrou 2.727 árvores, 1.843 pedras e 7.725 pontos de chão. cp02.log registrou solo e pedra no Forward+. Revisão suavizou a cor do solo e as fraturas.

tools/bake_graphics_018.py, assets/nomade/graphics, scripts/nomade/graphics/{ecology,graphics,litter}.gd, scripts/nomade/reborn.gd, resources/nomade/{graphics,terrain.gdshader,reborn/stone.gdshader}.

## 01.8 · CP03 · Vegetação · 2026-12-31 00:16

Grama com exclusão de solo morto, margens, pedras e reservas. Ajustes de vento, transmissão, sombra e oclusão por copa. Histerese dos LODs da expansão e detalhes de chão em lotes de 16 m.

Reaproveitar as malhas e instâncias da floresta. Pinhas, seixos, galhos e cogumelos são geometria original com posições calculadas na base LOD0.

Ecologia em Godot headless verificou adição, movimento, remoção, exclusão de uma árvore da base e restauração idêntica. A adição afetou 1.152 de 300.000 amostras. Forward+ cp03 registrou 75,93 FPS sob o pinheiro e 83,89 dentro da mata, antes da atmosfera.

resources/nomade/{forest/crown,official_foliage,reborn/blades}.gdshader, scripts/nomade/forest.gd, tests/ecology_018.gd.

## 01.8 · CP04 · Lago · 2026-12-31 00:18

Água local com refração limitada por profundidade, absorção por canal, dispersão aproximada, duas ondas, espuma, cáusticas e câmera planar espelhada.

Plano a 25,26027 m. A camada 19 fica fora da câmera refletida. Clipping por descarte nos materiais locais, intervalo adaptativo e ambiente na distância. Não há alteração de água física.

Forward+ cp04 mediu 97,90 FPS na vista do reflexo em Alto antes da atmosfera. O espelho de 576 × 324 registrou a vegetação oposta em mirror.png. Registro sem recursão.

scripts/nomade/graphics/lake.gd, resources/nomade/graphics/lake.gdshader, scripts/island.gd e máscaras de câmera nos materiais do Nômade.

## 01.8 · CP05 · Atmosfera e luz · 2026-12-31 00:19

Cinco horários e climas locais, cascatas, sombras de contato por SSAO, SSIL em Ultra e Cinemático, ambiente de câmera e seis volumes de névoa com ruído animado.

Preservar os quatro horários anteriores e inserir a noite durante a visita. A luz original é restaurada na saída. A névoa usa o espalhamento volumétrico real do Forward+.

cp05.log registrou quatro vistas, incluindo manhã e noite. Interior da floresta em Alto a 60,91 FPS antes das partículas. Os feixes dependem do alinhamento das copas com o sol.

scripts/nomade/graphics/lighting.gd, resources/nomade/graphics/ground_mist.gdshader, scripts/controller.gd.

## 01.8 · CP06 · Partículas e pós-processamento · 2026-12-31 04:49

Nove emissores GPU reutilizáveis, fogueira de referência na reserva sem colisão, interação de margem, vagalumes, folhas, insetos e poeira. Iluminação HDR interna, Filmic e glow por limiar.

Emissão limitada por bioma, hora, distância e orçamento. Uma luz local da fogueira e ausência de luz individual nos vagalumes. Limitar brasas à altura da fogueira após inspeção.

cp06.log e cp06.jsonl registraram quatro vistas em Alto, 73 partículas orçadas na fogueira, 71 na margem à noite e 80,01 FPS de média no teste do reflexo. Iniciada exploração prolongada no Médio.

scripts/nomade/graphics/{air,lighting,graphics}.gd, resources/nomade/graphics/air.gdshader, tests/explore_018.gd.

## 01.8 · CP07 · Editor e persistência · 2026-12-31 04:57

O painel usa os mapas e materiais do Nômade, biblioteca de 108 modelos com miniatura, busca e filtros, cinco perfis, LOD manual e automático, pintura contínua e proteção por região. A camada opcional nomade018 mantém o esquema 1 e as posições manuais.

A edição por ID desativa a instância, os segmentos físicos e os triângulos de raízes associados na cópia em memória. A prévia limita grama por distância e dispensa o jogo, as partículas e o espelho. A escrita continua explícita e protegida por backup.

editor_after.log confirmou 65 modelos × 4 níveis, pintura, proteção, histórico, persistência em user:// e isolamento. runtime.log comprovou remoção de 403 segmentos na amostra, reversão, colisão manual, F12, cinco perfis e restauração ao visitar as 15 ilhas de controle. Captura 16 em Forward+.

addons/thais_world_editor, scripts/nomade/{forest,reborn,graphics/graphics,assets,bank_017,forest_bank,official_assets,meadow_017}.gd, tools/index_018.py, root_owners.json, tests/{runtime,editor}_018.gd, .gitattributes.

## Continuidade 01.8 · 2026-12-31 09:53

CP07 validado. CP08 em andamento. Os testes de isolamento e colisões passaram. A exploração de 900 s no Médio registrou 50.821 quadros, 8.891 passos e 140 respingos. A referência before está congelada. As 16 câmeras de after e a imagem 16 do painel estão gravadas. A face vertical da rocha na vista 03 motivou uma segunda projeção triplanar com os mapas aprovados de líquen e musgo. Restam a revisão dessa vista, a coleta dos perfis, o ensaio de SDFGI e a exploração em Alto. Verificar os logs antes de retomar qualquer série. O validador final lê os JSONL e os logs em docs/01_8.

### CP08 · medições fixas concluídas

Os 17 pares, o comparador, a correção triplanar da rocha, a medição isolada do lago em Cinemático e o ensaio de SDFGI estão em disco. O segundo percurso de 900 s está em execução no Alto. Monitorar docs/01_8/session_2.log. Ao término, validar com VALIDAR_GRAFICOS_NOMADE.bat --verify-only. As medições são lidas a partir de perfis independentes da série pareada. Preservar before sem repetir o diagnóstico.

### CP08 · nova execução do Alto

Preservados session_2_device_lost.txt e JSONL da tentativa interrompida por perda do dispositivo Vulkan. A nova coleta de 900 segundos em session_2 usa 45 FPS no teste, sem alterar os perfis do jogo. Confirmar o marcador EXPLORATION com failed=false no fim do arquivo. Validar o lote com VALIDAR_GRAFICOS_NOMADE.bat --verify-only e conferir a documentação após a gravação do relatório.

## 01.8 · CP08 · Otimização, validação e entrega local · 2026-12-31 10:25

01.8 integrada na cena de inspeção do Nômade v001. Cinco perfis medidos, controle local por F12, Y e P, editor com edição regional, comparador HTML e 17 pares de capturas reais. O jogo inicia em Médio quando não há preferência salva.

Manter SDFGI experimental após a medição do custo. Reduzir tufos por célula nos perfis inferiores, usar histerese nas árvores e corrigir as faces verticais das rochas com triplanar. Preservar os registros da interrupção Vulkan e da nova execução com teto de 45 FPS somente no teste do Alto.

VALIDAR_GRAFICOS_NOMADE.bat --verify-only passou com 737 hashes protegidos, 60 PNGs em 1080p, 17 pares, cinco perfis e duas explorações de 900 segundos. Médio com limite de 60 FPS registrou 8.891 passos. Alto com limite de 45 registrou 8.895 passos, 135 respingos e 2.248 atualizações do espelho. A primeira execução em Alto a 60 FPS perdeu o dispositivo Vulkan, sem causa determinada. Não há validação de 15 minutos a 60 FPS no Alto.

[Lista dos arquivos](01_8/files.txt) · [Resultados](NOMADE_GRAPHICS_BENCHMARK.md) · [Comparador](NOMADE_COMPARAR_01_8.html) · [Execuções](01_8/validation.txt)
