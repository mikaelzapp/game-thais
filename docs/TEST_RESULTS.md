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


## Atualização 01.6.1 — biblioteca oficial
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
