# Situação após 01.7A

A expansão está ativa no Nômade e tem [evidências reproduzíveis](NOMADE_01_7A.md). Para uma próxima fase, medir uma travessia longa, revisar o custo de partida em uma exportação e avaliar a variação de silhueta em ângulos distantes. Investigar o aviso de encerramento de EditorDock com a equipe do editor. Uma futura coleta deve preservar os IDs das frutas. Manter as outras ilhas fora do escopo. Revisar licenças, cotas e limites vigentes antes de eventual publicação autorizada.

---

# Situação após 01.7

O perfil local está ativo e a comparação F9 está disponível. O [guia da 01.7](NOMADE_01_7.md) reúne reprodução, medições e evidências. Para ampliar a cobertura, priorizar sessões longas em outras GPUs e medições de partida a frio. Antes de eventual publicação autorizada, verificar limites de arquivo e cotas de LFS atualizados. Os ZIPs de origem permanecem locais.

---

# Situação após 01.6.1

A versão local está pronta para inspeção no [comparador](NOMADE_COMPARAR_01_6_1.html) e no editor com F5. Uma eventual revisão artística pode usar as vistas 09, 10, 11 e 13 para comparar cobertura, troncos, copas e grama ao nível do solo. Preserve o snapshot v001, o nome interno e a lista de 17 IDs em qualquer continuidade. A expansão a outras ilhas e a publicação dependem de escopo próprio.

---

## Histórico de desenvolvimento

# Próxima operação 01.5.1
1. Fechar editor, backup, aplicar patch na raiz de 01.5. F5 e conferir solo. O alterna refino, L tapete, G tufos; F3 para filas e U (10s) após estabilizar. 2. Fechar editor e executar VALIDAR_TAPETE e VALIDAR_MUNDO; enviar logs. 3. Capturar mesma posição em 01.5 e 01.5.1. Se houver fallback, coletar primeiro erro completo do motor. Não regenerar v001.

# Próxima operação — 01.5
1. Abrir INICIAR/F5, ir às Planícies ou Nômade (T), sair das reservas e pousar F2. Esperar filas de terreno e tapete chegarem a zero (F3). L compara grama; G oculta tufos; J/K reforçam e limpam tapete no alvo; Shift+J/K editam a camada antiga. O alterna triangulação visual.
2. Benchmark: câmera parada, mesma resolução/preset/qualidade, U (10 s) em cada combinação desejada de L/O. Esperar a fila zero entre alternâncias; salvar a saída `THAIS BENCH 01.5` ou `user://benchmark_015.jsonl`. Não tratar medição durante streaming como estado estável.
3. Fechar Godot e executar VALIDAR_TAPETE, VALIDAR_MUNDO, VALIDAR_REFINAMENTO, VALIDAR_MICROGRAMA, VALIDAR_VEGETACAO e VALIDAR_AMBIENTACAO. Enviar logs e capturas reais se houver erro.
4. Se a grama precisar de mais densidade, ajustar resources/carpet_grass.json; se a silhueta precisar de mais detalhe geológico real, criar snapshot separado com grade fina e recalcular sidecars. Não regenerar v001 para mudar apenas grama.

# Próxima operação — 01.4
1. Abrir pacote em pasta nova com INICIAR; F5; T Planícies ou Nômade, fora da reserva; F2, F3. Comparar G ON/OFF e V, observar de perto as lâminas e flores. Testar J/K mirando chão seco; reiniciar e verificar persistência.
2. Fechar Godot; VALIDAR_MICROGRAMA.bat, VALIDAR_MUNDO.bat, VALIDAR_REFINAMENTO.bat, VALIDAR_VEGETACAO.bat, VALIDAR_AMBIENTACAO.bat. Guardar logs e capturas. Se houver erro de importação, enviar importacao_validacao.log.
3. Medir FPS em posição/resolução iguais, ajustar micrograss.json sem bake para densidades positivas/distâncias; preservar snapshots. Refinamento futuro: pincel gráfico no editor, perfil de flora ainda mais fino, cavernas e hidrografia localizada.

