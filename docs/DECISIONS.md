# Decisões em vigor · 01.6.1

A biblioteca reutiliza posições, reservas, máscaras e colisões. As árvores têm orçamento próprio e prioridade por distância. O teste gráfico aguarda o streaming, trava a câmera e confere o tamanho real do quadro. A comparação F8 mantém o solo PBR. O [registro](NOMADE_01_6_1_PROGRESS.md) reúne as decisões de cada etapa.

---

## Histórico de desenvolvimento

# Decisões 01.5.1
Separar falha de geometria da estética. Subdividir dados CPU sem roundtrip de mesh; nunca substituir malha válida por vazia. Manter nomes de projeto e pinturas user://. Configuração média 320k candidatos, 900k triângulos; valores são tetos, não desempenho medido.

# Decisões 01.5
- Não regenerar o terreno: água e pontos físicos dependem dos mesmos triângulos. Subdivisão coplanar é conservadora e aumenta contagem, mas não a informação geológica; rocha decorativa pode ser remodelada sem afetar a física. Sem alegações de suavização macro.
- Escolher grade jitter aninhada de lâmina individual em vez de tufos com várias folhas, orçamento separado de 230.000 candidatos / 650.000 triângulos / 175 células (médio), altura 2,2–6 cm, distâncias 8/16/28 m. Cobertura distante por textura de lâminas. Ajustar após medir.
- J/K agora atuam no tapete, Shift+J/K conservam funções antigas; arquivo de pintura separado e nome interno do projeto inalterado para manter user://. U captura frame times reais em vez de estimar desempenho.

# Decisões 01.4
- Camada de micrograma independente para que árvores não consumam todo o orçamento de tufos. Sem gerar milhões de posições fixas: índice de triângulos, geração em execução ao redor do jogador. Limites conservadores, sem colisão/sombra individual, amostragem sobre LOD0 para evitar suspensão.
- Não alterar topografia, água, sementes ou flora prévia. Preservar reservas; seis reforços iniciais fora delas e pincel em execução, em vez de plugin gráfico complexo. Gelo/lava/cinza sem nova cobertura.
- Corrigir pontos de carregamento bruto de PNG com ResourceLoader e pré-importação em validadores. Não prometer exportação ou desempenho não comprovados.

# Decisões 01.3
- Atmosfera separada em RefCounted e configurações JSON; não alterar dados geográficos e nem o streaming. Nuvens de céu estáticas por preset para não atualizar radiância a cada frame; bancos celestes baratos e opcionais em vez de volumetria.
- Água usa reconstrução de profundidade Forward+, normais analíticas, mistura de cor e espuma aproximada; sem nova física ou geometria.
- Priorizar clareza visual e paleta natural antes de elevar densidade vegetal. Não aumentar cotas existentes. H permite imagem sem HUD. Não alegar visual comprovado antes do teste gráfico.

# Decisões
- A especificação mais recente define 16 principais (10 marítimas + 6 celestes); versão anterior com 168 é preservada separadamente. Não somei as contagens nem modifiquei a cópia original.
- Coordenadas/posições definidas pelo autor desta implementação, envelopes sem sobreposição XZ; tutorial/reino próximos. Dimensões são envelopes de geração; sem alterar escala física.
- Mantida a topologia anterior, mas substituído o pipeline nesta versão independente por grade float32 e runtime LOD, para reduzir pacote e eliminar etapa obrigatória de bake. Talus opcional, não utilizado nesta geração.
- Solução provisória por heightfield para marítimas e volume deformado topo/base nas celestes; cavernas reais exigem solução adicional de recortes/meshes.

- Fase 01.1: opção por não escavar/alterar a malha atual, para preservar as evidências físicas e os snapshots. Priority flood para cotas de lagos, recorte água por triângulo/LOD e perfis descendentes para rios; água visual separada da colisão. Trechos secos são pendências explícitas, não mascarados com água suspensa.
- Texturas originais geradas localmente, sem downloads/licenças externas, material compartilhado por ilha, projeção triplanar de rochas e mipmaps. Sem normal maps PBR complexos nesta revisão para reduzir risco e custo.

