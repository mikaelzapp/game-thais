# 01.5 — Cobertura de grama curta

## Instalação
Projeto completo: extrair numa pasta nova e abrir `phase01/project.godot`. Patch: extrair na pasta que já contém `project.godot` da revisão 01.4, após backup. Nenhum gerador é necessário. O nome interno "Projeto Thais - Atmosfera 01.3" é mantido deliberadamente para o Godot conservar o caminho `user://` das pinturas existentes.

## Controles
- T: teletransporte; F2: caminhar; F3: dados; H: foto.
- L: liga/desliga tapete; G: liga/desliga tufos anteriores; V: toda a vegetação.
- O: liga/desliga subdivisão geométrica; aguardar fila terminar.
- J/K: mira em solo seco válido e reforça/limpa tapete em 8m; Shift+J/K continuam pincel antigo. Arquivo `user://carpetgrass_brushes.json` associado ao hash do manifesto; antigo `user://micrograss_brushes.json` não foi tocado.
- U: benchmark de 10 s; não se mover, esperar filas zerarem; salvar JSONL e saída do console. `user://benchmark_015.jsonl` fica na pasta de dados da aplicação Godot.

## Cobertura
Cada lâmina possui 4 cm de altura base, multiplicador 0,55–1,50. LOD0 três triângulos (curva, ponta); LOD1/2 um triângulo, largura aumenta à distância. Raízes individualmente dispersas, não tufos. Normais orientadas pela superfície, vento milimétrico. Modelo não colide e a raiz afunda 2 mm. Densidade nominal da grade por célula 4×4m: 96²/16=576; 48²/16=144; 24²/16=36 candidatos/m². Taxa de aceitação por ilha, umidade, variação macro e pincel. 11 ilhas elegíveis; cinco excluídas. As células usam a projeção XZ e retornam altura barycêntrica do triângulo original LOD0, filtrado pelo índice 01.4 (água antiga e nova dilatadas, altura e inclinação) e restrições mais conservadoras de praia, rocha e reservas. Pincéis não anulam máscaras. Os seis pontos autorais 01.4 são reutilizados; pinturas do usuário permanecem separadas. A camada visual fina de textura 512×512 é repetida a cada 2m, com variação de rotação e escala; não representa geometria fora do raio.

## Orçamento e geometria
`resources/carpet_grass.json`: 8/16/28m nominais na qualidade Média; 230.000 candidatos, 650.000 triângulos de tapete, 175 células, 2.400 amostras/frame e alvo CPU 2,3ms por fatia. A fila conserva resultados de células estáveis; builds atrasados aguardam terreno. Limites de instâncias são planejados conservadoramente pelo número máximo de candidatos, não contagem efetiva. Perfil de qualidade altera alcance/quotas. Tufos antigos reduzidos de 9/2/.45 para 2/.6/.18 tufos/m²; modelos decorativos grass/tuft têm altura 42%/55% das anteriores. Árvores, água, plantas, pontos narrativos permanecem. A subdivisão 3× e 2× preserva planos e arestas originais de ambos lados das ilhas celestes; a colisão usa malha base. Não muda a macrogeologia. A rocha próxima passa de 84 a 336 triângulos com pontos projetados, normais suaves e limites originais, enquanto a rocha antiga continua longe. O desempenho depende da GPU, resolução e streaming, ainda não medido.

## Testes
`VALIDAR_TAPETE.bat` usa executável Godot local, importa recursos e executa `tests/validate_carpet.gd`. Testes verificam contagens, vértices originais, shape de colisão, toggle sem recriar corpo, lâminas no solo, determinismo do buffer, pincel in-memory, MultiMesh e descarregamento. Não escreve nos pincéis do usuário. Teste offline `python tests/validate_carpet.py <ZIP_01_4>` (numpy, scipy, Pillow) reproduz matematicamente a subdivisão e amostras e valida arquivos. Foi executado e registrado em `docs/validation_carpet.log`. Não executamos Godot localmente: verificar shaders e desempenho gráfico, além dos validadores anteriores.
