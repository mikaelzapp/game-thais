# Nômade · Fase 01.6.1

A ilha `nomade` usa a seed 12001, os seis chunks de v001 e a biblioteca de 17 IDs. Os três materiais de solo e os 14 modelos estão ativos no Godot 4.8 Forward+. [Comparar as capturas](NOMADE_COMPARAR_01_6_1.html) · [Medições](NOMADE_ASSET_BENCHMARK.md) · [Registro de execução](NOMADE_01_6_1_PROGRESS.md) · [Origens e triângulos](NOMADE_ASSETS_LICENSES.md) · [Reprodução](NOMADE_ASSET_IMPORT.md).

## Inspeção

Abra `INICIAR.bat`, selecione o executável do Godot 4.8 se necessário e pressione F5 após a importação. Use **I** para visitar os dez pontos do Nômade. Espere as filas esvaziarem em F3 antes da comparação.

| Tecla | Efeito |
|---|---|
| F8 | Alterna os modelos 01.6.1 e 01.6 na mesma câmera, mantendo o solo PBR. |
| N | Alterna o visual de referência 01.5.1 e a variante local selecionada. |
| C / Shift+C | Percorre os componentes locais ou alterna a folhagem das copas. |
| Y | Percorre os quatro perfis de qualidade do Nômade. |
| F2 / F3 | Alterna movimento físico e diagnóstico, respectivamente. |
| L / G / V | Alterna tapete, tufos e vegetação. |
| P / H | Muda a luz ou alterna o modo de fotografia. |
| U / R | Mede dez segundos ou grava um PNG sem interface. |

## Solo e grama

O shader de terreno combina Grass004 na grama, Ground078 em floresta e solo seco, Ground110 em seixos e umidade. Ground078 repete o eixo de 512 pixels no array de 1024². Os demais materiais e a geometria vêm da base local. A mistura usa a máscara ecológica, a sombra ao redor dos troncos e a transição de cobertura. A altura do material influencia a aparência. O terreno físico continua igual.

A Bermuda usa tufos com largura de referência de 23 cm. Em cada célula de 4×4 m as grades têm 20, 10 ou 5 pontos por eixo antes de aplicar máscaras, pintura, reservas e orçamento. A contagem do tapete representa instâncias de tufos. Os dois capins médios, musgo, dente-de-leão, duas flores, samambaia, arbusto, raízes e toco seguem os registros de vegetação e micrograma existentes.

## Árvores e desempenho

A posição de cada árvore determina de modo reprodutível se o visual é pinheiro, abeto ou muda. Os registros de pinheiro e carvalho, as interações e a colisão da base são preservados. As alturas de referência são 8 m, 7,5 m e 2,4 m antes da escala do registro. O Blender lê os objetos selecionados, recupera UVs, simplifica troncos e galhos e amostra a copa original por área para orientar planos com recortes do atlas. As malhas têm pivô na base.

O planejador arredonda a posição da câmera em passos de 8 m. Reserva o custo do LOD3 para todas as âncoras ativas e prioriza as mais próximas para receber mais detalhe. O LOD do terreno e o orçamento podem antecipar uma transição. O último nível continua sendo uma malha simplificada. As distâncias em metros e os limites de triângulos vêm de [quality_profiles.json](../resources/nomade/quality_profiles.json).

| Perfil | Fim do LOD0 | Fim do LOD1 | Fim do LOD2 | Limite para árvores |
|---|---:|---:|---:|---:|
| Baixa | 0 | 65 | 140 | 270.000 |
| Média | 46 | 126 | 235 | 880.000 |
| Alta | 74 | 170 | 290 | 1.460.000 |
| Ultra | 110 | 225 | 360 | 2.300.000 |

Cada modelo tem quatro GLBs de uma malha, com 57 mapas compartilhados entre os LODs da biblioteca. Os mapas usam mipmaps e compressão de VRAM. A simplificação automática adicional foi desligada. A folhagem recortada usa vento e materiais próprios. As instâncias são agrupadas por malha e nível com MultiMesh.

## Isolamento e alcance da validação

O carregamento confere o perfil de solo e os hashes dos mapas. A biblioteca exige 17 IDs, quatro níveis por modelo, hashes dos GLBs e PNGs, importação válida, materiais e triângulos compatíveis. Se a validação falhar, a biblioteca de modelos fica desativada. As fontes Blend estão isoladas da importação do Godot. O jogo não baixa arquivos.

- [Integridade](01_6_1/integrity.log) verificou 391 arquivos protegidos, entre eles os 177 arquivos gerados. Os 56 GLBs passaram nas verificações de UV, normais, áreas, altura e orçamento.
- [Forward+](01_6_1/runtime_final.log) verificou 24 combinações de chunk e LOD, quatro reservas, 354 âncoras de árvores e 27 amostras de grama. O teste também comparou um chunk em cada uma das outras 15 ilhas antes e depois da troca visual.
- [Capturas](01_6_1/evidence.log) confirmaram câmera, luz, resolução, modos e filas nas 14 posições. A série inclui 20 passos de movimento físico. O vento continua animado entre os quadros.
- A malha de raízes deriva de uma digitalização aberta. Em vistas rasantes podem aparecer bordas e o LOD distante simplifica flores e copas. Os testes de contato cobrem as âncoras e as amostras registradas. A avaliação artística de todos os ângulos permanece subjetiva. A entrega é do projeto Godot editável. Não houve teste de exportação PCK.
