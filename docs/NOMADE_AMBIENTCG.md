# Fase 01.6 — complemento ambientCG

Status: implementação do importador e integração local prontas para teste; **0 assets externos efetivamente baixados neste ambiente**. A consulta às páginas oficiais foi possível, mas o processo Python falhou por DNS; tentativa adicional de obter Ground037 via ferramenta de download também falhou. Godot/Blender não instalados no ambiente. Não há render, benchmark ou comparação gráfica realizada. A imagem conceitual anterior não foi recuperada como arquivo de referência; a direção Enshrouded/Valheim está documentada na especificação 01.6.

## Instalação incremental (base 01.6)
Feche Godot. Faça cópia da pasta do projeto 01.6. Extraia o patch na pasta que contém project.godot; não use GERAR_MUNDO.bat. Se necessário, instale dependências com `py -3 -m pip install Pillow numpy` (Python 3.11+). Execute `IMPORTAR_AMBIENTCG.bat`. Ele consulta a API oficial v2 e baixa 13 assets únicos para 14 slots (13 terreno + casca; dois slots compartilham Ground037). Prioriza 2K-PNG, permite JPG se PNG não existir. O perfil só fica ativo após todos os mapas obrigatórios estarem preparados e o manifesto ser publicado atomicamente. Se um download falhar, o último perfil completo permanece; os caches íntegros já criados serão reutilizados na próxima execução. Não apague `.import.lock` se o importador estiver rodando; após interrupção abrupta confirme que o processo terminou antes de removê-lo.

### Comandos
```powershell
.\IMPORTAR_AMBIENTCG.bat
.\IMPORTAR_AMBIENTCG.bat --runtime-size 1024
.\IMPORTAR_AMBIENTCG.bat --resolution 4K --runtime-size 2048
.\IMPORTAR_AMBIENTCG.bat --search "forest moss" --type Material
.\IMPORTAR_AMBIENTCG.bat --search "pine tree" --type 3DModel
.\IMPORTAR_AMBIENTCG.bat --search "fern foliage" --type Atlas,3DModel
.\IMPORTAR_AMBIENTCG.bat --candidate Grass005
.\IMPORTAR_AMBIENTCG.bat --atlas LeafSet028
.\IMPORTAR_AMBIENTCG.bat --model ID_REAL_DA_BUSCA
.\IMPORTAR_AMBIENTCG.bat --verify
.\IMPORTAR_AMBIENTCG.bat --disable
.\IMPORTAR_AMBIENTCG.bat --enable
```
`--candidate`, `--atlas` e `--model` não alteram o perfil. Os modelos/atlas ficam em cache excluído do importador Godot (`.gdignore`), exigindo revisão manual de escala, pivô, LOD, geometria, textura, licença e referências externas antes de integrar. O ID de modelo deve ser escolhido a partir do resultado real da API. Não há modelos externos instanciados nesta entrega. Para mudar a seleção, edite resources/nomade/ambientcg_selection.json e execute o importador com Godot fechado. Não há necessidade de apagar os originais. O catálogo de alternativas no CSV é avaliação textual, não teste gráfico.

## Mapas e renderização
O cache de fonte contém ZIP original, arquivos permitidos e recibo com URL, identificação, CC0, data, tamanho quando fornecido e SHA-256 local. ZIPs são validados via CRC, tamanho anunciado e hash do fornecedor quando presente; SHA-256 local não equivale a autenticação independente de origem. Redirecionamentos HTTPS limitados aos domínios do serviço. Rejeita traversal, symlinks, colisões case-insensitive e ZIPs acima dos limites. Não executa código de assets. Se houver cache danificado, mova apenas a pasta indicada após backup; o programa não sobrescreve cache existente automaticamente.

