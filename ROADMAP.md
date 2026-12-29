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


## Atualização 01.6.1 — biblioteca oficial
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
