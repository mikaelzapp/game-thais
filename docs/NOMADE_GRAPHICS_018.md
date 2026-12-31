# Nômade · Revisão gráfica 01.8

## Diagnóstico da base

O ponto de partida local é o commit 2741aca com a FOREST 01.7A CP14 e o plugin Thais World Editor ativo. A árvore de trabalho estava limpa. A referência de integridade está em [baseline.json](01_8/baseline.json). A auditoria local leu os manifestos e conferiu o tamanho das 101 fontes em novos_assets contra os [25 arquivos da seleção](01_7a/inventory.json) e [76 itens externos](01_7a/unlisted.json). Os brutos continuam fora do jogo. Os 17 IDs da 01.6.1, os 10 da 01.7 e as 65 variantes aprovadas da 01.7A têm seleção, processamento e verificações próprios. Não há placements.json na referência local. A integração deve preservar esse arquivo quando presente.

O Thais_01_6.zip local tem 673 entradas. A inspeção em memória encontrou o visual_manager.gd da 01.6 com mapa de 300 × 250, acumulação por cone e copa, raio por escala e bordas quebradas por ruído. O shader de folhas compensava cobertura alfa por nível de mipmap e usava oclusão e transmissão. Essa implementação antiga não existe como gerenciador na base atual. A 01.6.1 oferece duas matrizes de 13 camadas PBR e o mapa de sombra antigo. A 01.7 conserva blocos de grama com quatro níveis, normais OpenGL, ARM, MultiMesh, mapeamento triplanar e água transparente que simulava o reflexo por cor. A 01.7A adiciona 1.456 árvores às 1.271 existentes, raízes regionais, 4.862 pontos de frutas e colisões reutilizáveis. O mapa antigo não conhece todas as copas novas.

O plugin alfa usa malhas simplificadas de 01.7, terreno por cor de vértice e água plana. Os hotfixes em store.gd e catalog.gd convergem em Store.record_transform. O controle de edições usa esquema 1, hash de snapshot, arquivo temporário e backup. A camada de edição é independente de generated e dos pincéis user://. A referência do editor foi capturada renderizando o próprio painel e seu SubViewport, sem abrir outra cópia do projeto no editor.

## Integração

A cena de inspeção continua sendo o ponto de entrada. O nó Graphics018 é criado pela extensão Reborn somente quando a cadeia de bibliotecas do Nômade v001 está íntegra. A conferência dos cinco arquivos derivados ocorre antes da ativação. Um erro de abertura conserva a versão anterior. F12 desliga a camada, Y percorre os cinco perfis e P troca o horário. A revisão [dos arquivos locais](01_8/inventory_check.txt) confirmou o SHA-256 das 101 fontes, somando 12.822.265.878 bytes. Nenhum download é necessário em tempo de execução.

### Solo, copas e geologia

* O processador local usa semente 120018. O mapa de terreno tem 600 × 500 amostras com umidade, inclinação, exposição e exclusão por hidrografia, litoral ou reserva. A distância à água parte dos triângulos de hidrografia LOD0 rasterizados a 25 cm. Há 2.727 copas e 1.843 pedras indexadas. O mapa dinâmico armazena coníferas, árvores de folhas largas, cobertura acumulada e presença de rochas.
* Árvores e pedras manuais participam da mesma máscara. Na edição são refeitas as regiões de 24 m atingidas pelas pegadas antiga e nova. A textura RGBA de 1,2 MB é reenviada integralmente quando houve mudança. As antigas sombras fixas do terreno cedem lugar ao novo mapa durante o uso do perfil. A malha física permanece a mesma.
* O shader do solo reutiliza as 13 camadas PBR, a vegetação rasteira Reborn, os mapas OpenGL e a separação entre cor sRGB e dados lineares. Mistura por altura, umidade, cobertura, inclinação e exposição, triplanar nas encostas e POM local com 8 ou 14 passos. O parallax desloca coordenadas de leitura. O relevo físico não muda. As agulhas usam um canal periódico de traços, bordas perturbadas por ruído e uma camada de folhas e material orgânico. Os 7.725 pontos de pinhas, seixos, galhos e cogumelos estão agrupados por células de 16 m.
* A biblioteca de ruído combina campos periódicos filtrados, gradientes para ondas, ruído de valor tridimensional, FBM, deformação de domínio e Voronoi aproximado com oito células. Simplex, Perlin adicional e uma nova distribuição blue noise não foram necessários para esse conjunto. A distribuição de árvores anterior e suas identidades ficam intactas.
* A rocha sofre deslocamento de vértices com queda por distância e pela altura da base, até 5,3 cm. Microfissuras, estratificação, erosão, musgo, líquen e umidade usam as texturas originais e máscaras procedurais. O detalhe próximo combina parallax, normais de textura e derivadas da face. A colisão convexa existente é preservada. A deformação não depende de tesselação e não abre fendas físicas na malha.

### Vegetação e interação

Os bancos existentes mantêm malhas, pivôs, texturas comprimidas com mipmaps e materiais compartilhados. As folhas usam recorte alfa por distância, dupla face, luz transmitida por BACKLIGHT, tonalidade seca, rugosidade e oclusão. A biblioteca oficial usa os mapas disponíveis. No atlas de copas sem normal dedicado a variação vem das derivadas da luminância. Optou-se pelo recorte sem forçar MSAA ou alpha-to-coverage no projeto inteiro.

