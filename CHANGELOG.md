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


## Atualização 01.6.1 — biblioteca oficial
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
