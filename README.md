# Projeto Thais · Floresta ancestral 01.7A

Abra **INICIAR.bat** com o Godot 4.8 e pressione **F5**. Use **F10** para visitar os 15 pontos, **F11** para comparar com a ilha 01.7 e **F2** para caminhar perto do chão. A expansão local reúne 2.727 árvores e três marcos acima de 50 m. **GALERIA_FLORESTA_NOMADE.bat** abre as 65 variantes em escala real. **VALIDAR_FLORESTA_NOMADE.bat** executa a validação.

[Antes e depois](docs/NOMADE_COMPARAR_01_7A.html) · [Guia](docs/NOMADE_01_7A.md) · [Desempenho](docs/NOMADE_BENCHMARK_01_7A.md) · [Resultados](docs/01_7a/validation.txt) · [Créditos](docs/THIRD_PARTY_ASSETS.md) · [Checkpoints](docs/NOMADE_01_7A_PROGRESS.md)

---

# Projeto Thais · Nômade Reborn 01.7

Abra **INICIAR.bat**, selecione o Godot 4.8 local e pressione **F5**. Use **I** para percorrer a ilha, **F2** para caminhar, **F9** para comparar com 01.6.1 e **Y** para ajustar a qualidade local. A extensão usa dez novos IDs e conserva os 17 anteriores. O Godot importa os recursos já preparados. Mantenha o mundo existente.

[Comparador e galeria](docs/NOMADE_COMPARAR_01_7.html) · [Guia](docs/NOMADE_01_7.md) · [Medições](docs/NOMADE_BENCHMARK_01_7.md) · [Resultados](docs/01_7/validation.txt) · [Checkpoints](docs/NOMADE_01_7_PROGRESS.md)

---

# Projeto Thais · Nômade 01.6.1

Abra **INICIAR.bat**, selecione o Godot 4.8, aguarde a importação e pressione **F5**. Use **I** para ir aos pontos da ilha, **F8** para comparar modelos, **N** para o visual 01.5.1 e **Y** para mudar a qualidade local. O projeto inclui os 17 assets aprovados. A execução é local e dispensa geração do mundo e reconstrução da biblioteca.

[Comparar 42 capturas](docs/NOMADE_COMPARAR_01_6_1.html) · [Controles e implementação](docs/NOMADE_ASSETS_01_6_1.md) · [Desempenho](docs/NOMADE_ASSET_BENCHMARK.md) · [Testes](docs/TEST_RESULTS.md) · [Progresso](docs/NOMADE_01_6_1_PROGRESS.md)

A importação em uma cópia sem cache e o teste gráfico em Vulkan Forward+ passaram no Godot 4.8. A verificação incluiu os seis chunks do Nômade e uma amostra em cada uma das outras 15 ilhas. Consulte o [guia de reprodução](docs/NOMADE_ASSET_IMPORT.md) antes de alterar os modelos ou as evidências.

---

## Histórico de desenvolvimento

# Atualização 01.5.1
Aplicar patch sobre cópia de 01.5 na pasta project.godot. F5, T Planícies, F2, F3, L/G/O para comparar, U para benchmark. VALIDAR_TAPETE e VALIDAR_MUNDO após fechar editor. Não executar GERAR_MUNDO. Leia docs/TAPETE_01_5_1.md.

# Projeto Thais — Fase 01.5 / Grama-tapete
Abra o projeto completo em uma pasta nova, ou extraia o patch sobre uma cópia de 01.4 (mesma pasta de project.godot). INICIAR.bat → F5. Não execute GERAR_MUNDO.bat. T para ir ao Nômade/Planícies/Jardim; afaste-se da reserva narrativa e pouse com F2. A camada de lâminas de 2,2–6 cm aparece junto ao solo, carregada em células de 4 m. L alterna o tapete, G os tufos antigos, V toda a vegetação, O alterna a triangulação visual, J/K pintam/limpam tapete, Shift+J/K os tufos, U mede 10 s de FPS, F3 diagnóstico. `VALIDAR_TAPETE.bat` executa o teste local (editor fechado), `VALIDAR_MUNDO.bat` retesta os pontos físicos. Consulte `docs/TAPETE_01_5.md` e `docs/validation_carpet.log`. O nome interno do projeto foi preservado para manter o user:// das pinturas antigas. Godot gráfico/headless não executado pelo autor.

