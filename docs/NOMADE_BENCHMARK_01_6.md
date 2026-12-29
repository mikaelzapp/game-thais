# Protocolo de benchmark 01.6
Sem medições gráficas neste ambiente. Metas do usuário (não resultados): 60 FPS médio, 45–60 alto em 1080p, ultra estável. Em Forward+ 1920×1080, escolha um ponto I, estabilize filas de streaming, mantenha câmera e iluminação idênticas. Execute U três vezes com N no original e três vezes em cada qualidade Y. Repita em floresta, clareira, margem e panorama. Registre mediana das execuções, p95 de frame time, draw calls, memória estática e VRAM reportadas pelo motor, primitives (podem incluir múltiplos passes), filas e quantidade de instâncias disponível no HUD. O arquivo user://benchmark_nomade_016.jsonl armazena os dados; não confundir memória estática do Godot com RAM total do processo. Capture com R antes e depois. Não use FPS históricos como evidência.

|Perfil|LOD0 árvores até m|LOD1 até m|Cap extra grama|Cap extra árvores|
|---|---:|---:|---:|---:|
|Baixa|0|85|200000|90000|
|Média|105|260|420000|250000|
|Alta|150|350|700000|420000|
|Ultra|210|480|950000|650000|

Limites iniciais configuráveis, não validados em GPU. Os arrays de terreno de 13 camadas, dois RGBA 1024² e mipmaps equivalem a aproximadamente 139 MiB sem compressão, sem contar outras texturas e memória temporária.


## Complemento 01.6 — ambientCG
Complemento ambientCG: testar 2K/1K e comparar U no mesmo ponto/qualidade; nenhum FPS/VRAM medido neste ambiente.
