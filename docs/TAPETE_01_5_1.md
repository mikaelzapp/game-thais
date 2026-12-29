# 01.5.1 — Tapete fechado e correção de malha vazia

## Instalação
Fechar Godot. Fazer backup de 01.5. Extrair patch na pasta com project.godot; substituir somente os arquivos incluídos. ZIP completo é alternativa independente. Sem bake nem regeneração. O nome interno e o arquivo de pincéis continuam iguais.

## Parâmetros
Grade por célula 4m: 120/60/30 (900/225/56,25 candidatos por m², +56,25%). Altura 1,8–4,5 cm, largura base 18mm (antes 26mm), vento reduzido. Pequenas aberturas e variação do solo no shader. Alcance 8/16/28m, máximo 320.000 candidatos, 900.000 triângulos e 175 células na qualidade média. A distribuição continua usando índice seco, relevo e reservas; não foi ampliada para áreas bloqueadas. Tufos anteriores não mudam.

## Correção
Log real da versão anterior: `Index p_idx = 0 is out of bounds (surfaces.size() = 0)` em `world.gd:189`. A causa exata da criação vazia não está demonstrada. O refino constrói os atributos a partir dos arrays CPU originais, verifica os índices e o tamanho dos canais, e só substitui visual com superfície válida. `ensure_visual` restaura a base se necessário; o proxy fica ativo se houver tile sem visual. Contagem usa apenas superfícies existentes. O corpo de colisão não é trocado na recuperação visual. Refino 3×/2× continua coplanar. Se houver fallback, a qualidade local será a base; investigar a mensagem anterior à falha.

## Testes
Offline: relatório validation_carpet_0151.log. Em Godot: VALIDAR_TAPETE.bat verifica os quatro LODs, recuperação injetando malha vazia, corpo físico preservado, raycasts, pintura em memória e determinismo. O BAT também rejeita ERROR: no log. VALIDAR_MUNDO.bat retesta física. Nenhum desses foi executado aqui. F5 → T → Planícies → F2; F3, O/L/G e U. Novo benchmark `user://benchmark_0151.jsonl` (10s) não altera o arquivo histórico. Comparar posição, resolução, iluminação, qualidade e filas zeradas. Sem garantia de FPS ou aparência até verificar no motor.