O orçamento de grama incide sobre 896.825 tufos potenciais com quatro malhas. A grama recebe rajadas, variação por lâmina e um afastamento visual próximo do explorador. Não há corpos físicos por haste. A exclusão por máscara encurta e enterra as lâminas nos locais bloqueados. As sombras próximas combinam oclusão nas raízes, SSAO e sombras das copas. As lâminas não projetam milhares de sombras individuais.

A histerese atua nas duas bibliotecas de árvores. A FOREST mantém setores de 96 m e impostores no LOD3. Os lotes Reborn continuam agrupados por modelo e nível entre os objetos selecionados por distância. O editor divide também por setor. A fila da floresta dispõe de 2,3 ms para trabalhos incrementais e a da grama de 2,1 ms. Um trabalho individual pode ultrapassar esses orçamentos. A floresta mantém seu conjunto de colisões reutilizáveis e pontos de frutas.

### Água

O lago usa a malha de água doce original. O shader lê a profundidade opaca, refrata com rejeição na silhueta e atenua a luz por canal segundo uma exponencial da profundidade. A turbidez modifica a absorção e a fração de luz espalhada internamente. É uma aproximação explícita de transmissão em material transparente. A contribuição luminosa do fundo é reconstruída pela projeção inversa e recebe cáusticas animadas por dois campos de ondas, incidência solar e profundidade. A espuma acompanha a margem e a interação gera um anel expansivo e gotas.

O espelho usa outro SubViewport no mesmo mundo, com câmera refletida em y = 25,26027 m. A camada exclusiva da água é retirada da máscara de visibilidade da câmera refletida para prevenir recursão. O recorte abaixo do plano ocorre nos shaders locais elegíveis e não equivale a um plano oblíquo aplicado a todos os objetos do mundo. O alcance da câmera refletida é 215 m. A distância à bacia, a visibilidade do centro, a posição acima da superfície e a qualidade condicionam cada atualização. A frequência cai com a distância e com a câmera parada. Fresnel e um termo ambiental completam as bordas. Veja a [imagem do espelho](screenshots/01_8/after/mirror.png).

### Luz e efeitos

O ambiente da câmera é duplicado localmente. A saída restaura o ambiente, os parâmetros direcionais e os horários originais. Seis volumes recebem campos de densidade animados. O espalhamento anisotrópico da luz direcional sob sombras das copas cria os feixes. O resultado varia com a abertura da floresta e a direção da câmera. As capturas adicionais [na mata](screenshots/01_8/lighting/18.png) e [entre abetos](screenshots/01_8/lighting/21.png) mostram melhor a contraluz do que a câmera pareada voltada para o tronco.

Filmic, contraste e saturação por perfil de luz preservam o HDR interno. O glow por limiar destaca superfícies emissivas. A exposição fica estável em cada horário, sem LUT adicional ou autoexposição. O conjunto de nove emissores GPU é reutilizado para fumaça, brasas, chama, vagalumes, folhas, gotas, insetos, pólen e matéria orgânica. Há uma luz pontual na fogueira. Sua representação visual não tem colisão nem altera a reserva. A dissipação das partículas usa idade e distância, sem colisão física individual com o terreno.

## Reproduzir e revisar

- [Guia de configurações](GRAPHICS_SETTINGS.md), [editor](WORLD_EDITOR_GUIDE.md) e [comparador](NOMADE_COMPARAR_01_8.html).
- [Resultados](NOMADE_GRAPHICS_TESTS.md), [benchmark](NOMADE_GRAPHICS_BENCHMARK.md), [checkpoints](NOMADE_GRAPHICS_PROGRESS.md) e [lista de arquivos](01_8/files.txt).
- Para o jogo bastam os recursos locais e o Godot. As validações offline usam Python 3.12 com NumPy, SciPy e Pillow do ambiente existente. Os scripts opcionais tools/bake_graphics_018.py e tools/index_018.py reconstroem apenas campos auxiliares e o índice de raízes a partir das bibliotecas aprovadas. Não execute esses processadores para jogar nem para editar manualmente. Nenhuma fase desta revisão exige gerar mundo, reprocessar originais ou instalar outro pacote comercial.

### Custo da iluminação indireta

Na mesma câmera interior, Ultra atingiu 59,64 FPS e Ultra com SDFGI atingiu 53,51 FPS. A segunda execução consumiu mais 363,6 MiB no contador de vídeo. A redução de 10,3% dessa média e o uso adicional de memória fundamentam o padrão desligado. Essa única amostra não representa todas as regiões ou condições climáticas.

## Resultado local

A checagem consolidada confirmou as 16 ilhas e o isolamento dos efeitos, a restauração do ambiente, colisões, frutas, edição, máscaras e evidências pareadas. As médias nos três pontos fixos foram 205,51, 87,84, 76,98, 60,01 e 55,52 FPS de Baixo a Cinemático. A exploração de 15 minutos passou no Médio e na repetição do Alto com teto de 45 FPS. A tentativa inicial do Alto a 60 FPS teve perda de dispositivo Vulkan. Os [limites de estabilidade](KNOWN_ISSUES.md) permanecem registrados. Não houve push nem geração de mundo.
