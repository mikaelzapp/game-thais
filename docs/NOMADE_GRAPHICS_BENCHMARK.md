# Nômade · medições 01.8

Godot 4.8, Vulkan Forward+, RTX 4050 Laptop, 1920 × 1080. VSync desativado nas vistas fixas. Cada amostra cronometra pelo menos três segundos após estabilização das filas e aquecimento. As faixas abaixo são médias por vista e não prometem um mínimo durante exploração.

## Cinco perfis

| Perfil | Solo FPS | Mata FPS | Lago FPS | Média ponderada por tempo | Pior p95 ms | Pico de VRAM amostrado MiB |
|---|---:|---:|---:|---:|---:|---:|
| Baixo | 196.63 | 199.30 | 220.60 | 205.51 | 7.24 | 783.0 |
| Médio | 74.88 | 84.10 | 104.56 | 87.84 | 14.00 | 847.6 |
| Alto | 69.03 | 76.13 | 85.80 | 76.98 | 15.91 | 875.5 |
| Ultra | 54.86 | 59.64 | 65.53 | 60.01 | 21.29 | 949.3 |
| Cinemático | 50.77 | 57.56 | 58.25 | 55.52 | 25.89 | 954.3 |

## Câmeras e custo

A referência 01.7A usou qualidade 1. A série visual 01.8 usa Alto. As linhas Médio da série de perfis permitem conferir o custo na qualidade 1 onde há câmera em comum. A direção solar e a câmera coincidem. Os efeitos atmosféricos e a exposição fazem parte da alteração visual.

| Local | Série | FPS | p95 ms | p99 ms | Máx. ms | RAM MiB | VRAM MiB | Draw calls | Primitivas | Triângulos locais |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Solo de pinheiro | 01.7A | 102.60 | 10.26 | 12.95 | 109.95 | 306.2 | 803.7 | 1472 | 8405970 | 3913864 |
| Rocha fraturada | 01.7A | 98.49 | 12.17 | 14.14 | 15.62 | 317.7 | 847.1 | 1886 | 10134795 | 4473758 |
| Interior da mata | 01.7A | 125.29 | 9.01 | 11.00 | 11.77 | 317.6 | 857.3 | 1044 | 4782753 | 3373496 |
| Reflexos | 01.7A | 145.34 | 8.99 | 11.94 | 15.39 | 314.5 | 858.1 | 937 | 3755558 | 2694502 |
| Panorama | 01.7A | 284.43 | 3.67 | 7.29 | 9.47 | 303.2 | 865.1 | 198 | 685457 | 275670 |
| Solo de pinheiro | 01.8 Alto | 68.93 | 15.42 | 15.61 | 15.71 | 328.4 | 830.7 | 1649 | 10137283 | 4615891 |
| Rocha fraturada | 01.8 Alto | 62.76 | 16.41 | 16.59 | 16.78 | 341.8 | 844.6 | 1977 | 12486258 | 5313413 |
| Interior da mata | 01.8 Alto | 81.38 | 12.50 | 13.18 | 13.98 | 341.2 | 889.6 | 1294 | 8611717 | 4338510 |
| Reflexos | 01.8 Alto | 82.84 | 16.16 | 17.32 | 17.60 | 337.9 | 906.9 | 1196 | 7189644 | 3457029 |
| Panorama | 01.8 Alto | 188.37 | 6.03 | 9.89 | 12.49 | 327.1 | 913.9 | 179 | 828196 | 399896 |
| Solo de pinheiro | Baixo | 196.63 | 7.24 | 11.35 | 15.55 | 314.5 | 770.2 | 644 | 1968539 | 1588957 |
| Interior da mata | Baixo | 199.30 | 5.99 | 10.13 | 13.22 | 320.0 | 781.0 | 811 | 1879236 | 1380847 |
| Reflexos | Baixo | 220.60 | 4.88 | 9.30 | 10.77 | 317.4 | 783.0 | 712 | 1190680 | 1189978 |
| Solo de pinheiro | Médio | 74.88 | 14.00 | 14.21 | 19.59 | 332.1 | 833.3 | 1336 | 7638322 | 3546930 |
| Interior da mata | Médio | 84.10 | 12.45 | 15.00 | 18.82 | 333.1 | 847.0 | 1173 | 6296172 | 3103226 |
| Reflexos | Médio | 104.56 | 10.83 | 12.13 | 13.56 | 329.3 | 847.6 | 1060 | 5087325 | 2518283 |
| Solo de pinheiro | Alto | 69.03 | 14.96 | 15.09 | 15.24 | 338.3 | 852.9 | 1600 | 10003185 | 4557290 |
| Interior da mata | Alto | 76.13 | 13.80 | 13.97 | 14.06 | 338.8 | 859.4 | 1292 | 8668975 | 4295178 |
| Reflexos | Alto | 85.80 | 15.91 | 16.36 | 16.58 | 335.0 | 875.5 | 1211 | 7282785 | 3429622 |
| Solo de pinheiro | Ultra | 54.86 | 18.66 | 18.73 | 18.74 | 357.5 | 934.2 | 1822 | 12995600 | 5881271 |
| Interior da mata | Ultra | 59.64 | 17.44 | 17.66 | 17.75 | 358.4 | 941.4 | 1408 | 10657153 | 5705921 |
| Reflexos | Ultra | 65.53 | 21.29 | 21.49 | 21.49 | 353.6 | 949.3 | 1320 | 9544793 | 4424094 |
| Solo de pinheiro | Cinemático | 50.77 | 25.89 | 33.12 | 35.79 | 359.3 | 951.9 | 1956 | 14813933 | 6455467 |
| Interior da mata | Cinemático | 57.56 | 18.15 | 18.43 | 18.49 | 360.2 | 954.3 | 1466 | 11723016 | 6209322 |
| Reflexos | Cinemático | 58.25 | 24.59 | 25.20 | 25.28 | 334.5 | 923.1 | 1213 | 10654086 | 4959947 |
| Interior da mata | Ultra + SDFGI | 53.51 | 19.74 | 22.67 | 25.58 | 357.8 | 1304.9 | 1446 | 10807372 | 5795838 |

