# Floresta ancestral do Nômade · 01.7A

[Comparar as vistas](NOMADE_COMPARAR_01_7A.html) · [Galeria](screenshots/01_7a/gallery/) · [Medições](NOMADE_BENCHMARK_01_7A.md) · [Testes](01_7a/validation.txt) · [Créditos](THIRD_PARTY_ASSETS.md) · [Checkpoints](NOMADE_01_7A_PROGRESS.md)

A expansão acrescenta 1.456 árvores à população de 1.271 da 01.7. As 2.727 árvores correspondem a posições individuais e incluem as mudas. As outras 15 ilhas continuam com as respectivas bibliotecas. O terreno, a água, a grama, as pinturas e as posições da 01.7 permanecem na base. A [comparação de imagens](NOMADE_COMPARAR_01_7A.html) funciona localmente, sem servidor.

## Visita

Abra o projeto pelo INICIAR.bat, selecione o Godot 4.8 e use F5. Aguarde a primeira importação, se necessária. O F10 começa na Ancestral e percorre 15 vistas. O F11 alterna a expansão mantendo a câmera e a 01.7. O manequim de 1,80 m aparece na galeria e na última captura de comparação.

| Ação | Comando |
|---|---|
| Visitar copa, raiz, tronco, fenda, bosque, pomar, lago e demais vistas | F10 |
| Alternar floresta 01.7A | F11 |
| Alternar Reborn e 01.6.1 | F9 |
| Caminhar depois de aproximar a câmera do solo | F2 |
| Qualidade do Nômade | Y |
| Componentes e folhas | C e Shift+C |
| Pontos de inspeção anteriores | I |

Abra **GALERIA_FLORESTA_NOMADE.bat** ou execute [forest_gallery.tscn](../scenes/debug/forest_gallery.tscn) no editor. As setas horizontais trocam o exemplar, as verticais escolhem o LOD, Espaço alterna os pontos de interesse, C mostra colisões e H oculta o painel. Arraste com o botão esquerdo para girar e use a roda para aproximar. A galeria carrega o exemplar de maior altura de cada modelo, com suas raízes adicionais e uma amostra local do terreno. As medidas de copa usam a projeção XZ da malha. A extensão das raízes mede o conjunto adicional, sem incluir a parte já presente no modelo.

![Escala humana na base da Ancestral](screenshots/01_7a/forest/14.png)

## Marcos e composição

Cada unidade corresponde a um metro. As posições abaixo são locais à ilha, nos eixos X e Z. O diâmetro é uma estimativa de seção do tronco. As raízes e ramificações alteram a largura aparente da base.

| Marco | X e Z em m | Altura em m | Diâmetro em m | Forma |
|---|---|---:|---:|---|
| Ancestral do Nômade | −86,5 e −73,5 | 56 | 9,13 | Casca retorcida, ramos abertos e raízes que se estendem até cerca de 15 m |
| Fenda | 178,5 e −33,5 | 52 | 7,59 | Bifurcação da digitalização com uma copa de carvalho |
| Sentinela do oeste | −185,5 e −104,5 | 50,5 | 6,16 | Carvalho inclinado no flanco oeste |
| Carvalho escavado | −147,5 e 105,5 | 44 | 6,42 | Enxerto de copa sobre tronco fotogramétrico |
| Árvore retorcida | −100,5 e −137,5 | 34 | 5,78 | Galhos baixos e silhueta assimétrica |

A Ancestral usa ancient_tree. A base de tree_with_roots_and_cave caracteriza a Fenda. A cavidade é cenográfica e tem colisão fechada. O carvalho de 200 anos contém 4.635.119 pontos sem faces e ficou fora da biblioteca de jogo. Das 69 candidatas, quatro ficaram fora da distribuição, por base deslocada, estação ou semelhança. A galeria inclui 59 variantes de árvores, quatro de arbustos e dois troncos caídos. As espécies se repetem em diferentes exemplares. Consulte a [distribuição por modelo](01_7a/distribution.json).

