# Resultados · 01.6.1

| Ensaio | Resultado documentado |
|---|---|
| [Python](01_6_1/unit_final.log) | 25 testes aprovados. O PowerShell identificou a saída de progresso em stderr como NativeCommandError. O executor unittest terminou com OK. |
| [Integridade](01_6_1/integrity.log) | 391 arquivos protegidos idênticos, incluindo os 177 de generated. 56 GLBs válidos com LODs decrescentes. |
| Blender | [Primeiro lote de 13](01_6_1/blender03.log) e [correção de raízes](01_6_1/blender04.log) com 14 modelos processados e recibos conferidos. |
| Godot headless | [Física nas 16 ilhas](01_6_1/legacy_godot.log), [43 raios sob água](01_6_1/legacy_refinement.log), [16 amostras de vegetação](01_6_1/legacy_vegetation.log), [quatro perfis de atmosfera](01_6_1/legacy_atmosphere.log), [120 raios de micrograma](01_6_1/legacy_micrograss.log) e [110 de tapete](01_6_1/legacy_carpet.log) sem falhas. O teste de tapete injeta uma malha vazia para verificar recuperação. |
| [Godot Forward+](01_6_1/runtime_final.log) | 14 modelos instanciados, 381 verificações de contato, 24 combinações de chunk e LOD, quatro reservas e controles em 15 ilhas. Perfil médio com 787.547 triângulos de árvores sob limite de 880.000. |
| Primeira abertura | [Importação sem cache](01_6_1/clean_import.log) e [execução gráfica](01_6_1/clean_runtime.log) da cópia independente sem erros. [Teste negativo](01_6_1/fallback.log) rejeitou um hash incorreto da cópia e preservou os modelos 01.6 com PBR ativo. |
| Imagens | [42 capturas](01_6_1/captures.log) de 14 posições, caminhada com 20 passos, [59 vistas da galeria](01_6_1/gallery_final.log), [verificação das câmeras](01_6_1/evidence.log) e [SHA-256 das imagens](01_6_1/images.sha256). O [teste dos controles do comparador](01_6_1/comparador.log) usou um DOM simulado em Node. |
| [Benchmark](NOMADE_ASSET_BENCHMARK.md) | 33 medições de 10 s ou mais a 1920×1080, com 42.084 quadros. A série anterior com altura reduzida e interferência de entrada foi descartada. |

Os resultados desta tabela se referem ao projeto editável em Godot 4.8. A [documentação da biblioteca](NOMADE_ASSETS_01_6_1.md) detalha o alcance dos testes e o [guia de reprodução](NOMADE_ASSET_IMPORT.md) lista os comandos.

---

## Histórico de desenvolvimento

# Testes 01.5.1
Executado `python tests/validate_carpet.py <ZIP 01.5>`: PASS 2.252 chunks, 11 células, 74.414 raízes determinísticas (1,8–4,5 cm, 34,6–795,7 raízes/m² nas amostras), 277 arquivos protegidos byte-idênticos, LODs aninhados, exclusões e limpeza. `python -m py_compile tests/validate_carpet.py` PASS. Ver validation_carpet_0151.log. Teste Godot preparado para injetar malha sem superfícies e recuperar base mantendo corpo físico; não executado. Sem FPS novo.

# Resultados 01.5 — offline
`python tests/validate_carpet.py <ZIP_01_4>` executado com sucesso. 2.252 chunks, 16 ilhas, todos os níveis e faces superiores/inferiores; LOD0 original 5.951.488 → 17.854.464; LOD1 1.673.856 → 3.347.712; LOD2 650.944 e LOD3 418.464 inalterados. Números somam todos os chunks hipoteticamente no mesmo LOD, não renderização simultânea. Erro máximo de arredondamento no plano 0,0003633 m. Onze células representativas, 45.360 raízes calculadas com hash determinístico e apoio barycêntrico, sem amostras bloqueadas por água/reservas, altura 2,2–6 cm; subset distante e limpeza testados em referência Python. Textura e rocha reproduzidas por SHA-256. 275 arquivos originais protegidos byte-idênticos. Ver `docs/validation_carpet.log`.
PENDENTE: `VALIDAR_TAPETE.bat` no Godot (16 ilhas, 4 LODs, shape físico original, determinismo real, amostras raycast, MultiMesh, pincel em memória e descarregamento), `VALIDAR_MUNDO.bat`, demais validadores e inspeção Forward+. Não foram obtidos FPS/VRAM novos nem screenshots reais. Preservação de arquivos não prova ausência de regressões runtime.

