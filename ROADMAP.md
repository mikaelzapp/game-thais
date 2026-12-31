# Entrega local 01.6.1

A [biblioteca do Nômade](docs/NOMADE_ASSETS_01_6_1.md) passou pela integração, importação limpa, testes da ilha, capturas e medições. O [registro](docs/NOMADE_01_6_1_PROGRESS.md) documenta os checkpoints. Extensão a outras ilhas e publicação ficam fora desta entrega.

---

## Histórico de desenvolvimento

# 01.5.1 — Refinamento
Implementação e validação offline realizadas; compilação Godot, recuperação visual, física e FPS pendentes. Próxima etapa: teste local e screenshots.

# Checkpoint 01.5 — Grama-tapete
- [x] Implementação independente de lâminas curtas, grades, perfis, pincel e orçamento.
- [x] Subdivisão conservadora de terreno, rocha de detalhe, cobertura fina, HUD e coleta de benchmark.
- [x] Validação offline dos 2.252 chunks, 11 células secas, reprodutibilidade dos recursos e preservação.
- [ ] Importar/compilar no Godot 4.8, executar VALIDAR_TAPETE e validadores anteriores; inspecionar grama ao nível do solo e medir U com L/O em ambos estados.
- [ ] Se a macrogeologia precisar de novas curvas/silhuetas, planejar snapshot de raster denso e recalcular água, vegetação e colisões antes de substituir v001.

# Checkpoint 01.4 — Micrograma
- [x] Modelos 3D de grama e flores, índice por setor, perfis e filtros secos, código de streaming, pincéis locais e HUD.
- [x] Validação numérica do índice, amostras de referência, reprodução e preservação.
- [ ] Validar compilação e aparência real no Godot, física/LOD, J/K e desempenho. Ajustar densidade a partir de capturas e FPS.

# Checkpoint 01.3 — Atmosfera
Implementação de shaders, presets e controle de apresentação preparada; aguardando compilação e inspeção no Godot. Próximo passo: comparação visual Nômade/Planícies/Jardim, medir FPS com F3, testar P/B/H, executar validadores e registrar capturas reais. Não marcar fase finalizada sem evidência gráfica. Preservar macrogeografia.

# Roadmap
- [x] Geografia v2: mapa mestre, 16 perfis e 20 biomas, geração determinística offline.
- [x] Testes numéricos da topologia de 4 LODs, contornos, volumes e reprodução.
- [ ] Validação runtime Godot de cena, streaming, câmera, física e teletransporte (código entregue, não executado).
- [ ] Hidrologia e cavernas navegáveis, vegetação e clima refinados.
- [ ] Editor gráfico completo, otimização e orçamento medido.
- [ ] Futuras fases de gameplay/multiplayer após aprovação geográfica.

## Fase 01.1
- [x] Materiais procedurais e perfis de 16 ilhas; correção geométrica de hidrografia offline.
- [x] Testes numéricos dos 4 LODs e preservação de v001.
- [ ] Validar renderização e física da revisão no Godot; confirmar correção vulcânica e FPS.
- [ ] Resolver trechos secos de rios por escultura localizada em snapshot separado, se necessário; melhorar bacias rasas e efeitos de espuma.

## Fase 01.2
- [x] Texturas PBR procedurais e 18 tipos de vegetação (dados/implementação offline).
- [x] Sidecar, quotas, testes numéricos e reprodução.
- [ ] Validação gráfica no Godot, física, desempenho e ajuste de densidade.
- [ ] Cavernas e clima detalhado após aprovação.

## Atualização 01.6 — Nômade
01.6: implementação local e validação offline concluídas; aprovação visual e testes Godot pendentes. Não propagar para outras ilhas antes de medir e aprovar o Nômade.


## Complemento 01.6 — ambientCG
Complemento 01.6: importador e integração implementados, downloads reais e aprovação visual pendentes; depois avaliar modelos CC0 e custos gráficos.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1 checkpoint parcial: manifesto e PBR concluídos, aquisição de 14 modelos bloqueada por DNS; processamento, integração em runtime e qualidade gráfica pendentes de execução real.

## 01.6.1 · Retomada · CP01, 02 e 04 · 2026-12-29 09:03

Concluir os dois downloads permitidos e processar cada variante separadamente.

## 01.6.1 · CP03 · aquisição concluída · 2026-12-29 09:04

Processar os 14 modelos e testar os quatro níveis de detalhe no Godot.

## 01.6.1 · CP05 · processamento · 2026-12-29 09:08

Inspecionar a galeria e verificar a integração na ilha.

## 01.6.1 · CP06 · galeria e diagnóstico · 2026-12-29 09:10

Ajustar cobertura, materiais e capturas com streaming real.

## 01.6.1 · CP07–13 · integração e LOD · 2026-12-29 09:13

Medir em 1080p, conferir contato físico, integridade das fontes, controles e isolamento das 15 ilhas.

## 01.6.1 · CP14 · regressão e correção de captura · 2026-12-29 14:06

Conferir pares de capturas e medir novamente apenas com a câmera e a resolução corretas.

## 01.6.1 · CP14 · validação Forward+ · 2026-12-29 14:07

Completar auditoria offline, galeria após compressão e séries 1080p.

## 01.6.1 · CP14 · integridade e imagens · 2026-12-29 14:10

Terminar o protocolo de benchmark e consolidar a documentação de entrega.

## 01.6.1 · CP15 · desempenho e comparação · 2026-12-29 14:16

Verificar importação sem cache e fechar o inventário e pacote local.

## 01.6.1 · CP16 · entrega local · 2026-12-29 14:19

Entrega local em ../Projeto_Thais_01_6_1_Nomade_validado.zip com SHA-256 ao lado. Sem publicação, geração do mundo ou alteração dos snapshots. Os limites das medições e da verificação visual constam de KNOWN_ISSUES.md.

## 01.7 · CP01 · auditoria e processamento · 2026-12-29 22:13

Integrar malhas no Godot e registrar a referência gráfica de 01.6.1 antes das mudanças visuais.

## 01.7 · CP02 · terreno e biblioteca · 2026-12-29 22:19

Conectar carregamento, colisões e controles ao Nômade e testar em Forward+.

## 01.7 · CP03 · integração e inspeção gráfica · 2026-12-29 22:23

Refinar lâminas e custo da vegetação, validar os arquivos individuais e registrar as vistas finais.

## 01.7 · CP04 · revisão de LOD e validação · 2026-12-29 22:55

Concluir regressões e consolidar evidências, painel e reprodução local.

## 01.7 · CP05 · carregamento em movimento · 2026-12-29 23:01

Conferir os testes afetados, rever as 14 vistas finais e registrar a entrega local.

## 01.7 · CP06 · entrega local e evidências · 2026-12-29 23:04

Entrega local verificada. Sessões prolongadas e outras GPUs continuam fora das medições. Conferir cotas LFS e limites vigentes antes de uma eventual publicação autorizada. Nenhum push.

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