# Projeto Thais — Fase 01.4 / Micrograma
Abra INICIAR.bat → F5 numa pasta nova. Nenhum bake necessário. T para visitar Planícies ou Nômade; afaste-se 40–60 m da reserva da fogueira e aproxime-se do chão; F2 para caminhar. G alterna a nova grama tridimensional, V toda a vegetação, F3 mostra as contagens. J reforça e K limpa micrograma mirando solo elegível próximo (raio 12 m); as pinturas são persistidas em user://, não no terreno. `resources/micrograss.json` configura densidade, distância e orçamento. `VALIDAR_MICROGRAMA.bat` valida no Godot com o editor fechado; `ATUALIZAR_MICROGRAMA.bat` só recompõe o índice após alterações de terreno/água/perfil geométrico. Leia docs/MICROGRAMA_01_4.md. Não execute GERAR_MUNDO para adicionar grama. Godot gráfico/headless não executado nesta revisão.

# Projeto Thais — Fase 01.3 / Atmosfera nórdica
Abra o projeto em pasta separada com INICIAR.bat e F5. O mundo de 16 ilhas e todos os dados 01.2 já estão incluídos. Não regenere o mundo. A manhã de âmbar é o preset padrão; P alterna manhã, dia, crepúsculo e névoa. B alterna as névoas nas ilhas celestes; H esconde/restaura toda a interface; F1 ajuda; F3 diagnóstico; V vegetação; T teletransporte. A qualidade Baixa desliga SSAO e bancos de névoa; Inspeção também. As configurações são editáveis em resources/atmosphere.json e resources/terrain_materials.json, sem bake. Teste com VALIDAR_AMBIENTACAO.bat e os três validadores anteriores. Veja docs/AMBIENTACAO_01_3.md. Não há teste gráfico local do autor desta versão.

# Projeto Thais — Fase 01.2 / Vegetação e refinamento de materiais
**Projeto independente e experimental.** Não extraia sobre a versão anterior de 168 ilhas. O código original e sua expansão foram preservados fora deste pacote. Esta revisão reutiliza o algoritmo de topologia de `terrain_lod.gd` anterior, com dados novos para as 16 regiões nomeadas. Sem dependência Terrain3D. Nenhum push foi feito.

## Abrir
1. Extraia o ZIP numa pasta nova. Importe `project.godot` no Godot 4.8 e pressione F5 (ou execute `INICIAR.bat`, selecionando o executável). O snapshot v001 já está incluído; não é preciso instalar Python para abrir.
2. O jogo inicia acima do Nômade. Clique dentro da janela. WASD, botão direito + mouse, Espaço/E subir, Ctrl/Q descer, Shift acelerar, scroll velocidade, F alterna 18/240 m/s.
3. T: menu das 16 ilhas e perfis de distância; M: mapa; 0: vista geral; 1 Nômade, 2 Reino, 3 Planícies, 4 Vulcânica, 5 Jardim. F1 ajuda, F2 modo físico, F3 HUD, F4 bioma predominante, F6 chunks por cor, F7 LOD por cor. Esc libera. F5 é a execução do editor.
4. F2 perto de uma superfície (até 220 m): aguarda raycast físico real, ativa cápsula com gravidade. Espaço pula. F2 volta ao voo. Se ficar aguardando, aproxime-se do solo ou retorne ao voo. Não há natação nem colisão do fundo oceânico fora das ilhas.

## Atualização 01.2
Inclui dados completos da vegetação, 14 conjuntos PBR, 18 tipos de plantas/detalhes e 8 malhas simplificadas. Não é necessário regenerar. F5, T para ir às ilhas, F2 para caminhar, V alterna vegetação para comparação de FPS. Aguarde a troca do proxy pelo chunk ao viajar. F3 mostra instâncias e triângulos decorativos estimados. Execute VALIDAR_MUNDO.bat, VALIDAR_REFINAMENTO.bat e VALIDAR_VEGETACAO.bat com o editor fechado. Altere `resources/vegetation_profiles.json` e execute ATUALIZAR_VEGETACAO.bat para densidade; `resources/vegetation_runtime.json` para distância e quotas sem bake. Consulte `docs/REFINAMENTO_01_2.md`, prévias PNG e logs.

## Histórico: refinamento visual 01.1
- Abra o projeto e pressione F5. Nenhum gerador é necessário: o snapshot v001 e a nova hidrografia já estão incluídos. F4/F6/F7 alternam as cores de depuração; desligue-as para ver as texturas normais.
- Ajuste os perfis por ilha em `resources/terrain_materials.json`, sem regenerar o terreno. Reinicie a cena. `snow_strength` do Reino começa em 0 e pode ser elevado para uma nevasca visual.
- `VALIDAR_REFINAMENTO.bat` testa materiais, troca de LOD e raycasts sob água no Godot Headless; `VALIDAR_MUNDO.bat` retesta os 16 pousos. Verifique também a renderização Forward+ (headless não compila/testa shaders como a execução gráfica).
- `ATUALIZAR_HIDROGRAFIA.bat` cria o sidecar do snapshot ativo, sem modificar `top.bin`, `bottom.bin`, `wet.bin` ou o ponteiro ativo. Só é necessário se faltar a hidrografia ou se tiver alterado dados locais. `GERAR_MUNDO.bat` agora gera o sidecar antes de ativar um snapshot novo.
- Relatório detalhado em `generated/hydrology/v001/report.json`; limitações e método em `docs/REFINAMENTO_01_1.md`.