# Validação 01.4
PASS offline: 181.007 setores, 1.396.509 triângulos LOD0 secos elegíveis (filtro conservador), 5.390.432 pontos de referência aceitos após reservas; 4 meshes não degenerados, 6 reforços iniciais fora de reservas, 33 arquivos de índice idênticos em regeneração independente, 236 arquivos protegidos idênticos à 01.3. Reexecutado validate_data.py: 16 ilhas, 2.252 chunks, 4 LODs, 31 elementos hídricos e topologia PASS. Ver logs `validation_micrograss.log`, `validation_geometry_014.log`. Verificação estática dos caminhos e delimitadores dos shaders, não compilação.
PENDENTE: `VALIDAR_MICROGRAMA.bat` (raycasts, amostras GDScript, MultiMesh, pincéis em memória, LOD), `VALIDAR_MUNDO.bat`, demais testes Godot, compilação gráfica, FPS e persistência real da pintura. Não há benchmark 01.4. Nenhuma captura Godot foi fabricada.

# 01.3 — Testes reais
- `python tests/validate_atmosphere.py <ZIP 01.2>` PASS: quatro perfis com parâmetros válidos, textura 512×512 periódica reproduzida byte a byte, verificação básica de delimitadores em cinco shaders, 176 arquivos protegidos idênticos por SHA-256. Log `validation_atmosphere.log`.
- `VALIDAR_AMBIENTACAO.bat` preparado para verificar inicialização, quatro perfis, alternância, qualidade, materiais, água e vegetação. Não executado nesta máquina. A validação headless não substitui compilação/renderização Forward+; testes físicos anteriores não foram repetidos nesta revisão. FPS 164 é observação histórica, não resultado 01.3.

# Testes reais — Fase 01.2
- `python tests/validate_vegetation.py --reproduce` PASS: 1,169,949 registros, 16 ilhas, 20 perfis, 18 espécies, 26 modelos, 14 conjuntos PBR; todos os pontos no triângulo de suporte efetivo e fora das exclusões, erro máximo vertical 0,000169 m, regeneração byte a byte idêntica. Log `validation_vegetation.log`.
- `python tests/validate_data.py` PASS, `python tests/validate_refinement.py` PASS. Logs `validation_geometry_012.log` e `validation_hydrology_012.log`. SHA-256 de 61 arquivos originais do snapshot e 49 da hidrografia idênticos à 01.1; log `preservation_012.log`.
- `python -m py_compile` dos geradores PASS. Novos scripts Godot não compilados/executados aqui: Godot indisponível. `VALIDAR_VEGETACAO.bat` verifica instâncias, materiais, raycast sob uma raiz por ilha, trocas e descarte, sem validar shader gráfico Forward+. Física 16 ilhas, renderização, FPS e VRAM aguardam execução local. O histórico 164 FPS/15 de 16 não é benchmark da 01.2.

# Testes reais — Fase 01.1
- Execução relatada pelo usuário na versão anterior: 164 FPS durante carregamento, 15 de 16 pousos físicos PASS, vulcânica não estabilizou (código 1). Correção anterior incorporada, não reexecutada aqui.
- Executado `python tests/validate_refinement.py`: 70.494 triângulos de água/lava apoiados pelo triângulo exato do terreno no LOD/proxy; profundidade medida 0,0154 a 19,9351 m; 216 triângulos de cachoeira (somados os LODs/proxies), quatro saídas; 107 chunks com água em cada LOD; 15 proxies. 15 níveis abaixo da cota de escape, 12 perfis centrais descendentes, 17 texturas RGB 512×512, 16 perfis válidos. Regeneração hidrológica independente idêntica. Logs em `validation_refinement.log`.
- Executado `python tests/validate_data.py`: geografia original, 16 ilhas, 2252 chunks, quatro LODs, 20 biomas, determinismo, volume e integridade aprovados. `validation_geometry_011.log`. Comparação com a versão original: 61 arquivos do snapshot v001 idênticos por SHA-256.
- Não executados: Godot 4.8, compilação real de shaders/GDScript, FPS/VRAM, física e streaming da revisão. Incluídos `VALIDAR_MUNDO.bat` e `VALIDAR_REFINAMENTO.bat` (teste de materiais, LOD e raycasts sob água). Não há capturas reais do Godot nesta entrega.

