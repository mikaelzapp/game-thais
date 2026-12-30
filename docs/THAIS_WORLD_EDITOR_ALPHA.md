# Thais World Editor — 0.1.0-alpha

Patch independente para a estrutura Nômade Reborn 01.7 do Projeto Thais. Não substitui o projeto completo. Não altera o gerador, `generated/`, a vegetação existente ou os arquivos de `user://`. Não publica no GitHub.

## Instalação segura no Windows

1. Faça uma cópia de `phase01` (ou da pasta que contém `project.godot`) e feche o Godot.
2. Extraia o ZIP em uma pasta separada (por exemplo, Downloads\ThaisWorldEditor).
3. Abra o PowerShell na pasta extraída e execute, ajustando a raiz do projeto:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\INSTALAR_WORLD_EDITOR.ps1 -ProjectRoot "C:\Users\mikae\Downloads\Projeto_Thais_Fase_01_5_1\phase01"
```

O Bypass se aplica ao processo filho; não muda a política global. O instalador copia os arquivos novos, confere a estrutura e adiciona um único nó `ThaisManualObjects` à cena `scenes/inspection.tscn`, criando backup da cena. Não altera project.godot. Se a cena ou addon existente divergir, interrompe. Inspecione o script antes de executar. Use uma cópia de trabalho.

4. Abra o Godot 4.8 pelo `INICIAR.bat`, aguarde os imports. Em Projeto > Configurações do Projeto > Plugins, ative Thais World Editor. Clique na aba Thais World na barra superior.
5. Selecione Nômade. Confira a geometria e a prévia dos modelos. Comece com poucos objetos e clique em Salvar alterações para o jogo. F5 e visite a ilha.

Se veio de clone, execute `git lfs pull` previamente (Git LFS instalado) e confira os GLB/PNG/BIN; um ponteiro LFS não é um modelo. Não rode GERAR_MUNDO para instalar. Não copie GLBs brutos para a biblioteca processada.

## Operação

- Direito arrastando: órbita. Meio arrastando: pan. Roda: zoom.
- Clique esquerdo: ferramenta atual. Pincel: tentativas uniformes em área circular; escala aleatória e yaw. Individual: um objeto. A geração central usa a posição focal da câmera e a semente escolhida. O raio verde indica o último clique, não acompanha o cursor continuamente.
- Selecione um modelo existente por categoria/ID/variante. Só são listadas entradas dos manifestos 01.6.1 e 01.7 com recursos importáveis. As novas fontes brutas 01.7A ainda precisam de integração, otimização e autorização.
- O pincel usa a topologia LOD0 do terreno, altitude, inclinação, triângulos de água doce, nível do mar e reservas narrativas. Distância mínima aproximada entre objetos manuais. Não verifica toda a copa contra a base procedural nem colisões entre objetos base e manuais. Não representa cavernas/undersides editáveis.
- Seleção pelo ponto de chão mais próximo dentro do raio. Mover selecionado, escala e rotação pelo painel. Borracha remove registros manuais dentro do raio; não apaga a base. Desfazer/refazer até 20 operações da sessão; a pilha não persiste após fechar.
- Salve explicitamente antes de desativar o plugin ou fechar o editor. F5 lê o arquivo salvo; alterações não salvas não aparecem no jogo. Reinicie a cena para carregar novas edições.

## Arquitetura e persistência

`resources/world_editor/placements.json` contém a versão do esquema, snapshot e hash do manifesto, e registros com ID, ilha, asset, posição local, rotação e escala. O arquivo é criado no primeiro salvamento; gravado por temporário e substituição, com backup `.bak`. Se o manifesto mudar, o editor bloqueia gravações; o runtime ignora o arquivo incompatível. Não migra automaticamente. Faça backup do JSON e versione-o no Git junto com os assets processados; não publique arquivos brutos.

A prévia usa os mesmos triângulos LOD0 do projeto (`scripts/terrain_lod.gd`). O Nômade v001 mostra árvores/rochas existentes com LOD distante; as outras ilhas mostram proxies geométricos da vegetação grosseira. Não reproduz a iluminação, a grama procedural fina, os shaders próprios do runtime, nem o fundo de ilhas celestes. O runtime manual usa os GLB já importados, materiais importados (não os shaders específicos da biblioteca Reborn), MultiMesh por modelo/célula de 64 m, LOD1 fixo, carga a 210 m e descarga a 255 m (distância horizontal, com até 2 células por tick de 180 ms) e colisões aproximadas para árvores e rochas. Não há interação de corte/mineração nem sincronização cooperativa.

Limite de 20.000 registros no arquivo, 150 tentativas por clique. O teto é uma proteção, não uma meta de performance. Não houve benchmark. Comece com algumas dezenas de instâncias. Grandes ilhas podem demorar a construir a prévia completa. O editor ainda não tem geração global própria, remoção/mascaramento da base, seleção de bioma por regras ecológicas, pintura por arrasto, miniaturas, nem preview idêntico ao jogo; o gerador procedural original permanece responsável pela base.

## Validação

Com o Godot fechado, rode `VALIDAR_WORLD_EDITOR.bat` na raiz do projeto. Ele importa recursos em headless e executa `tests/validate_world_editor.gd`: manifesto ativo, modelos de árvore/rocha/grama, reservas narrativas, água, encontro de solo e lote MultiMesh. O teste não salva edições. Os logs são `world_editor_import.log` e `world_editor_validation.log`. A validação gráfica ainda exige abrir a aba, pintar, salvar, fechar/reabrir e testar F5, teleporte, colisões e undo/redo. Nenhum teste Godot foi executado no ambiente que produziu este patch.

### Teste manual recomendado

1. Criar 3 árvores, 5 rochas e 15 tufos fora da reserva. Desfazer/refazer. Selecionar, mover, girar e escalar um objeto. Tentar pintar dentro de água e fogueira (deve rejeitar).
2. Salvar, fechar a aba, reabrir e conferir. Reiniciar o projeto e verificar persistência. Em F5, conferir que objetos surgem na ilha certa e colidem conforme a categoria.
3. Em uma cópia, modificar o manifesto ativo e confirmar bloqueio do arquivo de edições; restaurar cópia. Não fazer isso no projeto principal.
4. Comparar hashes de generated/ antes/depois, verificar os logs, medir FPS com e sem objetos manuais.

## Remoção

Desative o plugin. Feche o Godot. Restaure `scenes/inspection.tscn.before_world_editor_*.bak` para `scenes/inspection.tscn` se não houver outras mudanças posteriores (caso haja, remova apenas o ext_resource e o nó manual e ajuste load_steps). Remova `addons/thais_world_editor`, preservando o JSON de edições em backup. Não remova `generated/`, assets originais nem pinturas do usuário.

## Referências técnicas

- Godot 4.8: https://docs.godotengine.org/en/4.8/tutorials/plugins/editor/making_main_screen_plugins.html
- Repositório: https://github.com/mikaelzapp/game-thais
- Referência de integração: scenes/inspection.tscn, scripts/world.gd, scripts/island.gd, scripts/terrain_lod.gd, resources/nomade/allowed_assets.json e resources/nomade/reborn/manifest_017.json.
