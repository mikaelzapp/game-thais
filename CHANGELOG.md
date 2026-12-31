# 01.6.1 · Projeto Thais

A ilha do Nômade recebeu solo PBR, grama Bermuda, dois capins, três tipos de conífera e oito detalhes de vegetação, com quatro níveis por modelo. F8 permite comparar a biblioteca preservando o solo. Veja o [comparador](docs/NOMADE_COMPARAR_01_6_1.html) e os [resultados](docs/TEST_RESULTS.md).

---

## Histórico de desenvolvimento

# 01.5.1 — Densificação e recuperação de terreno
Grade 120/60/30, lâminas 1,8–4,5 cm e largura base 18 mm, vento reduzido, solo subjacente mais legível. Refino visual a partir dos arrays CPU com validação e fallback; contagem segura de superfícies. Teste de regressão de malha vazia e benchmark separado.

# 01.5 — Grama-tapete e densidade poligonal
- Camada própria de lâminas individuais de 2,2–6 cm, grade determinística de três LODs em 11 ilhas, MultiMesh com buffer, streaming incremental, filtros secos e reservas; J/K e arquivo de pintura separado, seis reforços autorais existentes reutilizados. Tufos antigos reduzidos, G permanece.
- Subdivisão coplanar visual 3× LOD0 e 2× LOD1, inclusive base das ilhas celestes; LOD2/3 e formas físicas originais intactos. O alterna. A subdivisão não cria novas altitudes; superfícies conservadas por compatibilidade com a água. Rocha decorativa próxima com 336 faces em vez de 84 e novos vértices curvos; antiga mantida à distância. Textura de microcobertura repetível.
- U registra benchmark real de 10 segundos; novo teste headless e relatório offline. 2.252 chunks, 45.360 raízes de referência em 11 células e 275 arquivos protegidos verificados. Godot, shaders e desempenho ainda pendentes. Nenhum push.

# 01.4 — Micrograma tridimensional
- Camada MultiMesh independente, três LODs de lâminas, flores discretas, vento, densidade de 9/2/.45 tufos por m² antes de fatores locais, orçamento e carregamento por setores.
- Índice LOD0 determinístico de 181.007 setores em 12 ilhas, exclusões de água, inclinação, altitude e reservas; seis reforços iniciais e pincéis J/K persistidos localmente.
- G alterna micrograma, V alterna toda a vegetação; HUD separado e microvariação do solo. ResourceLoader substitui carregamento bruto de PNG; validadores importam recursos primeiro.
- 236 arquivos protegidos 01.3 idênticos; dados e topologia preservados. Validação offline PASS; execução, shader, física e FPS Godot pendentes. Nenhum push.

# 01.3 — Direção artística e atmosfera
- Quatro presets de luz, nuvens de céu, neblina e iluminação ambiente; mapeamento tonal Filmic e SSAO configurável por qualidade.
- Água visual com profundidade de cena, ondulação normal, espuma costeira, fresnel e cachoeiras; ajustes de materiais e luz na vegetação.
- 18 planos de névoa celeste opcionais (três por ilha), sem colisões; modo fotografia H, alternância P/B, HUD recolhido.
- Dados do mundo, hidrografia, vegetação, colisão e topologia preservados (176 arquivos verificados por SHA-256). Teste offline PASS, Godot pendente. Não houve push.

# Changelog
## Fase 01.2 — PBR e vegetação procedural
- 14 conjuntos de texturas com albedo, normal, roughness e NR; mistura de materiais e quebra de repetição.
- 18 tipos decorativos, 8 modelos simplificados, sidecar de vegetação determinístico, MultiMesh, vento, limites e HUD/V.
- Testes offline e integração Godot preparada; sem alterar snapshot/hidrografia.

## Fase 01.1 — materiais e hidrografia refinada
- Preservado v001 (61 arquivos byte a byte), 16 ilhas, 2252 chunks e 4 LODs; incorporada a correção anterior do pouso vulcânico e diagnóstico físico.
- 17 texturas procedurais 512×512 originais, shaders de terreno/água/lava, 16 perfis configuráveis; máscaras por altitude, inclinação, umidade estimada e margem hídrica.
- 15 níveis de lagos/lava recalculados, 12 perfis de rio descendentes, 4 cachoeiras conectadas à borda; água recortada por triângulo por LOD, sidecar hidrológico v001.
- Testes offline aprovados; execução Godot da revisão pendente. Nenhum push.

## v001 geografia 2.0
Nova versão independente de 24km × 24km, 16 ilhas principais, 20 perfis de biomas, 2252 chunks, mapas e heightmaps, volumes celestes, hidrografia preliminar, controle físico e voo em GDScript, testes offline aprovados; teste runtime pendente. Mantida a topologia de bordas do projeto existente. Nenhuma modificação ao projeto original ou publicação GitHub.

## 01.6 — Ilha do Nômade
- 13 materiais exclusivos, PBR empacotado, máscara ecológica, shader de terreno, gramíneas e vegetação local.
- 4 pinheiros, 4 carvalhos, 8 gramíneas, rochas e detalhes; LOD e limites específicos.
- Comparação A/B, controles locais, pontos de inspeção, captura e benchmark.
- 293 arquivos protegidos idênticos; execução gráfica ainda pendente. Sem regeneração, mudanças de geografia ou push.


## Complemento 01.6 — ambientCG
Complemento ambientCG: perfil exclusivo do Nômade com 14 slots, cache ZIP e PBR, integração com fallback, mapeamento de casca e rochas, testes Python e validação gráfica preparada. Nenhum asset externo baixado nesta entrega.


## Entrega completa — ambientCG local
Três ZIPs do usuário integrados em 1K, perfil parcial ativo; restantes materiais 01.6 preservados. Veja `docs/NOMADE_AMBIENTCG_LOCAL.md` (ou `NOMADE_AMBIENTCG_LOCAL.md` dentro de docs). Esta atualização sucede as notas anteriores de ausência de assets. Testes gráficos pendentes.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: whitelist de 17 assets, remapeamento de Ground078/Ground110/Grass004 para 5 slots, importador Poly Haven, processamento Blender, galeria, shader de folhagem, integração condicional MultiMesh, comparação F8, validadores e documentação. Sem modelos baixados ou aprovação gráfica.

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

Integração 01.7 ativa exclusivamente no Nômade. Conferidos 14 pares finais em 1080p, 116 vistas de modelos e três de materiais. O comparador offline abre pela margem do lago. Guia em [NOMADE_01_7.md](docs/NOMADE_01_7.md).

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
