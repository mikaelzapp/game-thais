# Estado local · 01.6.1

Integração e validação técnica da biblioteca concluídas no Nômade. [Checkpoints completos](NOMADE_01_6_1_PROGRESS.md) · [Evidências](TEST_RESULTS.md) · [Medições](NOMADE_ASSET_BENCHMARK.md).

---

## Histórico de desenvolvimento

# Checkpoint 01.5.1
Base 01.5 intacta nos dados. Log do usuário: surface_get_array_index_len(0), surfaces.size()=0 em world.gd:189. Refino refeito a partir de arrays CPU; validação de índices e canais; fallback à base com colisão preservada; contagem de superfícies segura. Nova densidade 900/225/56,25 candidatos/m² e altura 1,8–4,5 cm. Offline: 2.252 chunks, 74.414 raízes em 11 células, 277 arquivos protegidos idênticos. Falta execução Godot. Próximo: abrir F5, verificar terreno com O ligado/desligado e executar VALIDAR_TAPETE/VALIDAR_MUNDO.

# Estado 01.5
Código e dados adicionais preparados sobre 01.4, sem regenerar v001. Nova grama-tapete com 11 ilhas elegíveis, lâminas 2,2–6 cm, três grades, controles J/K/L, O e U. Tufos anteriores reduzidos e mantidos separadamente. Triangulação visual exata das faces de LOD0/1, base física original; rocha próxima 84→336 faces realmente remodeladas. Auditoria Python aprovada em todos os 2252 chunks e 45.360 raízes de referência; 275 arquivos protegidos originais idênticos. Fase não concluída: falta compilação, renderização, teste físico e benchmark real do usuário. Próximo passo: abrir F5 e testar T → Planícies → F2, L/O, U; executar VALIDAR_TAPETE.bat e VALIDAR_MUNDO.bat. Nenhum push.

# Checkpoint 01.4 — Micrograma
Base 01.3 preservada. Nova camada de tufos e flores com três LODs de vegetação pequena, independente dos quatro LODs de terreno; índice compacto e filtros offline, amostragem local por triângulo, pincéis J/K e G, HUD. 181.007 setores, 1.396.509 triângulos candidatos, 5.390.432 pontos aceitos no teste Python e seis zonas de reforço. 236 arquivos protegidos idênticos; testes geométricos anteriores reexecutados. Ajustados carregadores PNG apontados no log do usuário. Próxima operação exata: importar a versão 01.4, F5, caminhar fora da reserva, comparar G e V, experimentar J/K, executar VALIDAR_MICROGRAMA e VALIDAR_MUNDO; coletar log e screenshots. Godot não disponível neste ambiente.

# Checkpoint 01.3 — Ambientação
Base 01.2 preservada; 4 presets artísticos, céu com textura de densidade original determinística, névoa por distância, 18 planos de névoa celeste, água com efeito de profundidade visual, nova escala e mistura de materiais, sombreamento de vegetação, HUD recolhido e modo foto. Alterações restritas à apresentação, configuração e testes. 176 arquivos protegidos idênticos ao ZIP 01.2. Validação Python passou; Godot não disponível. Próxima operação: abrir a versão 01.3 separadamente, F5, testar P/B/H, olhar de perto água e solo, rodar VALIDAR_AMBIENTACAO e validadores anteriores. Registrar capturas reais e logs. Nenhum novo bake necessário.

# Checkpoint atual — Fase 01.2
Preservado snapshot v001, hidrografia e correção vulcânica da 01.1. Implementados 14 conjuntos de albedo/normal/roughness, shader refinado, 18 modelos de vegetação/detalhe e 8 simplificados; sidecar determinístico de 1,169,949 registros distribuídos entre os LOD0/1/2 ([1016440, 119626, 33883]). Fila decorativa separada, cotas de instâncias e triângulos, controle V e HUD. Testes numéricos de raízes, água, geometria e reprodução passaram. 61 arquivos de snapshot, 49 arquivos hidrológicos, ponteiro e topologia idênticos ao pacote 01.1. Godot não disponível no ambiente; não foi possível provar renderização, FPS ou física nesta revisão. O próximo passo exato é abrir a versão nova com F5, inspecionar Nômade/Planícies/Ancestral a pé, comparar V ligado/desligado e executar VALIDAR_MUNDO, VALIDAR_REFINAMENTO, VALIDAR_VEGETACAO. Não regenerar terrenos.