## Registro histórico anterior
# Testes reais
Executado Python localmente: `python tests/validate_data.py`. Resultado completo em `validation.log`.
- 16 ilhas, 20 IDs de bioma; dimensões horizontais das grades correspondem às solicitadas (terra seca marítima ocupa uma fração do envelope por causa das costas).
- 2252 chunks, 4 LODs, bordas idênticas; cobertura de 100% do domínio da célula. Todas as superfícies de todos os chunks em todos os LODs verificadas sem triângulos degenerados.
- 10 massas marítimas conectadas; 6 celestes com topo/base coincidentes no contorno e espessura positiva no interior. Não há interseção horizontal dos envelopes; não é prova de solidez no motor físico.
- 31 elementos hídricos; perfis longitudinais dos rios monotônicos. Não é simulação hidráulica nem prova de navegabilidade física.
- Regeração independente reproduziu integralmente todas as posições e bases. Pico 3500 m.
- Godot indisponível no ambiente; scripts de Godot, renderização, física, FPS, memória/VRAM, controles, visibilidade e streaming ainda não executados. Teste headless incluído. Nenhuma captura de tela real foi produzida.

## Atualização 01.6 — Nômade
01.6: testes offline executados: 57 malhas, 28 mapas RGBA, 6 chunks × 4 LODs, 4.833 âncoras, 51.816 vértices de pontas de raízes, 20.085 amostras de suporte, 293 hashes protegidos, 10 pontos e determinismo dos 57 modelos. Log: validation_nomade_016.log. VALIDAR_NOMADE.bat preparado mas não executado; nenhum resultado de FPS, raycast, shader ou isolamento gráfico/runtime confirmado.


## Complemento 01.6 — ambientCG
Complemento 01.6: 11 testes Python com fixtures sintéticas, todos PASS. API real falhou por DNS. Nenhuma validação gráfica realizada. Relatório: docs/validation_ambientcg.log.


## Entrega completa — ambientCG local
Três ZIPs do usuário integrados em 1K, perfil parcial ativo; restantes materiais 01.6 preservados. Veja `docs/NOMADE_AMBIENTCG_LOCAL.md` (ou `NOMADE_AMBIENTCG_LOCAL.md` dentro de docs). Esta atualização sucede as notas anteriores de ausência de assets. Testes gráficos pendentes.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: 12 testes novos e 11 anteriores passaram (Python; downloads simulados exceto os três ZIPs reais locais). 177 arquivos generated/ idênticos ao ZIP anterior. DNS falhou para pine_tree_01; nenhum Blender/Godot/benchmark/captura executado. Logs validation_nomade_assets_0161.log e nomade_api_attempt_0161.log.

## 01.6.1 · Retomada · CP01, 02 e 04 · 2026-12-29 09:03

Backup ../Thais_pre_0161_local.zip verificado por CRC. 508 hashes de referência. Verificação local dos mapas e fontes passou. Download de Bermuda interrompido na resolução de caminho, em correção.

## 01.6.1 · CP03 · aquisição concluída · 2026-12-29 09:04

Verificação do importador passou para os 17 IDs, ainda sem GLBs. Blender 4.5.9 portátil conferido por SHA-256. Logs acquire_pine_tree_01.log e acquire_bermuda_retry.log.

## 01.6.1 · CP05 · processamento · 2026-12-29 09:08