RAM estática e VRAM provêm dos monitores do motor. Os números não representam o consumo total do processo nem da placa. Chamadas, primitivas e memória são leituras de um quadro. Triângulos locais somam os lotes de Reborn, grama, FOREST e detalhes do solo ativos antes do descarte pela câmera. A medição de SDFGI é exploratória, com uma só câmera.

## Exploração

Perfil Médio, limite de 60 FPS, leitura a cada 30 s. O roteiro alterna voo, interação com a água, deslocamento à fogueira e caminhada física. O teste de estabilidade da implementação durante a fase incluiu concorrência com testes do editor e da física. O processo já estava aberto antes do ajuste final de densidade e iluminação. Os tempos de quadro deste percurso não servem para comparar perfis.

tier=1 seconds=900.008731 frames=50821 p95_ms=26.649 p99_ms=30.83 worst_ms=55.14 steps=8891 distance=218.517527193762 splash=140 max_particles=128 failed=false

RAM estática após o primeiro minuto, em MiB · mínimo 329.74, máximo 333.93, final 331.72.

VRAM após o primeiro minuto, em MiB · mínimo 860.07, máximo 861.28, final 860.34.

### Alto · sessão com espelho planar

Execução com limite de 45 FPS para o teste de estabilidade. A câmera visita o lago e o espelho em todos os ciclos. A tentativa inicial a 60 FPS foi interrompida por perda do dispositivo Vulkan. O registro [da falha](01_8/session_2_device_lost.txt) e os [eventos NVIDIA](01_8/device_events.txt) ficam separados da repetição. Não foi determinada a causa raiz. A limitação de FPS aplica-se somente ao teste prolongado.

tier=2 seconds=900.003127 frames=40474 p95_ms=31.186 p99_ms=37.717 worst_ms=190.239 steps=8895 distance=218.5620511733 splash=135 max_particles=167 failed=false

Atualizações do espelho durante o percurso · 2248.

RAM estática após o primeiro minuto, em MiB · mínimo 345.84, máximo 348.13, final 347.04.

VRAM após o primeiro minuto, em MiB · mínimo 885.08, máximo 887.06, final 886.21.

[Série temporal do Alto](01_8/session_2.jsonl) · [Registro de execução](01_8/validation.txt) · [Série temporal](01_8/session_1.jsonl) · [Comparador](NOMADE_COMPARAR_01_8.html)