# Estado — checkpoint Fase 01.1
Versão de 16 ilhas / 24 km preservada. Usuário relatou inicialização no Godot 4.8 Forward+, 164 FPS durante carregamento, 15/16 pontos físicos aprovados. Falha vulcânica por corpo não estabilizado; correção de pouso incorporada, ainda não confirmada nesta revisão.
Feitos nesta sessão: 17 texturas, shaders e perfis de 16 ilhas, recorte hídrico dos 4 LODs, sidecar de v001, testes offline de suporte e reprodutibilidade, testes headless preparados. A macrogeografia, o streaming, a topologia LOD e as colisões de solo permanecem como antes; apenas novos nós visuais de água acompanham os chunks.
Próxima operação exata: abrir a Fase 01.1 em uma pasta nova, F5, observar lagos/rochas, fechar, executar VALIDAR_MUNDO.bat e VALIDAR_REFINAMENTO.bat, arquivar logs e capturas reais. Não regenerar o mundo.

## Checkpoint histórico v001
# Estado — checkpoint v001
Geografia v2 independente, 16 ilhas nomeadas, 24km por lado, 20 biomas configurados, dados determinísticos gerados e testados. 2252 chunks em 4 LODs previstos; bases celestes verificadas matematicamente. Hidrografia, materiais, vegetação e marcadores preliminares; scripts de câmera e streaming disponíveis, ainda sem prova de execução no Godot.
Última etapa comprovada: validação offline integral das grades e topologias. Próximo passo exato: abrir projeto novo em Godot 4.8, F5, salvar log da inicialização e executar VALIDAR_MUNDO.bat. Corrigir erros reais antes de ampliar geografia. Não sobrescrever o projeto de 168 ilhas.

## Atualização 01.6 — Nômade
01.6 implementada em cópia de 01.5.1: auditoria, geração de assets, integração condicional, A/B, perfis e inspeção. Validação offline em docs/validation_nomade_016.log. Compilação, GPU, capturas e isolamento runtime ainda não executados. Não considerar fase visualmente aprovada.


## Complemento 01.6 — ambientCG
Complemento 01.6: código e perfil adicionados, 11 testes sintéticos Python aprovados. API e downloads reais bloqueados por DNS; execução Godot pendente.


## Entrega completa — ambientCG local
Três ZIPs do usuário integrados em 1K, perfil parcial ativo; restantes materiais 01.6 preservados. Veja `docs/NOMADE_AMBIENTCG_LOCAL.md` (ou `NOMADE_AMBIENTCG_LOCAL.md` dentro de docs). Esta atualização sucede as notas anteriores de ausência de assets. Testes gráficos pendentes.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: checkpoints 1,2,4 concluídos; implementação preparatória 3,5–13; DNS, Blender e Godot indisponíveis. 14–15 pendentes. Entrega parcial documentada.

## 01.6.1 · Retomada · CP01, 02 e 04 · 2026-12-29 09:03

Recuperados scripts, shader, três materiais em cinco slots e 12 fontes locais com recibo. O estado efetivo na pasta ativa era 01.6.

## 01.6.1 · CP03 · aquisição concluída · 2026-12-29 09:04

Obtidos pine_tree_01 2K e grass_bermuda_01 1K do Poly Haven. As 12 fontes locais foram mantidas.

## 01.6.1 · CP05 · processamento · 2026-12-29 09:08

Blender 4.5.9 em segundo plano produziu 56 GLBs, quatro níveis por modelo. Materiais PBR compartilham os PNGs dos LODs.

## 01.6.1 · CP06 · galeria e diagnóstico · 2026-12-29 09:10

Executadas as 59 vistas da galeria em Vulkan Forward+ na RTX 4050. O primeiro teste da ilha não esperava o streaming. As imagens vista_*.png desse ensaio serão substituídas por pares sincronizados.

## 01.6.1 · CP07–13 · integração e LOD · 2026-12-29 09:13

Solo com transição contínua, sombra na base dos troncos e PBR conferido. Distribuição com Bermuda, dois capins, coníferas, flores, musgo, raízes, tocos, arbustos e samambaias. F8 alterna a biblioteca e Shift+C controla também as copas externas.

## 01.6.1 · CP14 · regressão e correção de captura · 2026-12-29 14:06

Seis validadores legados passaram no Godot headless. A primeira série de benchmark foi descartada porque recebeu entrada da câmera e o Windows limitou a altura da janela.

## 01.6.1 · CP14 · validação Forward+ · 2026-12-29 14:07

