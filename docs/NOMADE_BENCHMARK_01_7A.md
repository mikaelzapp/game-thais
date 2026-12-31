# Floresta ancestral · medições 01.7A

Godot 4.8 Forward+ em Vulkan, 1920 × 1080, VSync desativado, perfil médio 1. A referência é a cena do mesmo projeto com a camada florestal desativada. A biblioteca permanece aberta nos dois casos. A memória indica a alocação estática do motor e o contador de vídeo do renderizador, em MiB. Não equivale ao consumo total do processo.

## Percurso com streaming

| Versão | Quadros | FPS | p95 ms | p99 ms | Pico ms | Acima de 33,33 ms | Fila máxima da floresta | Maior trabalho da floresta ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 01.7 | 2016 | 137.14 | 12.73 | 17.56 | 20.90 | 0 | 0 | 0.00 |
| 01.7A | 1805 | 122.68 | 16.18 | 20.02 | 26.54 | 0 | 95 | 10.79 |

Sete trechos de 2,1 s com a mesma trajetória. A fila mede lotes, regiões de raízes e células físicas em espera. A coluna de trabalho cronometra a execução de _process da floresta, incluindo a criação incremental de formas. O pico de quadro mede o intervalo inteiro entre duas imagens.

## Câmeras fixas

| Vista | Versão | FPS | p95 ms | p99 ms | Pico ms | RAM | VRAM | Desenhos | Primitivas | Triângulos da extensão |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Árvore Ancestral do Nômade | 01.7 | 231.58 | 4.81 | 9.26 | 13.24 | 284.7 | 765.3 | 549 | 1886537 | 0 |
| Árvore Ancestral do Nômade | 01.7A | 189.14 | 6.02 | 8.95 | 11.53 | 293.8 | 783.4 | 655 | 2339969 | 380419 |
| Raízes da Ancestral | 01.7 | 136.62 | 9.19 | 14.32 | 16.34 | 296.7 | 768.6 | 909 | 5050791 | 0 |
| Raízes da Ancestral | 01.7A | 109.86 | 10.02 | 11.90 | 14.65 | 312.8 | 811.5 | 1516 | 7772546 | 899841 |
| Lago e carvalhos | 01.7 | 137.77 | 9.41 | 12.54 | 14.57 | 297.5 | 767.8 | 830 | 3955760 | 0 |
| Lago e carvalhos | 01.7A | 135.49 | 9.34 | 11.84 | 12.53 | 321.3 | 888.0 | 971 | 4281403 | 597714 |
| Floresta densa | 01.7 | 139.10 | 9.33 | 12.58 | 17.11 | 299.8 | 768.3 | 833 | 3905174 | 0 |
| Floresta densa | 01.7A | 125.14 | 8.93 | 11.50 | 12.75 | 324.7 | 891.5 | 1044 | 4782673 | 776052 |
| Panorama | 01.7 | 247.93 | 4.45 | 7.57 | 10.73 | 281.9 | 764.4 | 266 | 755646 | 0 |
| Panorama | 01.7A | 291.07 | 3.49 | 6.74 | 7.57 | 306.8 | 887.6 | 287 | 756408 | 762 |

Cada tomada cronometrada dura ao menos cinco segundos após a estabilização. Desenhos, primitivas e memória são amostras da vista, fora da gravação do PNG. Os triângulos contabilizam as instâncias ativas e raízes antes do descarte por câmera. O contador de primitivas do renderizador pode incluir múltiplos passes. O perfil não garante 60 FPS em cada quadro.

[Antes](01_7a/before.jsonl) · [Depois](01_7a/forest.jsonl) · [Rota](01_7a/route.jsonl) · [Testes](01_7a/validation.txt) · [Imagens](NOMADE_COMPARAR_01_7A.html)
