# Desempenho do Nômade · 01.6.1

Godot Engine v4.8.stable.official.6b1d9928d · NVIDIA - NVIDIA GeForce RTX 4050 Laptop GPU

Medição local em 29/12/2026 com Ryzen 7 7735HS, 16 GB de RAM e RTX 4050 Laptop de 6 GB. Havia outra sessão do jogo e um editor abertos. A GPU era compartilhada. Os resultados dependem da carga do sistema.

Forward+ em Vulkan, 1920×1080, janela sem bordas, VSync desligado e qualidade global média. A referência usa os modelos 01.6 com o mesmo solo PBR do Nômade e qualidade local média. O perfil local muda apenas na série de coníferas. As medições usam a cena de inspeção com câmera fixa e HUD oculto.

Foram validadas 33 amostras, 42084 quadros e 330.16 s medidos. Cada combinação teve três ensaios de pelo menos 10 s após a estabilização das filas e um segundo de aquecimento. Câmera e luz coincidem por ponto. As quatro filas estavam vazias nos dois extremos de cada medição.

## Tempo entre quadros

Cada ensaio divide os quadros pelo tempo real transcorrido. Os tempos usam o intervalo entre sinais de fim de desenho. As três últimas colunas resumem as três execuções pela mediana. O p95 é expresso em milissegundos por quadro.

| Vista | Perfil | FPS 1 | FPS 2 | FPS 3 | FPS | p50 ms | p95 ms |
|---|---|---:|---:|---:|---:|---:|---:|
| Coníferas | 01.6 + PBR | 112.0 | 106.5 | 101.3 | 106.5 | 8.89 | 11.67 |
| Coníferas | Baixa | 142.1 | 146.0 | 142.7 | 142.7 | 6.60 | 8.72 |
| Coníferas | Média | 111.7 | 111.4 | 106.4 | 111.4 | 8.54 | 10.85 |
| Coníferas | Alta | 91.2 | 96.4 | 95.6 | 95.6 | 10.40 | 12.47 |
| Coníferas | Ultra | 86.0 | 87.7 | 88.2 | 87.7 | 11.28 | 19.26 |
| Clareira | 01.6 + PBR | 128.1 | 127.4 | 126.8 | 127.4 | 7.85 | 9.04 |
| Clareira | Média | 156.2 | 148.5 | 152.8 | 152.8 | 6.46 | 7.48 |
| Lago | 01.6 + PBR | 114.8 | 116.4 | 113.9 | 114.8 | 8.45 | 10.21 |
| Lago | Média | 119.7 | 119.6 | 117.5 | 119.6 | 8.15 | 9.92 |
| Panorama | 01.6 + PBR | 168.6 | 171.7 | 171.0 | 171.0 | 6.18 | 6.80 |
| Panorama | Média | 186.0 | 167.1 | 175.3 | 175.3 | 5.90 | 6.42 |

## Renderização e memória

Medianas dos contadores globais do Godot ao fim de cada ensaio. Primitivas renderizadas podem incluir múltiplas passagens. A RAM estática mede alocações monitoradas pelo motor. A referência mantém o banco carregado para a alternância F8.

| Vista | Perfil | Draw calls | Primitivas | Chunks | VRAM MiB | RAM estática MiB |
|---|---|---:|---:|---:|---:|---:|
| Coníferas | 01.6 + PBR | 1113 | 2568370 | 718 | 436.1 | 231.7 |
| Coníferas | Baixa | 881 | 1018532 | 718 | 430.6 | 213.2 |
| Coníferas | Média | 1215 | 3792063 | 718 | 430.8 | 214.3 |
| Coníferas | Alta | 1296 | 6353027 | 718 | 430.9 | 214.6 |
| Coníferas | Ultra | 1365 | 9200576 | 718 | 430.9 | 214.9 |
| Clareira | 01.6 + PBR | 940 | 2466052 | 886 | 431.0 | 214.0 |
| Clareira | Média | 1053 | 2768719 | 886 | 430.9 | 212.7 |
| Lago | 01.6 + PBR | 736 | 1902001 | 886 | 435.2 | 228.5 |
| Lago | Média | 687 | 2310325 | 886 | 431.4 | 215.1 |
| Panorama | 01.6 + PBR | 289 | 1203237 | 886 | 430.5 | 207.6 |
| Panorama | Média | 307 | 707781 | 886 | 430.5 | 208.2 |

O Windows registrou pico de 1055.6 MiB de memória residente do processo 24520 durante o acompanhamento (186 leituras). [Amostras do processo](01_6_1/working_set.log).

## Instâncias e triângulos ativos

Contadores da cena em streaming, incluindo o entorno. Os números da primeira seção medem o desenho efetivo. Cada instância de tapete pode conter várias lâminas de grama.

| Vista | Perfil | Flora | Tufos | Tapete | Tri. solo | Tri. flora | Tri. tufos | Tri. tapete |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Coníferas | 01.6 + PBR | 3383 | 9830 | 95643 | 194144 | 735916 | 204116 | 180069 |
| Coníferas | Baixa | 3379 | 9773 | 5428 | 194144 | 378109 | 371218 | 295321 |
| Coníferas | Média | 3379 | 12340 | 5428 | 194144 | 990730 | 645611 | 295321 |
| Coníferas | Alta | 3379 | 13746 | 5428 | 194144 | 1603382 | 959547 | 295321 |
| Coníferas | Ultra | 3379 | 14904 | 5428 | 194144 | 2354205 | 1272168 | 295321 |
| Clareira | 01.6 + PBR | 3210 | 7514 | 0 | 216400 | 728879 | 97214 | 0 |
| Clareira | Média | 3207 | 6252 | 0 | 216400 | 901002 | 160182 | 0 |
| Lago | 01.6 + PBR | 3398 | 9508 | 66762 | 218096 | 737492 | 181938 | 107578 |
| Lago | Média | 3394 | 10729 | 2932 | 218096 | 959112 | 647558 | 137968 |
| Panorama | 01.6 + PBR | 3210 | 0 | 0 | 216240 | 502715 | 0 | 0 |
| Panorama | Média | 3207 | 0 | 0 | 216240 | 503790 | 0 | 0 |

O alvo de 60 FPS em média deve ser avaliado por vista. Cenas paradas não medem travessias longas nem o custo da primeira importação. A variação do tempo de quadro aparece nas três medições e no p95.

[Registros individuais](01_6_1/benchmark.jsonl) · [Log do motor](01_6_1/benchmark.log) · [Código da medição](../tests/nomade_capture.gd) · [Comparar vistas](NOMADE_COMPARAR_01_6_1.html)
