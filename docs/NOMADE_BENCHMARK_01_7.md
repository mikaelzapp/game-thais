# Medições gráficas · Nômade 01.7

Godot 4.8 Forward+ em Vulkan na RTX 4050 Laptop. A série de referência usa a biblioteca 01.6.1. Ambas as séries usam resolução de 1920×1080, perfil médio, VSync desligado, câmeras fixas e filas vazias. Cada linha representa uma janela de pelo menos cinco segundos por versão, após estabilização. O tempo de quadro p95 inclui os intervalos entre finais de desenho.

| Vista | FPS antes | FPS 01.7 | Variação | p95 antes / 01.7 (ms) | Chamadas 01.7 | Primitivas 01.7 | VRAM 01.7 (MiB) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Margem | 186.9 | 135.0 | -27.8% | 5.44 / 8.32 | 809 | 4068660 | 628.7 |
| Panorama | 315.9 | 260.0 | -17.7% | 3.24 / 3.95 | 215 | 849272 | 625.2 |
| Grama | 191.7 | 135.9 | -29.1% | 5.47 / 8.07 | 1066 | 6848929 | 629.9 |
| Floresta | 189.7 | 137.5 | -27.5% | 5.40 / 8.23 | 1295 | 6313245 | 629.5 |

As séries foram feitas em momentos distintos na mesma máquina. A variação de carga externa pode afetar os resultados. As vistas fixas cobrem a ilha nos pontos indicados. O primeiro carregamento, travessias longas e o desempenho em outras máquinas exigem medições próprias. Os contadores de primitivas incluem passagens adicionais, e a VRAM é a informada pelo motor.

[Antes](01_7/before.jsonl) · [Depois](01_7/reborn.jsonl) · [Comparador](NOMADE_COMPARAR_01_7.html) · [Hashes dos PNGs](01_7/images.sha256)

## Travessia com carregamento em movimento

A câmera percorreu a margem, o bosque e o campo em voo livre durante 14,7 segundos em cada configuração. O teste usa a cena de inspeção com a física do jogador desligada. Em cada execução a primeira passagem usa F9 desativado e a segunda usa Reborn. Inclui as trocas de LOD durante o deslocamento. Cada linha é uma passagem, sujeita à variação de carga do equipamento.

| Série | Versão | Quadros | FPS | p95 (ms) | p99 (ms) | Máximo (ms) | Acima de 33,33 ms |
|---|---|---:|---:|---:|---:|---:|---:|
| [Antes de distribuir as atualizações](01_7/route_pre.jsonl) | 01.6.1 | 3098 | 210.7 | 9.22 | 31.15 | 51.58 | 20 |
| [Antes de distribuir as atualizações](01_7/route_pre.jsonl) | 01.7 | 1916 | 130.1 | 11.52 | 33.76 | 44.88 | 26 |
| [Final](01_7/route.jsonl) | 01.6.1 | 3360 | 228.5 | 7.98 | 28.21 | 42.28 | 14 |
| [Final](01_7/route.jsonl) | 01.7 | 2025 | 137.7 | 12.27 | 16.78 | 19.50 | 0 |