| Altura da árvore | Abaixo de 2 m | 2 a <5 | 5 a <12 | 12 a <25 | 25 a <40 | 40 a <50 | 50 ou mais |
|---|---:|---:|---:|---:|---:|---:|---:|
| Indivíduos | 569 | 653 | 682 | 649 | 170 | 1 | 3 |

A distribuição mantém a população juvenil já existente. A proporção de centenárias ficou abaixo da referência artística de 15% para reservar espaço para as copas e manter as clareiras. A densidade final equivale a 2,15 vezes a inicial.

## Implementação

- O coordenador Reborn cria a extensão apenas na ilha nomade, seed 12001. O banco verifica os hashes de derivados, mapas, política, posições e atlas. Uma falha de integridade impede a ativação da extensão. O F11 desativa a geometria adicional e suas colisões, preservando os corpos da 01.7.
- A seleção de posições usa seed 12001701, ruído em mais de uma escala, distância da água e dos marcadores, declive, corredores, folga de troncos e projeção de copas. A revisão dos enquadramentos retirou 71 árvores novas da versão do CP09. O menor intervalo horizontal entre os raios de tronco calculados na base foi 0,453 m. A verificação de afastamento usa esses raios e os pontos de plantio. As copas podem se tocar.
- Os troncos digitalizados receberam ajustes de junção, casca e musgo. As posições de exposição dos LODs de origem foram removidas antes da exportação. Há três malhas e um quarto nível com silhueta gerada pelo Godot. As 62 texturas referenciadas e o atlas usam mipmaps e compressão de VRAM. O banco lê o intervalo do LOD no arquivo de cada modelo. A vegetação usa MultiMesh por setor, recorte alfa, vento e descarte pela câmera. A extensão em disco ocupa cerca de 278 MiB em assets/nomade/forest, contando auxiliares de importação.
- O gerador de raízes usa seed 12001705. Há 6.341 trajetórias em 854 bases, com 2.403 ramificações. Cada ponta retorna ao solo e cada bifurcação começa em uma amostra do eixo principal. A altura segue os triângulos do terreno e a envoltória convexa das pedras. O teste verifica 49.465 amostras, incluindo 15 com suporte acima do terreno. As 153 regiões armazenam a geometria compactada, os ramos caídos e 18.540 folhas secas.
- O chão ganhou 6.984 flores, 1.329 samambaias, 660 arbustos da biblioteca anterior, 647 pontos de musgo, 681 conjuntos de raízes e 131 tocos. Somam-se 307 arbustos e 62 troncos caídos da biblioteca nova. A camada anterior mantém shrub_03 e weed_plant_02.
- Os 4.862 frutos usam a origem do pedúnculo em vértices de galhos. As posições e IDs estão em [fruit.json](../assets/nomade/forest/fruit.json). O ID combina a planta e o índice de encaixe. O LOD e a distância de observação preservam os IDs. Uma mudança da distribuição futura deve migrar os IDs antes de implementar salvamento de coleta. Não há inventário ou missão.
- As colisões independem dos LODs. São 5.692 cápsulas de troncos e 6.274 de raízes relevantes. As células entram a 70 m e saem a 87 m do centro horizontal. As formas ficam em grupos de 32 por corpo estático e voltam ao conjunto reutilizável. O preenchimento normal consome até 76 formas por quadro. A submissão de lotes verifica um orçamento de 2,3 ms entre operações. A criação de uma malha individual pode passar desse tempo. O cenário de testes força o preenchimento de cada célula para inspecionar todas as formas. A rota usa os limites normais.

## Verificação

**VALIDAR_FLORESTA_NOMADE.bat** aceita o caminho do executável de console do Godot 4.8 como primeiro argumento. Usa o ambiente Python 3.12 local de 01.6.1 quando presente ou Python do PATH com NumPy, SciPy e Pillow. A inspeção de originais requer os arquivos locais. A opção --require-raw no validador Python exige os 25. O modo --verify-only do BAT confere os logs locais e PNGs presentes sem iniciar outra execução. Os arquivos .log ficam locais. A cópia consolidada desta execução está em [validation.txt](01_7a/validation.txt).

