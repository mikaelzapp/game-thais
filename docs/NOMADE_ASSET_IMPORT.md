# Uso e reprodução · Nômade 01.6.1

A cópia completa já inclui fontes, recibos, texturas, GLBs e configurações de importação. Extraia para uma pasta nova. Abra `phase01/project.godot` no Godot 4.8 e aguarde a importação antes de usar F5. O jogo funciona localmente sem Blender, Python ou conexão de rede. Mantenha o nome interno do projeto para conservar as pinturas existentes. Não execute o gerador do mundo.

## Conferência sem reconstruir

Na raiz de uma cópia de trabalho, com o editor fechado e o executável de console do Godot 4.8 disponível, use Python 3.11 ou superior. Nesta entrega foi usado Python 3.12. A suíte grava logs e atualiza capturas na própria cópia. Preserve uma cópia das evidências antes de repetir.

```powershell
py -3 -m pip install -r tools/requirements.txt
py -3 -B tools/import_nomade_assets.py --verify
py -3 -B tools/validate_nomade_suite.py "C:\Godot\Godot_console.exe" --benchmark
```

Troque o caminho do exemplo pelo executável local. A suíte roda testes Python, importação, seis validadores headless, galeria, verificação em Forward+, capturas e auditoria das imagens. O argumento opcional `--benchmark` adiciona 33 medições e verifica os dados. Para uma etapa isolada use `--only` com `offline`, `import`, `legacy`, `gallery`, `runtime`, `captures` ou `benchmark`. A auditoria de capturas pode ser executada por `py -3 -B tests/check_nomade_evidence.py` quando os logs gráficos estiverem disponíveis. O relatório de uma nova coleta pode ser salvo em um arquivo novo com `py -3 -B tools/report_nomade_benchmark.py --out docs/medicao_nova.md`. O monitor de memória do Windows foi uma coleta complementar da máquina da entrega.

Sem Python, `GALERIA_NOMADE.bat` permite navegar entre materiais e modelos com as setas horizontais e escolher os LODs com as verticais. `VALIDAR_NOMADE_ASSETS.bat` importa, exige PBR e modelos ativos em Forward+ e executa as capturas em 1920×1080. Os dois atalhos aceitam o caminho do Godot como primeiro argumento.

## Manutenção das fontes

1. Verifique o [manifesto](../resources/nomade/allowed_assets.json), a [origem](NOMADE_ASSETS_LICENSES.md) e os recibos. O comando `--verify` confere o estado existente. A biblioteca completa deve registrar 14 processados e três materiais importados.
2. Apenas para recuperar fontes ausentes numa cópia, `IMPORTAR_NOMADE_ASSETS.bat` usa o importador limitado aos IDs autorizados. Para uma fonte, use `py -3 tools/import_nomade_assets.py --asset pine_tree_01`. Um ZIP Blend local pode ser fornecido com `--local-zip "fern_02=C:\fontes\fern_02_1k.blend.zip"`. O importador confere nomes, limites e caminhos antes de extrair. `--terrain-only` remapeia os cinco slots a partir dos três materiais existentes.
3. `PROCESSAR_NOMADE_ASSETS.bat` usa Blender sem interface. A versão testada foi 4.5.9 LTS. Para um único objeto, execute `blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/process_nomade_assets.py -- --asset fern_02`. A receita atual seleciona objetos dos arquivos Blend. Os resultados válidos são reutilizados e os originais ficam sob `.gdignore`.
4. O importador e o processador compartilham `.nomade_import.lock`. Em caso de interrupção, confira se nenhum processo ainda o usa. Em caso de hash divergente, preserve a pasta afetada e recupere uma cópia confiável. Um hash local detecta mudança em relação ao recibo. Evite pacotes de procedência desconhecida.
5. Preserve os arquivos `.import` dos GLBs e PNGs para manter os parâmetros de simplificação e compressão. Após mudar uma fonte, valide as quatro malhas e as vistas da galeria antes de comparar as câmeras na ilha.
