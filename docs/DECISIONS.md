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

## 01.7 · CP01 · auditoria e processamento · 2026-12-29 22:13

Usar a geometria glTF apenas dos modelos. Ignorar as esferas de demonstração e as posições de apresentação. As referências JPG ausentes têm equivalentes PNG. O pacote completo rock_moss_set_01 contém as seis rochas. Os três arquivos comuns aos dois ZIPs coincidem por CRC e tamanho. Converter canais de 16 bits antes de empacotar.

## 01.7 · CP02 · terreno e biblioteca · 2026-12-29 22:19

Amostragem pela topologia de colisão LOD0. Conferir as diagonais antes de gerar as posições. Usar o contorno real de água doce, máscara de zonas e distâncias de exclusão. Manter LODs próximos do pinheiro com mapas 2K derivados da fonte já autorizada.

## 01.7 · CP03 · integração e inspeção gráfica · 2026-12-29 22:23

A primeira inspeção encontrou uma célula inicial sem atualização ao desaparecer o proxy. A chave de atualização considera agora a visibilidade. A segunda composição quebrou o contorno uniforme do lago com afloramentos ancorados, reduziu o brilho da água e corrigiu a sombra das pedras.

## 01.7 · CP04 · revisão de LOD e validação · 2026-12-29 22:55

A primeira reimportação concorrente alterou dois UIDs de normais. Restaurar as duas configurações e reconstruir as 28 cenas derivadas afetadas. Usar os mapas ARM e PNG disponíveis quando os arquivos de apresentação indicarem dependências externas. Preservar os quatro raios narrativos com mistura de solo e sem obstáculos.

## 01.7 · CP05 · carregamento em movimento · 2026-12-29 23:01

Distribuir os cálculos periódicos do Nômade próximo em três quadros, preservando as atualizações imediatas de teleporte, troca de perfil e testes explícitos. Fixar as terminações de linha dos manifestos que entram nas verificações de integridade.

## 01.7 · CP06 · entrega local e evidências · 2026-12-29 23:04

Manter as quatro reservas abertas, geografia, pinturas e biblioteca anterior. Guardar os ZIPs locais fora do Git, os derivados otimizados e as evidências em versão separada. Confirmada a política de fim de linha dos JSONs com hash.

## 01.7A · CP01 · Inventário · 2026-12-30 09:06

Os dois ZIPs island_tree_03 têm SHA-256 diferentes por metadados de empacotamento. Os hashes de todos os membros coincidem. Processar somente o nome sem sufixo. Manter a escolha anterior de rock_moss_set_01.

## 01.7A · CP02 · Separação e processamento · 2026-12-30 09:08

Preservar troncos e atlas originais. Excluir os pisos de exposição, exemplos de estação, referências humanas e rochas do pacote misto. Reservar a nuvem de pontos para referência sem fabricar faces.

## 01.7A · CP03 · Biblioteca e níveis de detalhe · 2026-12-30 09:11

Usar níveis separados nos pacotes e redução por componente nas copas. Atlas de retratos único com recorte alfa, mipmaps e compressão VRAM. O primeiro Mighty Oak tem um segundo contato deslocado e fica fora da população. As duas bétulas de outono ficam como referências de estação.

## 01.7A · CP04 · Reconstrução · 2026-12-30 09:11

Preservar as UVs da casca, aparar o chão do escaneamento e sobrepor a junção da copa. Manter a cavidade como detalhe visual fechado para o personagem.

## 01.7A · CP05 · Raízes · 2026-12-30 09:14

Amostrar terreno real ao longo de cada bifurcação. Usar as envoltórias das rochas locais e enterrar as pontas. Comprimir por setor para leitura incremental.

## 01.7A · CP06 · Centenárias · 2026-12-30 09:14

Espaçamento baseado nas dimensões da copa e do tronco, com exclusão dos marcadores e corredores.

## 01.7A · CP07 · Marcos · 2026-12-30 09:14

Usar clareiras naturais selecionadas antes do povoamento. A cavidade é cenográfica.