O teste importa recursos sem inicializar plugins do editor. Todas as etapas de imagem, física e desempenho usam Forward+ real. A referência é a mesma cena com a expansão desligada. As duas séries medem o estado após estabilização, com a biblioteca já aberta. Os [102 hashes de capturas](01_7a/screenshots.json) incluem 15 pares de vistas e 72 imagens da galeria. As pastas preview e study são estudos intermediários.

O percurso em 1080p médio atingiu 122,68 FPS, frente a 137,14 FPS na 01.7. O percentil 95 foi 16,18 ms e o percentil 99 foi 20,02 ms. O quadro mais lento levou 26,54 ms. Nenhum quadro passou de 33,33 ms no percurso final. A menor média fixa foi 109,86 FPS perto das raízes. A meta de 60 FPS foi superada em média, com quedas pontuais. O maior valor amostrado nas vistas foi 891,9 MiB de memória de vídeo e 326,8 MiB de memória estática do motor. [Detalhes e método](NOMADE_BENCHMARK_01_7A.md).

A verificação física inclui 12.257 raios nos novos pontos de plantio, todos os 11.966 volumes novos, contato lateral e 24 passos do personagem em uma raiz. A regressão cobriu 17.004 objetos anteriores, as colisões das 1.271 árvores e 1.573 pedras, os 24 casos de LOD de terreno, as pinturas e controles nas outras 15 ilhas. Os 199 arquivos de generated e os 330 da biblioteca Reborn coincidiram com a [referência](01_7a/baseline.json).

## Reconstrução local dos derivados

O jogo já possui os derivados. Para refazer apenas a biblioteca, manter o projeto e o mundo existentes. O processamento usa os originais locais e uma pasta de trabalho irmã nomade_tools_017a. Executar os scripts Python sem -O.

1. Executar tools/import_forest_017a.py e depois tools/stage_forest_017a.py. O primeiro lê os pacotes individualmente e exige correspondência com a política. Os 44 membros dos dois ZIPs island_tree_03 têm o mesmo SHA-256 por membro. O pacote sem sufixo é o único processado. A dupla de rochas mantém a seleção da [01.7](NOMADE_01_7.md).
2. Executar Blender 4.5 em segundo plano com --factory-startup --disable-autoexec --python-exit-code 1 --python tools/blender_forest_017a.py. Depois executar tools/process_forest_017a.py. O cache do Blender compara hash e orçamento da malha.
3. Importar os mapas com Godot --headless --recovery-mode --import. Gerar o atlas gráfico com --rendering-method forward_plus --script res://tests/bake_forest_atlas.gd. Preservar portraits_leaf.png.import ao renovar a imagem e importar novamente.
4. Executar, nessa ordem, tools/bake_forest_017a.py, tools/roots_forest_017a.py, tools/seal_forest_017a.py, tools/gallery_forest_017a.py e tools/credits_forest_017a.py. Rodar a validação. Nenhum desses passos requer GERAR_MUNDO.
5. Conservar [créditos](THIRD_PARTY_ASSETS.md) e condições de atribuição dos GLBs na distribuição. Os brutos de novos_assets permanecem ignorados. Antes de qualquer publicação, revisar limites vigentes de arquivos, cota de LFS e licenças. Nenhuma publicação integra este fluxo.

## Acervo adicional encontrado na retomada

A política 01.7A contém os 25 originais especificados. O diretório também contém 19 GLBs e 57 ZIPs fora dessa relação. O [inventário separado](01_7a/unlisted.json) guarda SHA-256, tamanho, entradas dos ZIPs e metadados de cena disponíveis. A opção --unlisted de tools/import_forest_017a.py produz esse registro sem extrair arquivos ou alterar a política. Os 76 itens permaneceram fora do jogo e da atribuição de licenças dos derivados. Qualquer uso futuro depende de seleção explícita e conferência de licença. O Git ignora os 101 brutos e mantém novos_assets/.gdignore.