Os 14 modelos oficiais foram instanciados em teste real com todos os chunks do Nômade em LOD0. A contagem agora identifica as malhas por referência.

## 01.6.1 · CP14 · integridade e imagens · 2026-12-29 14:10

Concluídas 42 capturas a 1920×1080 em 14 posições, cada uma nos modos 01.5.1, biblioteca 01.6 com PBR e 01.6.1. Galeria definitiva com 59 vistas. A caminhada executou 20 passos físicos.

## 01.6.1 · CP15 · desempenho e comparação · 2026-12-29 14:16

Concluídas 33 medições de 10 s em quatro vistas, totalizando 42.084 quadros. Medianas em qualidade média de 111,4 FPS nas coníferas, 152,8 na clareira, 119,6 no lago e 175,3 no panorama. A meta de 60 FPS foi superada nessas vistas.

## 01.6.1 · CP16 · entrega local · 2026-12-29 14:19

Integração técnica concluída para os 17 IDs autorizados do Nômade. O projeto editável abre no Godot 4.8 com os materiais, 14 modelos e quatro LODs por modelo. Comparador local, créditos, relatórios e guia de reprodução atualizados.

## 01.7 · CP01 · auditoria e processamento · 2026-12-29 22:13

Inspecionados todos os 11 ZIPs antes de extrair. Selecionados dez IDs locais, três materiais PBR e sete conjuntos de modelos. Os 17 anteriores continuam na lista original. O Blender 4.5.9 em segundo plano produziu 29 variantes com 116 malhas e 33 mapas compartilhados.

## 01.7 · CP02 · terreno e biblioteca · 2026-12-29 22:19

Capturadas as 14 câmeras da referência 01.6.1 e quatro intervalos de cinco segundos em 1080p. Distribuição nova gerada em arquivos separados, com 896.900 candidatos de grama em 1.098 células, 1.271 árvores, 1.670 rochas e 13.892 plantas menores.

## 01.7 · CP03 · integração e inspeção gráfica · 2026-12-29 22:23

Reborn ligado em Forward+ somente no Nômade. A troca F9 volta à biblioteca 01.6.1. Cobertura por células, copas e arbustos, rochas com PBR, água local com profundidade e colisões dos troncos e pedras grandes em camada física separada.

## 01.7 · CP04 · revisão de LOD e validação · 2026-12-29 22:55

Revisada a galeria das 29 variantes. As mudas de pinheiro agora usam o atlas de agulhas do pinheiro adulto. Folhas e caules dos arbustos têm simplificação independente. Hastes com sementes, pontas triangulares e distâncias revisadas reduziram a geometria do prado na vista 09 de 2.636.408 para 1.817.194 triângulos.

## 01.7 · CP05 · carregamento em movimento · 2026-12-29 23:01

Teste de voo entre a margem, o bosque e a grama. O primeiro percurso de 14,7 s registrou 26 quadros acima de 33,33 ms na 01.7. O perfil local apontou cerca de 7 ms em cada uma das duas camadas anteriores de grama durante uma atualização.

## 01.7 · CP06 · entrega local e evidências · 2026-12-29 23:04

Integração 01.7 ativa exclusivamente no Nômade. Conferidos 14 pares finais em 1080p, 116 vistas de modelos e três de materiais. O comparador offline abre pela margem do lago. Guia em [NOMADE_01_7.md](NOMADE_01_7.md).

## 01.7A · CP01 · Inventário · 2026-12-30 09:06

Base local efetiva CP06 01.7, 1.271 árvores, quatro IDs arbóreos. Auditados 25 arquivos de 4.227.521.927 bytes. As 14 fotos em docs/screenshots/01_7/reborn e os JSONL em docs/01_7 são as referências reais.

## 01.7A · CP02 · Separação e processamento · 2026-12-30 09:08

Separados os exemplares de cada pacote pelas hierarquias de nós. Identificados 17 carvalhos, nove abetos, cinco bétulas e três exemplares Mighty Oak. O pacote misto tem macieira, cerejeira, ameixeira e framboeseira com frutos nos atlas.

## 01.7A · CP03 · Biblioteca e níveis de detalhe · 2026-12-30 09:11

Construída biblioteca candidata de 69 modelos com três malhas alternativas e quarto nível por retrato do motor.

## 01.7A · CP04 · Reconstrução · 2026-12-30 09:11

Tronco antigo e bifurcação com cavidade receberam enxertos de carvalhos compatíveis. Ramos retorcidos e folhagem adicional receberam grupos de folhas orientados sobre a geometria original.

