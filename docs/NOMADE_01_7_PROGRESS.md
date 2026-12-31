# Nômade Reborn · 01.7

## 01.7 · CP01 · auditoria e processamento · 2026-12-29 22:13

Inspecionados todos os 11 ZIPs antes de extrair. Selecionados dez IDs locais, três materiais PBR e sete conjuntos de modelos. Os 17 anteriores continuam na lista original. O Blender 4.5.9 em segundo plano produziu 29 variantes com 116 malhas e 33 mapas compartilhados.

Usar a geometria glTF apenas dos modelos. Ignorar as esferas de demonstração e as posições de apresentação. As referências JPG ausentes têm equivalentes PNG. O pacote completo rock_moss_set_01 contém as seis rochas. Os três arquivos comuns aos dois ZIPs coincidem por CRC e tamanho. Converter canais de 16 bits antes de empacotar.

docs/01_7/inventory.json registra 1.366.454.012 bytes, dependências, CRC, SHA-256, materiais e variantes. blender01.log confirma os quatro LODs. Teste gráfico pendente. Git não rastreava os ZIPs. Nenhuma aquisição externa.

.gitignore, tools/import_nomade_017.py, tools/process_nomade_017.py, assets/nomade/reborn, resources/nomade/reborn, docs/01_7. Cache de geometria descartável fora do projeto.

Integrar malhas no Godot e registrar a referência gráfica de 01.6.1 antes das mudanças visuais.

## 01.7 · CP02 · terreno e biblioteca · 2026-12-29 22:19

Capturadas as 14 câmeras da referência 01.6.1 e quatro intervalos de cinco segundos em 1080p. Distribuição nova gerada em arquivos separados, com 896.900 candidatos de grama em 1.098 células, 1.271 árvores, 1.670 rochas e 13.892 plantas menores.

Amostragem pela topologia de colisão LOD0. Conferir as diagonais antes de gerar as posições. Usar o contorno real de água doce, máscara de zonas e distâncias de exclusão. Manter LODs próximos do pinheiro com mapas 2K derivados da fonte já autorizada.

before.log e before.jsonl registram câmeras e FPS da referência. bake01.log inclui a contagem de 163 árvores de 18 a 28 m. import01.log e import02.log registram a importação dos recursos. Ainda falta a avaliação visual da variante.

tools/{bake_nomade_017,nomade_017_pine,import_settings_017}.py, scripts/nomade/{bank_017,meadow_017}.gd, resources/nomade/reborn, shaders do terreno e arquivos em assets/nomade/reborn, tests/nomade_017.gd.

Conectar carregamento, colisões e controles ao Nômade e testar em Forward+.

## 01.7 · CP03 · integração e inspeção gráfica · 2026-12-29 22:23

Reborn ligado em Forward+ somente no Nômade. A troca F9 volta à biblioteca 01.6.1. Cobertura por células, copas e arbustos, rochas com PBR, água local com profundidade e colisões dos troncos e pedras grandes em camada física separada.

A primeira inspeção encontrou uma célula inicial sem atualização ao desaparecer o proxy. A chave de atualização considera agora a visibilidade. A segunda composição quebrou o contorno uniforme do lago com afloramentos ancorados, reduziu o brilho da água e corrigiu a sombra das pedras.

runtime01.log registrou 17.004 contatos, 1.346 amostras adicionais de grama, consultas físicas nas 1.271 árvores e 1.573 pedras e varredura real do personagem contra o tronco. 15 ilhas de controle e 24 combinações de terreno. Zero falhas. preview02.log tem sete vistas gráficas após os ajustes.

