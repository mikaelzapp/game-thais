# Thais World Editor · 01.8

Entre na aba **Thais World** depois de importar os recursos no Godot 4.8. Escolha o Nômade. A primeira abertura verifica os hashes e monta as bibliotecas. As demais ilhas conservam a prévia simplificada e os controles antigos de objetos manuais.

1. Orbite com o botão direito, mova o foco com o botão central e aproxime com a roda. O nível automático segue a câmera após uma pausa curta. Os níveis 0 e 1 forçados atuam na área próxima para evitar carregar toda a ilha com as malhas mais caras.
2. Escolha uma categoria, como árvores, grama ou rochas. Pesquise pelo nome e selecione uma variante. A miniatura renderiza o modelo selecionado em sua própria câmera. O contador informa os objetos manuais e a base na prévia. O total estimado de triângulos inclui o chão, a água e os blocos de grama próximos. O FPS pertence à janela do editor.
3. Para criar um conjunto procedural, escolha o pincel, defina a semente, o raio, o intervalo de escala, o espaçamento mínimo e a inclinação. Use **Gerar no círculo central** ou clique e arraste sobre o terreno. A densidade define tentativas por carimbo. Cada arraste forma uma edição no histórico. O sistema rejeita água, reservas e posições sem espaço.
4. Para refinar o resultado, use o modo individual e a rotação desejada. Selecione um objeto manual e aplique a transformação ou clique no destino com **Mover selecionado**. A borracha manual afeta apenas objetos da camada de edição.
5. Para abrir uma clareira, use **Excluir base por categoria**. O filtro Todos remove os modelos procedurais no círculo, incluindo o sub-bosque indexado. O filtro de pesquisa limita o seletor, enquanto a categoria limita a exclusão. Os tufos do tapete contínuo mantêm o sistema de pintura de grama do jogo. Desfazer recupera a base durante a sessão. Para uma árvore excluída, o jogo ignora também seus frutos, suas raízes e suas colisões.
6. Use **Proteger círculo** ao finalizar uma região. Os anéis âmbar indicam áreas bloqueadas para pintura, exclusão e movimentação. **Desproteger círculo** remove os anéis que contêm o clique. A proteção não altera as reservas narrativas do mundo. O histórico guarda até 20 edições e inclui ajustes, exclusões e proteção.
7. Confira os [ajustes gráficos](GRAPHICS_SETTINGS.md). Salve explicitamente e reinicie o jogo pelo F5 para verificar o resultado. Recarregar a biblioteca mantém a camada em memória. Fechar o editor sem salvar descarta as alterações pendentes.

## Dados, segurança e recuperação

`resources/world_editor/placements.json` conserva o esquema 1 e o vínculo ao hash do manifesto. Os registros anteriores mantêm IDs, coordenadas, escala e orientação. A chave opcional `nomade018` registra qualidade, parâmetros, áreas protegidas e exceções por ID. Modelos FOREST usam o prefixo `forest/`. Os IDs da base anterior dependem da ordem dos arquivos verificados e exigem migração explícita se a distribuição mudar.

O salvamento grava um temporário no mesmo diretório, verifica a escrita e copia o arquivo anterior para `.bak` antes da troca. Se o editor rejeitar o arquivo ou o snapshot, preserve o JSON, o temporário e o backup para recuperação. Nunca substitua os dados de outra versão sem conferir o manifesto. A geração manual e o polimento não escrevem em generated nem nas pinturas user://.

A prévia não executa a cena de inspeção, colisões, partículas, frutas, raízes regionais ou o espelho planar. Usa os materiais do jogo, máscaras e um recorte de grama. O jogo carrega os objetos manuais em células de 64 m com LOD1 e colisões simplificadas em árvores e pedras relevantes. A atribuição de novos pontos de frutas a árvores manuais fica fora da base pré-calculada. As 4.862 âncoras da distribuição original permanecem preservadas.

[Comparar a prévia com a versão anterior](NOMADE_COMPARAR_01_8.html) · [Captura direta do painel](screenshots/01_8/after/16.png)