## 01.7A · CP05 · Raízes · 2026-12-30 09:14

6.430 trajetórias conectadas em 873 árvores, incluindo dez sobre rochas. Malha de raízes e folhas secas dividida em 153 setores.

## 01.7A · CP06 · Centenárias · 2026-12-30 09:14

Plantados 122 carvalhos de grande porte por estágio, com exemplares adicionais de referência.

## 01.7A · CP07 · Marcos · 2026-12-30 09:14

Três árvores monumentais com 56, 52 e 50,5 m, mais duas silhuetas especiais de 44 e 34 m.

## 01.7A · CP08 · Árvore Ancestral do Nômade · 2026-12-30 09:14

Posicionada na encosta em (-86,5, 36,0, -73,5) com copa reforçada, raízes, musgo e flores.

## 01.7A · CP09 · Distribuição · 2026-12-30 09:14

2.798 árvores individuais após expansão, 2,20 vezes a referência. 1.527 árvores, 315 arbustos e 62 troncos caídos adicionais.

## 01.7A · CP10 · Colisões · 2026-12-30 14:14

Ajuste local de perfis Y para 1.456 árvores e 62 troncos caídos. 5.692 cápsulas de madeira e 6.274 de raízes distribuídas por 345 células. Cavidade apenas visual.

## 01.7A · CP11 · Flores e frutas · 2026-12-30 14:18

6.984 flores em manchas e 3.448 outros detalhes. 714 maçãs, 748 cerejas, 748 ameixas e 2.652 framboesas com identificadores persistentes no conjunto gravado.

## 01.7A · CP12 · Otimização · 2026-12-30 14:18

Após revisão das linhas de visão, a população final é de 2.727 árvores, 2,15 vezes a base. Quatro níveis visuais, leitura por intervalo e páginas de 32 formas físicas.

## 01.7A · CP13 · Testes e capturas · 2026-12-30 14:21

102 PNGs reais conferidos em 1920 × 1080. 15 pares com câmera e luz idênticas, 65 modelos da galeria, três LODs adicionais e quatro sobreposições físicas.

## 01.7A · CP14 · Documentação e entrega local · 2026-12-30 23:49

Guia de operação, galeria navegável, comparador offline, licença por arquivo, registros de testes e medição consolidados. Os 14 checkpoints da 01.7A estão registrados.

## 01.8 · CP01 · Diagnóstico · 2026-12-31 00:12

Base 2741aca, FOREST CP14 e Thais World Editor ativo. 101 originais inventariados e 737 arquivos de referência.

## 01.8 · CP02 · Solo e rochas · 2026-12-31 00:15

Campos de copas, coníferas e pedras, umidade, insolação, declive e exclusões locais. POM próximo e deslocamento de pedras por FBM com limite de 5,3 cm.

## 01.8 · CP03 · Vegetação · 2026-12-31 00:16

Grama com exclusão de solo morto, margens, pedras e reservas. Ajustes de vento, transmissão, sombra e oclusão por copa. Histerese dos LODs da expansão e detalhes de chão em lotes de 16 m.

## 01.8 · CP04 · Lago · 2026-12-31 00:18

Água local com refração limitada por profundidade, absorção por canal, dispersão aproximada, duas ondas, espuma, cáusticas e câmera planar espelhada.

## 01.8 · CP05 · Atmosfera e luz · 2026-12-31 00:19

Cinco horários e climas locais, cascatas, sombras de contato por SSAO, SSIL em Ultra e Cinemático, ambiente de câmera e seis volumes de névoa com ruído animado.

## 01.8 · CP06 · Partículas e pós-processamento · 2026-12-31 04:49

Nove emissores GPU reutilizáveis, fogueira de referência na reserva sem colisão, interação de margem, vagalumes, folhas, insetos e poeira. Iluminação HDR interna, Filmic e glow por limiar.

## 01.8 · CP07 · Editor e persistência · 2026-12-31 04:57

O painel usa os mapas e materiais do Nômade, biblioteca de 108 modelos com miniatura, busca e filtros, cinco perfis, LOD manual e automático, pintura contínua e proteção por região. A camada opcional nomade018 mantém o esquema 1 e as posições manuais.

## 01.8 · CP08 · Otimização, validação e entrega local · 2026-12-31 10:25

01.8 integrada na cena de inspeção do Nômade v001. Cinco perfis medidos, controle local por F12, Y e P, editor com edição regional, comparador HTML e 17 pares de capturas reais. O jogo inicia em Médio quando não há preferência salva.