scripts/{controller,world,island}.gd, scripts/nomade/{assets,reborn,bank_017,meadow_017}.gd, resources/nomade/reborn/*.gdshader, tools/bake_nomade_017.py, tests/validate_nomade_017.gd e docs/01_7.

Refinar lâminas e custo da vegetação, validar os arquivos individuais e registrar as vistas finais.

## 01.7 · CP04 · revisão de LOD e validação · 2026-12-29 22:55

Revisada a galeria das 29 variantes. As mudas de pinheiro agora usam o atlas de agulhas do pinheiro adulto. Folhas e caules dos arbustos têm simplificação independente. Hastes com sementes, pontas triangulares e distâncias revisadas reduziram a geometria do prado na vista 09 de 2.636.408 para 1.817.194 triângulos.

A primeira reimportação concorrente alterou dois UIDs de normais. Restaurar as duas configurações e reconstruir as 28 cenas derivadas afetadas. Usar os mapas ARM e PNG disponíveis quando os arquivos de apresentação indicarem dependências externas. Preservar os quatro raios narrativos com mistura de solo e sem obstáculos.

Importação limpa e sessão gráfica sem cache passaram. Falha provocada no hash em cópia isolada desativou a extensão e preservou a biblioteca 01.6.1. Mantidos os 177 arquivos de generated e project.godot. A física testou as 17.004 âncoras de objetos, 1.288 raízes de grama e todas as 2.844 colisões da extensão. A verificação offline conferiu os 896.825 tufos. 14 pares de vistas e 119 vistas de galeria confirmados.

tests/{check_nomade_017,check_nomade_017_capture}.py, tests/{nomade_capture,validate_nomade,gallery_017}.gd, scripts/nomade/, resources/nomade/, tools/{audit_nomade_blends_017,process_nomade_017,validate_nomade_017}.py, docs/01_7 e docs/screenshots/01_7/{before,reborn,gallery}.

Concluir regressões e consolidar evidências, painel e reprodução local.

## 01.7 · CP05 · carregamento em movimento · 2026-12-29 23:01

Teste de voo entre a margem, o bosque e a grama. O primeiro percurso de 14,7 s registrou 26 quadros acima de 33,33 ms na 01.7. O perfil local apontou cerca de 7 ms em cada uma das duas camadas anteriores de grama durante uma atualização.

Distribuir os cálculos periódicos do Nômade próximo em três quadros, preservando as atualizações imediatas de teleporte, troca de perfil e testes explícitos. Fixar as terminações de linha dos manifestos que entram nas verificações de integridade.

Na segunda passagem com 01.7, p99 de 16,78 ms, média de 137,7 FPS e máximo de 19,50 ms. O primeiro p99 foi de 33,76 ms. Uma amostra por configuração. Registros em docs/01_7/route_pre.jsonl e route.jsonl, com filas drenadas ao final.

scripts/world.gd, .gitattributes, tools/{process_nomade_017,bake_nomade_017,validate_nomade_017}.py, tests/{nomade_route_017,nomade_capture,nomade_017}.gd, tests/check_nomade_017_capture.py.

Conferir os testes afetados, rever as 14 vistas finais e registrar a entrega local.

## 01.7 · CP06 · entrega local e evidências · 2026-12-29 23:04

Integração 01.7 ativa exclusivamente no Nômade. Conferidos 14 pares finais em 1080p, 116 vistas de modelos e três de materiais. O comparador offline abre pela margem do lago. Guia em [NOMADE_01_7.md](NOMADE_01_7.md).

Manter as quatro reservas abertas, geografia, pinturas e biblioteca anterior. Guardar os ZIPs locais fora do Git, os derivados otimizados e as evidências em versão separada. Confirmada a política de fim de linha dos JSONs com hash.

Godot 4.8 Forward+ sem falhas nas duas bibliotecas após o ajuste. Passaram 25 testes unitários, seis suítes headless, 15 controles de isolamento, 24 combinações de terreno e o teste Node do painel. Em 1080p médio, 135,0 a 260,0 FPS em quatro câmeras e 137,7 FPS no percurso de 14,7 s. A média caiu de 17,7% a 29,1% nas vistas estáticas e de 228,5 para 137,7 FPS em voo. Registros em docs/01_7/validation.txt, route.jsonl, before.jsonl e reborn.jsonl.

README.md, docs/{NOMADE_01_7,NOMADE_BENCHMARK_01_7,ARCHITECTURE,WORLD_DESIGN,KNOWN_ISSUES,NEXT_STEPS}.md, docs/NOMADE_COMPARAR_01_7.html, tests/check_nomade_017_ui.cjs, docs/01_7/files.txt e 60 PNGs finais. O inventário local registra 20 arquivos alterados e 436 novos, sem os ZIPs e as prévias.

Entrega local verificada. Sessões prolongadas e outras GPUs continuam fora das medições. Conferir cotas LFS e limites vigentes antes de uma eventual publicação autorizada. Nenhum push.

## Continuidade em 01.7A

A [floresta ancestral](NOMADE_01_7A_PROGRESS.md) acrescenta os 14 checkpoints da expansão local. Os IDs e arquivos das etapas anteriores permanecem na biblioteca. O F11 compara a expansão com a 01.7 e o F9 volta à 01.6.1.