13 modelos passaram no lote blender03.log. A malha aberta pine_roots excedeu a cota e foi corrigida isoladamente. blender04.log confirma o 14º modelo e a verificação do manifesto. Inspeção gráfica pendente.

## 01.6.1 · CP06 · galeria e diagnóstico · 2026-12-29 09:10

gallery.log registra 59 vistas. runtime01.log registrou solo 1024 e biblioteca ativa. A contagem por nome omitiu nós renomeados, por isso a contagem será refeita por referência de malha.

## 01.6.1 · CP07–13 · integração e LOD · 2026-12-29 09:13

Importação final desta etapa sem erros em import03.log. Em preview02.log, cinco câmeras reais 1280×720 com streaming concluído. Revisão das imagens levou a ajustes de sombreamento, raízes e cobertura. Medição formal pendente.

## 01.6.1 · CP14 · regressão e correção de captura · 2026-12-29 14:06

Logs legacy_*.log mostram física nas 16 ilhas, 43 raycasts sob água, 16 de vegetação, 120 de micrograma, 110 de tapete e zero falhas. Os avisos no tapete correspondem à injeção de malha vazia no teste. benchmark_rejected.* não é evidência de desempenho.

## 01.6.1 · CP14 · validação Forward+ · 2026-12-29 14:07

runtime_final.log passou sem erros. 381 testes de contato, 24 combinações de chunk e LOD, quatro reservas, controles em 15 ilhas, F8, copas e retorno à base. Foram 787.547 triângulos nas árvores ativas do ensaio médio, com limite local de 880.000.

## 01.6.1 · CP14 · integridade e imagens · 2026-12-29 14:10

25 testes passaram em unit_final.log. integrity.log verificou os 56 GLBs e 391 arquivos preservados, incluindo os 177 arquivos gerados. evidence.log verificou câmera, luz, filas e resolução. Digests em images.sha256.

## 01.6.1 · CP15 · desempenho e comparação · 2026-12-29 14:16

benchmark.log e benchmark.jsonl passaram no verificador de matriz, duração, câmera, luz, resolução e filas em Forward+ 1080p. Pico residente de 1.055,6 MiB no Windows. comparador.log confirmou os 42 caminhos e controles via DOM simulado.

## 01.6.1 · CP16 · entrega local · 2026-12-29 14:19

A cópia sem .godot importou e passou em Forward+ com os 14 modelos, 381 contatos e controles nas 15 ilhas. Um teste isolado de hash divergente desativou o banco 3D e manteve o PBR e os modelos 01.6. Manifesto da cópia restaurado. Logs clean_import.log, clean_runtime.log e fallback.log. Links internos e contagens do inventário conferidos.

Conferência após o fechamento do ZIP em docs/01_6_1/package.log. Os 1.217 arquivos passaram por CRC e comparação SHA-256 com a origem. Tamanho de 2.044.658.811 bytes. SHA-256 do pacote 47447817017c75429eb436cd46afff66b9da70265a48b25888693c0ccfa6aaff.

## 01.7 · CP01 · auditoria e processamento · 2026-12-29 22:13

docs/01_7/inventory.json registra 1.366.454.012 bytes, dependências, CRC, SHA-256, materiais e variantes. blender01.log confirma os quatro LODs. Teste gráfico pendente. Git não rastreava os ZIPs. Nenhuma aquisição externa.

## 01.7 · CP02 · terreno e biblioteca · 2026-12-29 22:19

before.log e before.jsonl registram câmeras e FPS da referência. bake01.log inclui a contagem de 163 árvores de 18 a 28 m. import01.log e import02.log registram a importação dos recursos. Ainda falta a avaliação visual da variante.

## 01.7 · CP03 · integração e inspeção gráfica · 2026-12-29 22:23

runtime01.log registrou 17.004 contatos, 1.346 amostras adicionais de grama, consultas físicas nas 1.271 árvores e 1.573 pedras e varredura real do personagem contra o tronco. 15 ilhas de controle e 24 combinações de terreno. Zero falhas. preview02.log tem sete vistas gráficas após os ajustes.

