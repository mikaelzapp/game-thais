# Fase 01.2 — Vegetação e materiais
## Instalação
Extraia o pacote completo em uma pasta nova, abra `phase01/project.godot` ou `INICIAR.bat`, F5. A atualização não precisa do Python para executar: v001, água, modelos e posições estão incluídos. Para patch, faça backup do projeto 01.1 e copie os arquivos para a pasta que contém project.godot. Não aplique na versão 168 ilhas. Nenhum snapshot foi alterado.

## Materiais
14 conjuntos originais estilizados de albedo, normal e roughness 512². O mapa adicional `_nr.png` empacota normal X/Y e roughness em RGB linear. A textura de água doce, oceano e lava da 01.1 permanece intacta. A biblioteca compartilha 17 albedos e 14 NR; os mapas separados são para edição/exportação, não duplicados em VRAM pelo runtime. Estimativa de aproximadamente 42 MiB para 31 texturas RGBA8 e mipmaps, excluindo overhead/recursos da GPU. Shader com variação macro, segundo UV rotacionado na cobertura, mistura suavizada, triplanar nas rochas e perturbação normal em coordenadas mundiais (85–230 m, fade), sem tangentes UV e sem deslocar terreno. Roughness varia com material/umidade. Mapas procedurais estilizados, não materiais escaneados.

## Vegetação
18 tipos: grass, tuft, coastal, reed, flower, fern, mushroom, bush, pine, conifer, oak, ancient, bamboo, palm, dead_tree, log, rock, crystal. Oito modelos simplificados adicionais. Malhas originais, uma superfície colorida por modelo, sombras apenas nas árvores próximas, vento visual no shader. Sem corpos físicos decorativos. Os perfis de 20 biomas e 16 overrides estão em `resources/vegetation_profiles.json`. O bake determinístico usa candidatos lógicos jittered em cada chunk, a topologia efetiva dos LOD0/1/2, interpolação baricêntrica, inclinação, altitude, manchas de densidade, máscara hídrica original e refinada dilatada, e margens de exclusão dos marcadores. Os 7 floats por registro são x,y,z,yaw,scale,nx,nz; raízes seguem a normal do triângulo (árvores ficam verticais). O sidecar não altera terreno/água e é vinculado ao hash do terreno, wetness e perfil. `generated/vegetation/v001/report.json` contém contagens. LOD3 é apenas terreno; não existe vegetação no proxy. As contagens somadas entre LODs incluem alternativas do mesmo candidato, não árvores simultâneas.

## Streaming e performance
A fila de decoração é subordinada à fila existente de terreno e colisões. MultiMesh por espécie/chunk; detalhe fino só em LOD0 próximo; silhuetas simplificadas longe; objetos removidos ao trocar LOD/descarregar ou sair da quota. Limites da qualidade média: 60 chunks decorados, 8 chunks finos, 26.000 instâncias, 2.400.000 triângulos decorativos estimados (antes de passes/sombras), um job de decoração/frame se houver orçamento de CPU. Arquivo `resources/vegetation_runtime.json` ajustável sem bake, menu T muda qualidade. F3 mostra contagem estimada; V alterna vegetação para comparação de FPS. Um job pode ultrapassar o orçamento de tempo; FPS e VRAM não foram medidos. A vegetação aparece após o proxy dar lugar aos chunks da região; durante transições rápidas pode surgir/desaparecer sem fade.

## Editar
- Perfis de material: `resources/terrain_materials.json` (reinicie cena).
- Densidade: `resources/vegetation_profiles.json`, depois `ATUALIZAR_VEGETACAO.bat`. O script instala dependências Python se necessário e cria novo sidecar, guardando anterior. Não regenera ilhas.
- Limites de distância/triângulos/instâncias: `resources/vegetation_runtime.json`, reinicie cena (não precisa bake).
- Gerar novamente apenas os materiais: `python tools/generate_surface_pbr.py`; modelos: `python tools/generate_vegetation_meshes.py`. Se usar GERAR_MUNDO, água e vegetação são geradas antes de ativar o snapshot novo. ATUALIZAR_HIDROGRAFIA também refaz vegetação para evitar inconsistência.

## Testes
`python tests/validate_vegetation.py --reproduce` executado: raízes, normais, margens, texturas, 26 modelos, comparação determinística. `tests/validate_data.py` e `tests/validate_refinement.py` executados novamente. Compare logs e `preservation_012.log` para hashes. Godot não instalado no ambiente; `VALIDAR_MUNDO.bat`, `VALIDAR_REFINAMENTO.bat`, `VALIDAR_VEGETACAO.bat` preparados para execução local; não são evidência de runtime. Faça F5 e verifique shader/visual, FPS com V ligado/desligado, e logs. As prévias PNG em docs são renderização offline de malhas e imagens de albedo reais, não capturas de tela do jogo.

## Limitações
Vegetação provisória estilizada, não modelos fotorrealistas; raízes verificadas e exclusão conservadora, não há garantia de que toda copa/folha fique fora de água, nem separação perfeita entre árvores. Sem interações, física ou coleta de vegetação. Plantas de pântano nas margens secas, não vegetação subaquática. Clima dinâmico e cavernas não estão implementados. O sistema de hidrografia e suas limitações anteriores são preservados; não esculpimos rios. Renderização dos shaders, transições, desempenho e aparência finais aguardam testes no computador do usuário.

Commit sugerido (não executado): `feat(world): add biome vegetation streaming and packed PBR terrain materials`.