- 01.2: procedurais originais, 512px, normal/roughness empacotados; opção por modelos próprios simples sem dependências externas. Sidecar pré-calculado para permitir abertura sem Python; escolha de excluir margens de água conservadoramente e não criar colisão individual. Limites de renderização configuráveis e independentes da geografia. Vegetação sem LOD3/proxy e com modelos simplificados nos LODs distantes.

## Atualização 01.6 — Nômade
01.6: adotar 1024² com dois mapas RGBA por superfície (albedo+altura e normal RG+roughness+AO) em vez de 2048² para conter memória; assets originais gerados localmente porque rede/Godot indisponíveis. Preservar árvores nas posições existentes e usar máscara ecológica, não rebake global. Três LODs das novas árvores; quatro do terreno preservados. Sem deslocamento de superfície. Aprovação depende de inspeção real.


## Complemento 01.6 — ambientCG
Escolhidos 13 assets únicos de ambientCG, Grass007 priorizado sobre Grass005 por musgo/ervas. Fonte 2K e runtime 2K, opção 1K, 4K somente fonte; modelos externos em revisão manual. Sem deslocamento físico.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: aquisição restrita aos 14 IDs Poly Haven e três ZIPs; sem alternativa automática. Preservar cache antigo, manter visual anterior como fallback até biblioteca completa. LOD3 por decimação, não impostor; 1K/2K conforme categoria. Sem novos recursos coletáveis.

## 01.6.1 · Retomada · CP01, 02 e 04 · 2026-12-29 09:03

Usar o pacote local 01.6.1 e somente as fontes, o manifesto e o suporte a ZIP compatíveis da cópia tst. Preservar as pastas originais e não tocar em generated/.

## 01.6.1 · CP03 · aquisição concluída · 2026-12-29 09:04

Preferência por Blend para isolar objetos dos arquivos de demonstração. Validar todos os caminhos antes das transferências paralelas, evitando concorrência ao criar a pasta de texturas no Windows.

## 01.6.1 · CP05 · processamento · 2026-12-29 09:08

Carregar somente objetos escolhidos. Aproveitar a malha do tronco e dos galhos, distribuir cartões recortados do atlas nas copas amostradas e agrupar tufos reais de Bermuda. Guardar originais sem modificações.

## 01.6.1 · CP06 · galeria e diagnóstico · 2026-12-29 09:10

Excluir a documentação da importação de traduções CSV do Godot. Desligar simplificação automática adicional nos GLBs. Visualizar os quatro níveis na mesma escala.

## 01.6.1 · CP07–13 · integração e LOD · 2026-12-29 09:13

A distância de cada árvore determina o LOD. Toda âncora ativa recebe antes uma reserva para LOD3. Filas de terreno e cotas compartilhadas continuam com seleção legada. Mipmaps e compressão de VRAM para 57 mapas compartilhados.

## 01.6.1 · CP14 · regressão e correção de captura · 2026-12-29 14:06

Travar entradas apenas no executor de testes. Exigir textura real de 1920×1080, câmera imóvel, mesma luz e filas vazias. Preservar as sessões interativas abertas.

## 01.6.1 · CP14 · validação Forward+ · 2026-12-29 14:07

Verificar as 354 âncoras de árvores e amostras de tufo e tapete diretamente na física. Conferir a mesma instância de vegetação e o mesmo material antes e depois em um chunk de cada ilha de controle.

## 01.6.1 · CP14 · integridade e imagens · 2026-12-29 14:10

Rejeitar nomes de arquivo normalizados pelo Windows antes da extração e corrigir a fixture que trocava a barra antes do teste. A extração local usa pasta temporária, limites e lista de nomes por ID.

## 01.6.1 · CP15 · desempenho e comparação · 2026-12-29 14:16

Manter o mesmo solo PBR nas comparações com a vegetação 01.6 e informar a carga compartilhada da GPU. As cenas fixas não estimam a pior travessia. O p95 de 19,26 ms em Ultra nas coníferas indica variação mesmo com mediana de 87,7 FPS.

## 01.6.1 · CP16 · entrega local · 2026-12-29 14:19

Incluir fontes, recibos, configurações de importação e logs da validação no ZIP. Excluir caches, metadados Git, capturas preliminares e a medição rejeitada. Preservar os originais e manter a entrega local. O arquivo SHA-256 externo e o log de empacotamento são gerados após fechar o ZIP.