## 01.7 · CP04 · revisão de LOD e validação · 2026-12-29 22:55

Importação limpa e sessão gráfica sem cache passaram. Falha provocada no hash em cópia isolada desativou a extensão e preservou a biblioteca 01.6.1. Mantidos os 177 arquivos de generated e project.godot. A física testou as 17.004 âncoras de objetos, 1.288 raízes de grama e todas as 2.844 colisões da extensão. A verificação offline conferiu os 896.825 tufos. 14 pares de vistas e 119 vistas de galeria confirmados.

## 01.7 · CP05 · carregamento em movimento · 2026-12-29 23:01

Na segunda passagem com 01.7, p99 de 16,78 ms, média de 137,7 FPS e máximo de 19,50 ms. O primeiro p99 foi de 33,76 ms. Uma amostra por configuração. Registros em docs/01_7/route_pre.jsonl e route.jsonl, com filas drenadas ao final.

## 01.7 · CP06 · entrega local e evidências · 2026-12-29 23:04

Godot 4.8 Forward+ sem falhas nas duas bibliotecas após o ajuste. Passaram 25 testes unitários, seis suítes headless, 15 controles de isolamento, 24 combinações de terreno e o teste Node do painel. Em 1080p médio, 135,0 a 260,0 FPS em quatro câmeras e 137,7 FPS no percurso de 14,7 s. A média caiu de 17,7% a 29,1% nas vistas estáticas e de 228,5 para 137,7 FPS em voo. Registros em docs/01_7/validation.txt, route.jsonl, before.jsonl e reborn.jsonl.

## 01.7A · CP01 · Inventário · 2026-12-30 09:06

audit.log registra dependências, 10 GLBs com CC BY 4.0 e 15 ZIPs. Contados 4.635.119 pontos no carvalho de 200 anos, sem faces. Validação offline.

## 01.7A · CP02 · Separação e processamento · 2026-12-30 09:08

stage.log e stage_ph.log registram a separação e a correção da opacidade de 16 bits. Blender 4.5.9 processou em segundo plano 999.926 faces de old_oak e 314.615 faces recortadas da base com cavidade, conforme decimate.log e decimate_ph.log.

## 01.7A · CP03 · Biblioteca e níveis de detalhe · 2026-12-30 09:11

library.log registra 62 mapas referenciados. portraits.log registrou 69 retratos no Forward+. A inspeção visual inclui o atlas de cada silhueta.

## 01.7A · CP04 · Reconstrução · 2026-12-30 09:11

Primeiro nível com 69.945 e 72.308 triângulos nos dois enxertos. O recorte e a silhueta passaram pela inspeção de atlas. Verificação em jogo pendente.

## 01.7A · CP05 · Raízes · 2026-12-30 09:14

roots.log confirma 13.672.762 bytes, 18.900 folhas e 6.321 segmentos físicos candidatos. A validação de contato no motor fica no CP13.

## 01.7A · CP06 · Centenárias · 2026-12-30 09:14

distribution.log confirma 122/122 no grupo superior e 295/295 no grupo adulto. Conferência offline.

## 01.7A · CP07 · Marcos · 2026-12-30 09:14

Posições individuais registradas sob landmarks. Os cinco locais passaram pelas máscaras de água, marcadores e espaço.

## 01.7A · CP08 · Árvore Ancestral do Nômade · 2026-12-30 09:14

Altura de referência 56 m, diâmetro estimado 9,13 m. Alcance máximo de raiz de 14,90 m na base offline.

## 01.7A · CP09 · Distribuição · 2026-12-30 09:14

distribution.log registra a seleção das 65 variantes aprovadas. Validação de exclusões e desempenho pendente.

## 01.7A · CP10 · Colisões · 2026-12-30 14:14

Godot Forward+ physics.log, zero falhas. Contato lateral na Ancestral e 24/24 passos com contato na raiz, 0,629 m. Os quatro perfis conservaram 1.869 formas ativas no ponto de prova. isolation.log validou 15 controles e 24 combinações de terreno.

## 01.7A · CP11 · Flores e frutas · 2026-12-30 14:18

