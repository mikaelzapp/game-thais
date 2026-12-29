# Importação da biblioteca 01.6.1

Abra o projeto completo extraído ou aplique o patch sobre uma cópia do projeto completo 01.6 AmbientCG. Os três ZIPs e mapas já estão incluídos. Não regenere o mundo. Para apenas jogar o visual existente, INICIAR.bat e F5.

Para obter os modelos autorizados, com Godot fechado e internet disponível:

1. Instale Python 3.11+ e Blender (gratuito) se necessário. Execute `py -3 -m pip install Pillow numpy`.
2. `IMPORTAR_NOMADE_ASSETS.bat` — consulta somente os 14 IDs do Poly Haven, baixa glTF/GLB ou Blend e dependências 1K/2K com MD5/tamanho do fornecedor e SHA-256 local. Exibe crédito Powered by Poly Haven. Nenhum 4K/8K solicitado. Cache com retomada por arquivo completo, não por byte; arquivo parcial incompleto reinicia. `--asset pine_tree_01` permite executar um ID autorizado; `--verify` verifica manifesto, fontes, mapas e resultados já existentes; não significa 14 modelos importados. `--terrain-only` atualiza os cinco slots locais.
3. `PROCESSAR_NOMADE_ASSETS.bat` — selecione Blender.exe, se pedido. O script processa os originais localmente, sem autoexec, triangula, ajusta pivô/escala, propõe quatro malhas LOD e exporta GLBs independentes. Original em `assets/nomade/source/polyhaven` com `.gdignore`; processado em `assets/nomade/processed/models`. O cache é validado em novas execuções. Após falha, preserve/mova a pasta danificada antes de repetir, nunca remova originais sem backup. Um lock comum evita concorrência entre importador e processador. Se o processo encerrar abruptamente, confirme que não está em execução antes de remover `.nomade_import.lock`.
4. `GALERIA_NOMADE.bat` — importa no Godot e abre a galeria; setas para asset e LOD. Se falta algum modelo, o banco não é ativado. Nenhum modelo genérico é produzido como substituto.
5. `VALIDAR_NOMADE_ASSETS.bat` — exige explicitamente os modelos e PBR em execução; salva capturas reais dos pontos de inspeção se bem-sucedido. Depois `INICIAR.bat`, F5, I, F8, Y, U e R.

Em caso de falha de rede, use o importador novamente; não há download no runtime. F8 permite desligar os modelos novos sem apagar dados. N retorna ao visual 01.5.1. A versão anterior permanece disponível no ZIP original. A API requer User-Agent identificável e crédito visível no aplicativo de aquisição: https://polyhaven.com/our-api e https://github.com/Poly-Haven/Public-API/blob/master/ToS.md. O uso de arquivos CC0 não exige assinatura paga. A fase não foi executada com Blender/Godot neste ambiente; os scripts e a integração são um checkpoint experimental, não uma instalação garantida.
