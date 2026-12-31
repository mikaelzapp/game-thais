# Limitações verificadas · 01.7A

- O interior da Fenda é cenográfico. Os perfis físicos aproximam a base e as raízes grossas. A validação de espaçamento considera os raios na base dos troncos. A medição das raízes usa pontos amostrados e a envoltória das pedras.
- O último LOD usa uma vista por exemplar. O contorno pode mudar ao trocar de direção ou de nível. O percurso medido de 14,7 s teve pico de 26,54 ms. Os resultados são locais e não cobrem uma sessão longa ou um executável exportado.
- Uma mudança externa durante a fase habilitou o plugin Thais World no project.godot. O editor headless com plugins ativos registrou EditorDock e DPITexture retidos ao encerrar (docs/01_7a/editor.log). A importação isolada com --recovery-mode terminou limpa. A causa interna do aviso do editor permanece fora do escopo da ilha. O Godot Forward+ em jogo e a galeria terminaram sem erros. O arquivo de projeto e o plugin foram preservados.
- A nuvem sem faces do carvalho de 200 anos permanece apenas no acervo local. A expansão depende dos mapas locais importados. Os IDs de fruta são estáveis para a disposição salva.

---

# Limitações verificadas · 01.7

Em 1080p na RTX 4050 Laptop, as médias das quatro câmeras caíram de 17,7% a 29,1%. No voo curto a média caiu de 228,5 para 137,7 FPS, com p99 de 28,21 para 16,78 ms. Cada medição tem uma passagem. Outras GPUs, exportação, sessões longas e custo de partida a frio ficaram fora da avaliação. O LOD muda por distância e pode ser perceptível em movimento. As colisões usam cilindros e envoltórias convexas. O reflexo do céu é aproximado. [Medições e metodologia](NOMADE_BENCHMARK_01_7.md).

---

# Limitações verificáveis · 01.6.1

- As raízes vêm de digitalização aberta e as flores distantes têm malhas muito simples. A troca de LOD pode ser perceptível. A conferência física cobre as 354 âncoras de árvores e 27 amostras de grama.
- No perfil Ultra, o p95 mediano das coníferas foi 19,26 ms, acima do intervalo de 16,67 ms de 60 FPS. Os [ensaios](NOMADE_ASSET_BENCHMARK.md) medem câmeras fixas com GPU compartilhada.
- A execução validada usa arquivos soltos no editor e no projeto Godot. Uma exportação PCK precisa preservar os arquivos lidos diretamente para conferir hashes. Essa modalidade não foi testada.
- Um hash identifica alterações em relação aos recibos disponíveis. A origem dos 12 ZIPs locais está documentada pelos recibos e arquivos extraídos. Os ZIPs originais desses 12 modelos não acompanham a pasta.
- Os bloqueios antigos de DNS e de ausência de Blender e Godot foram resolvidos nesta máquina. Consulte o [registro](NOMADE_01_6_1_PROGRESS.md).

---

## Histórico de desenvolvimento

# 01.5.1 — Pendências
Log comprova consulta a malha vazia, não a causa exata da criação. Alterada a construção e adicionada recuperação; confirmar no Godot que nenhum fallback é necessário em operação normal e que não há novos erros de mesh. Se fallback ocorrer, registrar primeiro erro completo. Mais densidade pode reduzir FPS, e o alcance efetivo depende das cotas. Máscaras conservadoras preservam praias, água e reservas. Aparência do solo e transições não verificadas graficamente.

# Limitações 01.5
- Sem Godot local e sem acesso de rede para instalar o binário: GDScript/shaders, buffer MultiMesh, raycasts, física, pincel persistido e FPS pendentes. O teste Python é referência numérica, não execução GDScript. O FPS anterior de 164 não comprova a nova revisão.
- A subdivisão de terreno é coplanar: multiplica triângulos próximos sem inventar alturas. Não muda a silhueta das montanhas nem suaviza curvas macrogeográficas do raster. Para relevo realmente mais denso é necessário novo snapshot e rebake de hidrografia/vegetação/colisões. A rocha decorativa próxima, ao contrário, possui vértices projetados que modificam sua forma.
- Grama aparece junto ao solo e pode levar alguns segundos para preencher a vizinhança; alta velocidade de voo cancela jobs fora do raio. Células podem apresentar transição de LOD perceptível, sem crossfade. Quotas limitam o alcance real; densidade anunciada é candidata, não cobertura medida do mapa inteiro. Reservas, costas baixas, encostas e margem hídrica permanecem sem tapete. As raízes são validadas, a largura de lâminas pode cruzar margens em centímetros.
- Grama-tapete não tem colisão própria; pinta em runtime, não no editor. Arquivo de pintura local separado. K limpa só o tapete; o material e tufos antigos continuam. U pressupõe câmera parada, resolução e presets iguais, filas zeradas para comparação.

