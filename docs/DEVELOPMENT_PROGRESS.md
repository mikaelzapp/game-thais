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


## Atualização 01.6.1 — biblioteca oficial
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