## Regenerar/editar
Edite `resources/world.json` (configuração fonte) e `resources/biomes.json` (paleta e metadados). Execute `GERAR_MUNDO.bat` para nova versão. Python 3 e internet são necessários para a primeira instalação das bibliotecas; depois a geração é local. Para uma única ilha, PowerShell: ` .\GERAR_MUNDO.bat --island nomade` (não mudar configuração global neste caso). Para Talus: ` .\GERAR_MUNDO.bat --talus-heightmaps C:\IA\mapas` (arquivos `<id>.npy` normalizados pelo gerador, não executa a IA). Seeds e dimensões estão no JSON. Reinicie o jogo após gerar. O ponteiro `generated/active.json` só troca após concluir geração; pode restaurar snapshot ajustando o valor para `snapshots/v001`. As versões anteriores não são apagadas.
Os marcadores existem como Marker3D na árvore **Remota** em execução. Para alteração persistente use os campos u/v e radius no JSON, depois regenere. Não são nós persistidos em cenas editáveis nesta revisão.

## Validação
`VALIDAR_MUNDO.bat` seleciona o Godot e executa teste headless de inicialização, teletransporte, raycast e queda física das 16 ilhas. Leia `validacao_godot.log`. Teste offline reproduzível: `.venv\Scripts\python.exe tests\validate_data.py` (requer configuração Python acima). O teste Godot desta revisão não foi executado neste ambiente; veja `docs/TEST_RESULTS.md`. Na versão anterior o usuário relatou 164 FPS durante carregamento e 15/16 pontos físicos aprovados; não é benchmark da revisão.

## Arquivos
- `generated/snapshots/v001/manifest.json` e `maps/`: coordenadas e mapas reais, dados float32 e heightmaps PNG16; o manifesto registra faixa de normalização.
- `scripts/island.gd`: montagem de malhas, cores, hidrografia, colisões e vegetação preliminar. `terrain_lod.gd`: borda comum. `world.gd`: ambiente, fila de chunks, descarregamento. `controller.gd`: inspeção.
- `docs/`: especificação, estado atual, limitações e testes.

## Atualização 01.6 — Nômade
Fase 01.6 — aplicar o patch sobre 01.5.1. N alterna antes/depois, C alterna componente, Shift+C alterna cartões de folhas, Y alterna qualidade local, I percorre pontos de inspeção, R salva captura real, U registra benchmark. Execute VALIDAR_NOMADE.bat após importar. Consulte docs/NOMADE_VISUAL_01_6.md. Aprovação gráfica pendente.


## Complemento 01.6 — ambientCG
Complemento 01.6: IMPORTAR_AMBIENTCG.bat prepara materiais CC0 locais; VALIDAR_AMBIENTCG.bat e COMPARAR_AMBIENTCG.bat executam testes/capturas gráficas quando houver Godot. Leia docs/NOMADE_AMBIENTCG.md.


## Entrega completa — ambientCG local
Três ZIPs do usuário integrados em 1K, perfil parcial ativo; restantes materiais 01.6 preservados. Veja `docs/NOMADE_AMBIENTCG_LOCAL.md` (ou `NOMADE_AMBIENTCG_LOCAL.md` dentro de docs). Esta atualização sucede as notas anteriores de ausência de assets. Testes gráficos pendentes.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: projeto inclui três texturas oficiais e ferramentas de aquisição/processamento dos 14 modelos ainda pendentes. Use IMPORTAR_NOMADE_ASSETS.bat, PROCESSAR_NOMADE_ASSETS.bat, GALERIA_NOMADE.bat, VALIDAR_NOMADE_ASSETS.bat. F8 compara biblioteca 3D; nenhum download necessário para a base anterior.

## Nômade · gráficos 01.8

No Godot 4.8 em Forward+, inicie com F5. Use Y para escolher a qualidade, P para o horário e F12 para alternar os efeitos. A aba Thais World dispõe de filtros, miniatura e pintura em camadas. A validação local usa `VALIDAR_GRAFICOS_NOMADE.bat`.

[Comparar capturas](docs/NOMADE_COMPARAR_01_8.html) · [Implementação](docs/NOMADE_GRAPHICS_018.md) · [Ajustes](docs/GRAPHICS_SETTINGS.md) · [Editor](docs/WORLD_EDITOR_GUIDE.md) · [Medições](docs/NOMADE_GRAPHICS_BENCHMARK.md)