# Limitações 01.4
- Sem Godot local: compilação GDScript/shaders, raycast físico, FPS, memória e pincéis em execução pendentes. Os avisos PNG foram tratados no código; ainda não confirmados no motor. Exportação PCK não testada (JSON/BIN precisam inclusão).
- A máscara seca é conservadora; áreas reservadas, gelo, lava, penhascos e costas muito baixas continuam sem micrograma. O centro do Nômade é reserva, não falha. O pincel K não apaga a flora anterior. Não há pincel visual no editor, somente comandos de inspeção; pinturas são locais ao usuário.
- A primeira leitura do índice de uma ilha e criação de um setor podem causar picos de frame; limites e distâncias ajustáveis. Quatro ilhas sem camada nova por direção geológica. Cavernas e trechos secos de rios seguem limitações anteriores.

# 01.3 — Pendências de ambientação
- Godot indisponível aqui. Os shaders, mistura de transparências, tonalização, aparência e FPS exigem teste Forward+. Profundidade da água depende do buffer de geometria opaca, não representa simulação física; água/cachoeira/lava e nuvens podem ter artefatos de ordenação. Espuma é aproximação de margem por profundidade e só aparece perto do observador.
- As névoas celestes são planos semitransparentes estilizados, não nuvens volumétricas; B desliga. Não modificam o terreno. SSAO pode reduzir FPS; qualidade Baixa desliga SSAO e névoa.
- Não substituímos modelos 3D nem criamos novas texturas PBR de terreno nesta revisão: escala, transição e sombreamento foram ajustados. Flora mantém geometria estilizada anterior. Sem captura gráfica não é possível comprovar o ganho estético.

# Limitações / problemas conhecidos
- Sem execução do Godot nesta máquina, logo não há garantia de ausência de erros GDScript, shader, física ou renderização. Validação local é obrigatória.
- Cavernas, minas, subterrâneos, arcos/ponte de pedra, recifes e cristais tridimensionais são reservas ou pendências, não geometrias navegáveis implementadas. Sem dragões, NPCs e gameplay definitivo.
- Vegetação 01.2: 18 modelos provisórios e 8 simplificados; sem física individual, coleta ou animação de gameplay. A aparência, desempenho e transições ainda não foram confirmados no Godot. Biomas em dados; materiais refinados em 01.1 por altura, inclinação, umidade estimada e margem hídrica. Temperatura espacial detalhada e clima dinâmico ainda pendentes; neve do Reino ajustável no JSON e não ligada à campanha.
- Oceano tem superfície visual e fundo plano -400m, margens batimétricas variam nas grades das ilhas; não há colisão oceânica global, correnteza, natação ou simulação hídrica. Em 01.1 água recortada pelo triângulo do LOD correspondente; sete lagos muito rasos (<~1.2 m de profundidade potencial), 89 de 2008 amostras centrais dos rios não molhadas segundo o cálculo offline (incluindo transições à costa; não prova descontinuidade visível em cada amostra). Teste de conectividade hidráulica e revisão visual pendentes. Cachoeiras geométricas em quatro ilhas; colisão com outros objetos e espuma não validadas. Lava em duas caldeiras, rios de lava pendentes.
- Sem neblina volumétrica localizada ou nuvens realistas, editor gráfico completo, teste de navegação de barco, benchmarking, culling por oclusão e cache de malhas nativas persistido. Marcadores runtime ajustáveis via JSON. Usuário relatou 164 FPS na versão anterior, ainda sem medição controlada nesta revisão.
- A malha marítima inclui área submersa dentro das dimensões prescritas; a terra seca é menor. As altitudes máximas reais são documentadas, com desvios após escultura de até ~4.3%. A versão de 168 ilhas não está embutida, permanece no projeto anterior.