# Próximas etapas — 01.3
1. F5; esperar o streaming; T para Nômade, Planícies, Ancestral, Jardim e Cristal; F2 perto do solo. P alterna os quatro perfis, B testa névoa, H limpa a interface. F3 mede FPS; V compara custo da flora.
2. Fotografar costa ao nível do solo, floresta, água rasa, céu, ilha celeste por baixo, rocha roxa e vulcão. Em caso de shader com erro, guardar mensagem completa. Não regenerar geografia.
3. Fechar Godot, executar VALIDAR_AMBIENTACAO, VALIDAR_MUNDO, VALIDAR_REFINAMENTO, VALIDAR_VEGETACAO. Arquivar resultados reais. Ajustar resources/atmosphere.json conforme imagens. Investigar eventual regressão de transparência e desempenho.
4. Depois: modelos orgânicos mais detalhados, hidrografia localizada, cavernas, áudio ambiental, clima dinâmico, editor e gameplay; não são entregues nesta fase.

# Próximas etapas — Fase 01.2
1. Abrir INICIAR.bat, F5 e observar materiais e plantas perto do solo; T permite viajar; F2 para pousar. V alterna vegetação, F3 indica FPS e contagens.
2. Fechar Godot; rodar VALIDAR_MUNDO.bat, VALIDAR_REFINAMENTO.bat e VALIDAR_VEGETACAO.bat; preservar logs.
3. Medir a mesma posição/resolução com V ligado/desligado, ajustar `vegetation_runtime.json` se necessário; validar os shaders na execução gráfica e capturar screenshots reais.
4. Se a densidade ainda estiver insuficiente, ajustar perfis e executar ATUALIZAR_VEGETACAO, nunca GERAR_MUNDO para alterar só a flora.
5. Depois, revisar cavernas, rios secos, atmosfera e editor. Não publicar sem autorização.

# Próximas etapas — Fase 01.1
1. Abrir em Godot 4.8 e executar F5, testar a aparência de areia, grama, rocha, rocha roxa, neve e lava; capturar screenshots reais.
2. Fechar e executar VALIDAR_MUNDO.bat e VALIDAR_REFINAMENTO.bat. Registrar saídas, especialmente vulcânica.
3. Revisar lagos rasos e trechos de rios sem água. Se necessário criar snapshot novo com escultura local e validar física novamente.
4. Medir FPS/VRAM em Forward+ (mesma resolução/posição da versão anterior), transições LOD e tempo de streaming.
5. Refinar vegetação, cavernas, oceanos, clima e World Builder posteriormente; não alterar macrogeografia sem necessidade.

## Atualização 01.6 — Nômade
01.6: importar em Godot 4.8 Forward+, executar VALIDAR_NOMADE.bat e todos os validadores existentes. Inspecionar 10 pontos, salvar A/B na mesma câmera/luz, executar três benchmarks por perfil e comparar p95, FPS, VRAM e draw calls. Corrigir compilação, integração, cobertura, silhuetas e cores antes de aprovar. Não aplicar nas outras 15 ilhas.


## Complemento 01.6 — ambientCG
Executar IMPORTAR_AMBIENTCG.bat no Windows, confirmar perfil ativo, VALIDAR_AMBIENTCG.bat e COMPARAR_AMBIENTCG.bat; inspecionar referência conceitual, FPS, VRAM e alternativas de árvores/samambaias.


## Entrega completa — ambientCG local
Três ZIPs do usuário integrados em 1K, perfil parcial ativo; restantes materiais 01.6 preservados. Veja `docs/NOMADE_AMBIENTCG_LOCAL.md` (ou `NOMADE_AMBIENTCG_LOCAL.md` dentro de docs). Esta atualização sucede as notas anteriores de ausência de assets. Testes gráficos pendentes.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: executar importação local dos 14 modelos e Blender, revisar galeria, testar GLBs e máscaras, medir FPS/VRAM e capturar antes/depois. Não expandir a outras ilhas até aprovação visual.

## Após a revisão gráfica 01.8

Revisar o [comparador](NOMADE_COMPARAR_01_8.html) nas distâncias de jogo e as medições por perfil. Para uma nova rodada de desempenho, priorizar as transições das copas, latência ao saltar entre regiões e custo do segundo passe do lago. Repetir a exploração longa após alterações de driver ou orçamento. Preservar as referências antes/depois, as exceções do editor e os arquivos de origem. Não estender o perfil às demais ilhas sem autorização.

A pendência técnica prioritária é isolar a perda do dispositivo Vulkan na exploração prolongada em Alto a 60 FPS. O percurso a 45 FPS completou 15 minutos. Preservar as duas execuções e comparar versões de driver apenas em ambiente autorizado. Inspecionar os picos de frametime antes de alterar a qualidade padrão.