offline2.log verifica coordenadas, unicidade e correspondência com a malha. physics3.log verificou no Godot as 4.862 transformações e 306 instâncias na vista do pomar.

## 01.7A · CP12 · Otimização · 2026-12-30 14:18

Rota de desenvolvimento em Forward+ médio 1080p. A divisão das colisões reduziu o pico observado de 42,53 para 23,78 ms e o p99 de 29,67 para 19,30 ms entre route.log e route2.log. Séries finais registradas separadamente.

## 01.7A · CP13 · Testes e capturas · 2026-12-30 14:21

Godot 4.8 Forward+ na RTX 4050 Laptop. Percurso com 122,68 FPS, p95 16,18 ms, p99 20,02 ms e pico de 26,54 ms. 15 ilhas de controle. 199 hashes de generated e 330 arquivos Reborn preservados. validation.txt contém os logs consolidados.

## 01.7A · CP14 · Documentação e entrega local · 2026-12-30 23:49

Retomada após CP13. Nova conferência dos 25 originais e 529 arquivos protegidos, 102 PNGs e links do guia. Teste da navegação do comparador por script em Node com DOM simulado. Os 101 brutos de novos_assets estão ignorados pelo Git. Nenhuma alteração nas demais ilhas.

## 01.8 · CP01 · Diagnóstico · 2026-12-31 00:12

Godot 4.8 Forward+ em 1080p. 16 vistas e painel antes da intervenção. Cinco médias entre 98,49 e 284,43 FPS. Editor com 16 ilhas e 43 entradas.

## 01.8 · CP02 · Solo e rochas · 2026-12-31 00:15

fields.log registrou 2.727 árvores, 1.843 pedras e 7.725 pontos de chão. cp02.log registrou solo e pedra no Forward+. Revisão suavizou a cor do solo e as fraturas.

## 01.8 · CP03 · Vegetação · 2026-12-31 00:16

Ecologia em Godot headless verificou adição, movimento, remoção, exclusão de uma árvore da base e restauração idêntica. A adição afetou 1.152 de 300.000 amostras. Forward+ cp03 registrou 75,93 FPS sob o pinheiro e 83,89 dentro da mata, antes da atmosfera.

## 01.8 · CP04 · Lago · 2026-12-31 00:18

Forward+ cp04 mediu 97,90 FPS na vista do reflexo em Alto antes da atmosfera. O espelho de 576 × 324 registrou a vegetação oposta em mirror.png. Registro sem recursão.

## 01.8 · CP05 · Atmosfera e luz · 2026-12-31 00:19

cp05.log registrou quatro vistas, incluindo manhã e noite. Interior da floresta em Alto a 60,91 FPS antes das partículas. Os feixes dependem do alinhamento das copas com o sol.

## 01.8 · CP06 · Partículas e pós-processamento · 2026-12-31 04:49

cp06.log e cp06.jsonl registraram quatro vistas em Alto, 73 partículas orçadas na fogueira, 71 na margem à noite e 80,01 FPS de média no teste do reflexo. Iniciada exploração prolongada no Médio.

## 01.8 · CP07 · Editor e persistência · 2026-12-31 04:57

editor_after.log confirmou 65 modelos × 4 níveis, pintura, proteção, histórico, persistência em user:// e isolamento. runtime.log comprovou remoção de 403 segmentos na amostra, reversão, colisão manual, F12, cinco perfis e restauração ao visitar as 15 ilhas de controle. Captura 16 em Forward+.

## 01.8 · CP08 · Otimização, validação e entrega local · 2026-12-31 10:25

VALIDAR_GRAFICOS_NOMADE.bat --verify-only passou com 737 hashes protegidos, 60 PNGs em 1080p, 17 pares, cinco perfis e duas explorações de 900 segundos. Médio com limite de 60 FPS registrou 8.891 passos. Alto com limite de 45 registrou 8.895 passos, 135 respingos e 2.248 atualizações do espelho. A primeira execução em Alto a 60 FPS perdeu o dispositivo Vulkan, sem causa determinada. Não há validação de 15 minutos a 60 FPS no Alto.
