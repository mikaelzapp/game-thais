# Ilha do Nômade — visual 01.6

## Auditoria e implementação
A base 01.5.1 tem 6 chunks para nomade. Limitações observadas no código: texturas procedurais de 512px, árvores e tufos geométricos simples, variações dependentes de poucas espécies, orçamento compartilhado. A nova biblioteca usa recursos próprios, selecionados pelo ID e hashes da base. Não se trata de novo projeto nem de remodelagem física da ilha.

## Materiais
13 camadas: terra seca, úmida, floresta, grama, musgo, raízes, cascalho, folhas, areia seca e molhada, rocha, rocha musgosa e lama. Cada camada e a casca usam dois RGBA 1024²: albedo/altura e normal RG/rugosidade/oclusão. Normal derivada da altura. Arrays com mipmaps, mistura por altura, altitude, inclinação, umidade e máscara ecológica; triplanar rochoso e variação macro/micro. Sem deslocamento. 1024² escolhido em vez de 2048² por memória; não são texturas fotográficas.

## Gramíneas e floresta
Camada A preserva lâminas 1,8–4,5 cm do tapete 01.5.1, com material local e variação de cobertura. B 5–15 cm, C 15–30 cm, D 30–55 cm; 8 variantes de gramíneas com três LODs. Substituem instâncias anteriores, em vez de somar sistemas independentes. Quatro pinheiros e quatro carvalhos com 3 LODs, galhos, raízes e cartões de agulhas/folhas alpha scissor. Posições das árvores anteriores preservadas, variação determinística. Três rochas com dois LODs, folhas caídas, gravetos, pinhas. Outras espécies originais continuam. Sem novos colisores ou recursos coletáveis. A máscara ecológica combina proximidade de floresta, rochas, reservas e umidade.

## Controles
N: original/novo. C: completo, somente solo, somente grama, somente árvores, somente detalhes. Shift+C: cartões de folhagem ligados/desligados (não equivale a substituir somente a folhagem pelo modelo antigo). Y: Baixa/Média/Alta/Ultra exclusivamente local. I: 10 pontos de inspeção reais. R: captura PNG real; diretório docs/screenshots/01_6 quando gravável, fallback user://. U: benchmark 10s. L/G/O/J/K/P/H/F2/F3 e demais controles originais mantidos.

## Segurança e aprovação
Não executar GERAR_MUNDO.bat. Sem mutação de snapshots, água, marcadores, material compartilhado ou pincéis. Original disponível por N ou ZIP de rollback. O teste offline não prova isolamento runtime, visual, FPS ou compilação. Nenhuma captura foi gerada. Sem novos impostores LOD3, novos modelos de todas as espécies, ou compressão GPU dedicada dos arrays. O visual final requer aprovação no Godot real.


## Complemento 01.6 — ambientCG
Complemento ambientCG: novos mapas opcionais ligados aos mesmos slots e máscaras, sem alterar a geometria. Guia NOMADE_AMBIENTCG.md.