A conversão preserva o mapa Color em RGB sRGB e altura em A; normal RG, roughness B e AO A são dados lineares. NormalGL é mantido como mapa independente; o G do mapa empacotado é invertido para a convenção +V do shader planar existente. A conversão normaliza vetores e trata altura PNG de 16 bits antes de quantizar para 8 bits. Altura ausente recebe 128 e AO ausente 255; esses casos são registrados, nunca apresentados como mapas medidos. Albedo, NormalGL e roughness são obrigatórios; opacidade e metalness opcionais preservados. Material preview.tres usa mapas independentes e alpha scissor quando há opacidade. Terrain shader opaco não usa opacity como transparência. Mipmaps gerados no runtime; mapas packed decodificados de bytes PNG para preservar os canais sem transformação de importação. O cache fonte não será importado pelo Godot. A futura exportação PCK precisa incluir explicitamente os PNGs packed e JSON lidos via FileAccess, e revisar compressão GPU; exportação não testada.

Pontos de integração: scripts/nomade/assets.gd (valida manifesto, hashes, pares e resolução; fallback completo ao conjunto original 01.6), resources/nomade/plant.gdshader (casca com quadro tangente derivado do UV; rochas com projeção em coordenadas locais; ramo antigo preservado). O shader terrain.gdshader 01.6 já oferece height blending, triplanar, macro/micro variation, detail normals e máscaras ecológicas e recebe os mesmos 13 slots. Não muda nenhuma coordenada, água, máscara ou pintura. A paleta do tapete usa amostras da grama PBR para reduzir contraste; nenhuma gramínea, árvore, raiz ou galho foi substituído por imagem plana. Os modelos 3D originais, LODs e sistema de streaming foram preservados. A seleção é local e só o Nômade usa essa biblioteca; isolamento runtime ainda precisa de teste.

## Memória e teste gráfico
Padrão 2K real (2048²). Os dois arrays RGBA8 de 13 camadas com mipmaps custam aproximadamente 555 MiB teóricos; os quatro mapas separados de casca/rocha podem acrescentar ~85 MiB; outros recursos e buffers não incluídos. Para reduzir a pressão de VRAM use `--runtime-size 1024` (~139 MiB arrays). A fonte continua 2K e não é baixada novamente para trocar a resolução de runtime. 4K permitido como fonte, runtime limitado a 2K nesta fase. Nenhuma medição real de VRAM ou FPS realizada.

Após importação, execute INICIAR.bat, F5 e confirme no console `Nomade: ambientCG PBR ativo (2048 px)` (ou 1024). I percorre pontos de inspeção; F2 aproxima o solo, R captura, U benchmark existente, Y muda qualidade, N alterna para 01.5.1. `VALIDAR_AMBIENTCG.bat` verifica recibos e hashes, importa o projeto, executa o validador real Forward+ exigindo perfil ativo, 13 slices, física, raycast e isolamento, e captura uma vista. `COMPARAR_AMBIENTCG.bat` roda o mesmo validador com visual procedural 01.6 e PBR, mantendo a configuração inicial de câmera/iluminação/resolução, reabilitando perfil PBR ao final. Capturas reais (quando executadas): docs/screenshots/01_6_ambientcg/procedural_01_6.png e ambientcg.png. Vento e tempo de animação podem variar entre as execuções. Compare também as dez vistas com I, sobretudo solo baixo, floresta, praia, lago e clareira. Não substituir a inspeção artística pela validação automática. A referência conceitual original deve ser disponibilizada para uma comparação visual específica.

## Origem/licença
https://docs.ambientcg.com/license/ — CC0 1.0 Universal permite inclusão e redistribuição em jogos comerciais. https://docs.ambientcg.com/api/v2/full_json/ — API usada. Recibos gerados após download, não antes; autor individual somente se informado, sem inventar. Fontes Poly Haven são apenas candidatas CC0 para estudo de árvores/raízes/samambaias (https://polyhaven.com/); nenhum modelo obtido ou integrado. Nenhuma dependência paga, nenhum recurso de jogos comerciais. Nenhuma publicação GitHub.


## Entrega completa — ambientCG local
Três ZIPs do usuário integrados em 1K, perfil parcial ativo; restantes materiais 01.6 preservados. Veja `docs/NOMADE_AMBIENTCG_LOCAL.md` (ou `NOMADE_AMBIENTCG_LOCAL.md` dentro de docs). Esta atualização sucede as notas anteriores de ausência de assets. Testes gráficos pendentes.
