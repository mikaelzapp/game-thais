# Continuidade 01.5.1
Leia docs/TAPETE_01_5_1.md e validation_carpet_0151.log. Nunca atribua malha visual vazia; valide superfícies antes de contá-las, mantenha base e colisão. Não regenere geografia nem publique sem autorização.

# Continuidade 01.5
Ler docs/TAPETE_01_5.md, docs/FILES_01_5.md e logs. Não sobrescrever v001; preservar a malha física base, máscaras hídricas, pinturas antigas e nome interno do projeto. Distinguir subdivisão coplanar de nova informação de relevo. Não declarar benchmark ou validação Godot sem log real. Não publicar sem autorização.

# Instruções permanentes
Leia README.md, docs/DEVELOPMENT_PROGRESS.md, docs/KNOWN_ISSUES.md, docs/NEXT_STEPS.md, docs/SPECIFICACAO.txt. Não sobrescreva snapshots; use versões. Preserve a versão anterior de 168 ilhas. Atualize ROADMAP, CHANGELOG, docs de testes e decisões, arquivos modificados, logs e evidências reais a cada checkpoint. Nunca confunda testes offline com Godot. Não declare conclusão sem prova. Não publique GitHub sem autorização.

Fase 01.2: leia docs/REFINAMENTO_01_2.md. Preserve a hidrografia e o sidecar, refaça vegetação apenas após alteração de perfil/terreno/água. Diferencie registros alternativos LOD de instâncias simultâneas. Não declare FPS ou shaders aprovados sem execução gráfica.

Fase 01.3: ler docs/AMBIENTACAO_01_3.md, manter shaders e atmosfera separados da geografia. Não regenerar mundo para mudar cores/luz. Registrar capturas reais e validação Forward+; nunca apresentar a verificação Python como renderização comprovada.

Fase 01.4: leia docs/MICROGRAMA_01_4.md e docs/FILES_01_4.md. A grama nova é sidecar e não substitui o terreno/água/flora anterior. Preserve user:// de pinturas; não use GERAR_MUNDO para densidade. Após mudar snapshot ou água, regenere índice; nunca declare raycasts, shaders ou FPS aprovados com base em testes Python.

## Atualização 01.6 — Nômade
A fase 01.6 tem escopo exclusivamente nomade. Novos assets em assets/nomade, perfis em resources/nomade e biblioteca em scripts/nomade. Nunca regenerar o mundo ou trocar recursos compartilhados para implementar uma variante local. Validar hashes e isolamento em runtime antes de estender a outras ilhas.


## Complemento 01.6 — ambientCG
Leia docs/NOMADE_AMBIENTCG.md antes de modificar a biblioteca. Não executar downloads de assets durante runtime; nunca ativar perfil incompleto ou aplicar a outras ilhas. Não declarar PBR validado com fallback.


## Atualização 01.6.1 — biblioteca oficial
01.6.1: respeitar allowed_assets.json (exatamente 17 IDs), não baixar outros assets; executar importador/processador localmente, nunca ativar biblioteca incompleta. Não alterar generated/ ou as 15 ilhas. Leia docs/NOMADE_ASSETS_01_6_1.md e NOMADE_ASSET_IMPORT.md.