## 01.7A · CP08 · Árvore Ancestral do Nômade · 2026-12-30 09:14

Preservar a silhueta do tronco envelhecido. A base com cavidade foi usada como um marco distinto no leste.

## 01.7A · CP09 · Distribuição · 2026-12-30 09:14

Seed 12001701. Os 1.271 troncos anteriores, gramíneas, lago e pedras mantêm suas posições.

## 01.7A · CP10 · Colisões · 2026-12-30 14:14

Ativação a 70 m com saída a 87 m, camada 4 e reutilização independente das trocas visuais. Colisões 01.7 preservadas.

## 01.7A · CP11 · Flores e frutas · 2026-12-30 14:18

Frutos em escala natural com pedúnculo, ancorados em vértices dos galhos. Apenas no LOD próximo e sem lógica de inventário. Preservados shrub_03 e weed_plant_02 da 01.7.

## 01.7A · CP12 · Otimização · 2026-12-30 14:18

Evitar a reconstrução de um único corpo composto com milhares de formas. Restringir os efeitos das trocas de perfil aos lotes visuais. As 65 variantes incluem 59 modelos arbóreos, quatro arbustos e dois troncos.

## 01.7A · CP13 · Testes e capturas · 2026-12-30 14:21

O comparador mantém as capturas diretamente do Godot. A revisão corrigiu o desalinhamento de pivôs dos pacotes, as transições de casca e a obstrução de enquadramentos. A importação de teste usa o modo de recuperação para isolar o editor externo.

## 01.7A · CP14 · Documentação e entrega local · 2026-12-30 23:49

A lista da 01.7A mantém os 25 originais previstos. O inventário separado registra os 76 arquivos adicionais encontrados localmente sem extração, autorização de uso ou incorporação. Mantida a alteração externa que habilitou o editor Thais World. Nenhum push executado.

## 01.8 · CP01 · Diagnóstico · 2026-12-31 00:12

Reutilizar as bibliotecas 01.6.1, 01.7 e 01.7A com as duas correções do editor. Inspeção do ZIP 01.6 em memória.

## 01.8 · CP02 · Solo e rochas · 2026-12-31 00:15

Reutilizar as 13 camadas PBR e os mapas OpenGL. Sem tesselação ou edição das superfícies físicas. O cálculo de copa é regional, com envio da textura de 600 × 500.

## 01.8 · CP03 · Vegetação · 2026-12-31 00:16

Reaproveitar as malhas e instâncias da floresta. Pinhas, seixos, galhos e cogumelos são geometria original com posições calculadas na base LOD0.

## 01.8 · CP04 · Lago · 2026-12-31 00:18

Plano a 25,26027 m. A camada 19 fica fora da câmera refletida. Clipping por descarte nos materiais locais, intervalo adaptativo e ambiente na distância. Não há alteração de água física.

## 01.8 · CP05 · Atmosfera e luz · 2026-12-31 00:19

Preservar os quatro horários anteriores e inserir a noite durante a visita. A luz original é restaurada na saída. A névoa usa o espalhamento volumétrico real do Forward+.

## 01.8 · CP06 · Partículas e pós-processamento · 2026-12-31 04:49

Emissão limitada por bioma, hora, distância e orçamento. Uma luz local da fogueira e ausência de luz individual nos vagalumes. Limitar brasas à altura da fogueira após inspeção.

## 01.8 · CP07 · Editor e persistência · 2026-12-31 04:57

A edição por ID desativa a instância, os segmentos físicos e os triângulos de raízes associados na cópia em memória. A prévia limita grama por distância e dispensa o jogo, as partículas e o espelho. A escrita continua explícita e protegida por backup.

## 01.8 · CP08 · Otimização, validação e entrega local · 2026-12-31 10:25

Manter SDFGI experimental após a medição do custo. Reduzir tufos por célula nos perfis inferiores, usar histerese nas árvores e corrigir as faces verticais das rochas com triplanar. Preservar os registros da interrupção Vulkan e da nova execução com teto de 45 FPS somente no teste do Alto.