- 01.2: Quotas podem reduzir densidade e a vegetação aparece apenas quando os chunks substituem o proxy. LOD3 sem plantas; troca de LOD não tem crossfade. As raízes são validadas, não toda a extensão das copas ou interseção entre modelos. Não há vegetação subaquática. Shaders usam normais aproximadas por projeção no plano tangente; teste gráfico é obrigatório.

## Atualização 01.6 — Nômade
01.6: sem executável Godot e rede DNS indisponível neste ambiente. Texturas 1024² originais procedurais, não fotogrametria; sem compressão GPU dedicada nos arrays, custo estimado de memória relevante. Folhas alpha scissor podem causar overdraw; sem impostor arbóreo LOD3 novo. Árvores novas conservam posições antigas e usam raízes enterradas: aparência de toda a raiz em encostas ainda requer inspeção. A máscara ecológica é aproximada, não simulação botânica. Caverna continua marcador/reserva, não foi escavada. Shader e performance não validados. Nenhuma captura de tela real produzida.


## Complemento 01.6 — ambientCG
ambientCG: sem download real, sem compilação/renderização, sem benchmark ou aprovação; arrays 2K não comprimidos, PCK exige inclusão de arquivos packed e JSON, sem modelos externos ativos.


## Entrega completa — ambientCG local
Três ZIPs do usuário integrados em 1K, perfil parcial ativo; restantes materiais 01.6 preservados. Veja `docs/NOMADE_AMBIENTCG_LOCAL.md` (ou `NOMADE_AMBIENTCG_LOCAL.md` dentro de docs). Esta atualização sucede as notas anteriores de ausência de assets. Testes gráficos pendentes.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: zero GLBs externos processados, pipeline Blender/GLTF e GDScript/shaders não executados; qualidade de silhuetas/raízes, variantes, atlas, LOD3 impostor, comparação integral, captura, FPS e isolamento runtime não comprovados. A base anterior continua visível até importação.

## 01.8 · Nômade

O espelho planar é local ao lago principal. Seu plano de recorte depende dos shaders participantes, e objetos externos sem esse trecho podem surgir no espelho. A transição de impostores distantes e as mudanças de silhueta dos LODs podem ser perceptíveis em voo rápido. O deslocamento de pedras é visual e pode divergir até 5,3 cm da forma de colisão preexistente. O relevo e os volumes de água do mundo continuam originais.

O editor não simula partículas ou reflexões planares. Câmeras com zoom distante usam uma amostra reduzida de vegetação. Os anéis protegidos operam sobre o centro dos objetos. Um objeto muito grande pode ultrapassar a borda de uma região. A alteração de árvores manuais corrige máscaras regionais e não gera novos sistemas de raízes ou pontos de fruta. O arquivo de índices de raízes depende da biblioteca 01.7A preservada.

Os feixes de sol são sutis sob copas fechadas e a leitura das folhas em queda depende do instante capturado. O ensaio de estabilidade no Médio começou antes dos ajustes finais e compartilhou o equipamento com validações funcionais. Não extrapolar a medição para outras GPUs. Veja os tempos p95 e p99 em [medições](NOMADE_GRAPHICS_BENCHMARK.md).

### Interrupção Vulkan durante a exploração em Alto

Na primeira tentativa limitada a 60 FPS, o Godot recebeu VkResult -4 ao aguardar uma fence. O último relatório antes da interrupção marca 630 s. A amostra seguinte marca 741 s e inclui a lacuna sem quadros. A pilha de erro contém nvoglv64.dll e o sistema registrou dois eventos 153 de nvlddmkm. Esses registros não isolam a causa no driver, no motor ou no projeto. O último contador de vídeo do motor antes da lacuna estava em torno de 887 MiB. Não houve alteração de driver, sistema, limites de energia ou registro do Windows. A [tentativa interrompida](01_8/session_2_device_lost.txt) não compõe a série de desempenho. O teto de 45 FPS limita somente a nova exploração em Alto. O jogo e os benchmarks fixos não receberam esse teto.

A repetição no Alto a 45 FPS terminou em 900,003 s. Após o primeiro minuto, o monitor de vídeo do motor variou de 885,08 a 887,06 MiB. Houve um pico de 190,24 ms em um quadro. A repetição comprova funcionamento nessa configuração e não garante a resolução da perda de dispositivo anterior. A última linha do monitor externo inclui o início da captura independente da fogueira após o encerramento do percurso.
