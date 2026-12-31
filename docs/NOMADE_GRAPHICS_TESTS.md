# Validação gráfica do Nômade 01.8

## 01.8 · CP01 · Diagnóstico · 2026-12-31 00:12

Godot 4.8 Forward+ em 1080p. 16 vistas e painel antes da intervenção. Cinco médias entre 98,49 e 284,43 FPS. Editor com 16 ilhas e 43 entradas.

## 01.8 · CP02 · Solo e rochas · 2026-12-31 00:15

fields.log registrou 2.727 árvores, 1.843 pedras e 7.725 pontos de chão. cp02.log registrou solo e pedra no Forward+. Revisão suavizou a cor do solo e as fraturas.

## 01.8 · CP03 · Vegetação · 2026-12-31 00:16

Ecologia em Godot headless verificou adição, movimento, remoção, exclusão de uma árvore da base e restauração idêntica. A adição afetou 1.152 de 300.000 amostras. Forward+ cp03 registrou 75,93 FPS sob o pinheiro e 83,89 dentro da mata, antes da atmosfera.

## 01.8 · CP04 · Lago · 2026-12-31 00:18

Forward+ cp04 mediu 97,90 FPS na vista do reflexo em Alto antes da atmosfera. O espelho de 576 × 324 registrou a vegetação oposta em mirror.png. Registro sem recursão.

## 01.8 · CP05 · Atmosfera e luz · 2026-12-31 00:19

cp05.log registrou quatro vistas, incluindo manhã e noite. Interior da floresta em Alto a 60,91 FPS antes das partículas. Os feixes dependem do alinhamento das copas com o sol.

## 01.8 · CP06 · Partículas e pós-processamento · 2026-12-31 04:49

cp06.log e cp06.jsonl registraram quatro vistas em Alto, 73 partículas orçadas na fogueira, 71 na margem à noite e 80,01 FPS de média no teste do reflexo. Iniciada exploração prolongada no Médio.

## 01.8 · CP07 · Editor e persistência · 2026-12-31 04:57

editor_after.log confirmou 65 modelos × 4 níveis, pintura, proteção, histórico, persistência em user:// e isolamento. runtime.log comprovou remoção de 403 segmentos na amostra, reversão, colisão manual, F12, cinco perfis e restauração ao visitar as 15 ilhas de controle. Captura 16 em Forward+.

## Executar a validação local

- Execute `VALIDAR_GRAFICOS_NOMADE.bat` com Godot 4.8 console. O primeiro argumento opcional é o caminho do executável. O script usa o ambiente Python local quando presente. A execução completa atualiza as séries de teste atuais e inclui duas sessões de 900 segundos de exploração. O argumento `--reuse-session` após o caminho do executável reaproveita as duas séries de exploração existentes.
- `VALIDAR_GRAFICOS_NOMADE.bat --verify-only` verifica os dados locais, as evidências e recalcula as tabelas a partir dos registros. Esse modo não renderiza novas cenas.
- As referências `before` foram geradas antes da implementação e ficam preservadas. A série `after` mede cinco pontos em Alto. A série `profiles` percorre os mesmos três locais em cada perfil. O teste de SDFGI é separado. A validação de imagens verifica 1920 × 1080, variância, cor magenta, estabilidade, ângulos solares e transformações de câmera. Os testes de cor por amostragem não provam ausência de todo defeito visual.
- O editor é instanciado pelo painel que o plugin usa. O teste grava e relê uma camada isolada em user://. O arquivo real de pintura não é gravado. A abertura headless do editor deixou de alocar o painel de interface. A saída sem vazamento de EditorDock foi verificada no [teste de importação](01_8/editor_import.txt).
- `tests/comparator_018.py` aceita o caminho local do Chrome. A execução usa um perfil temporário, verifica os botões, a transição de galeria, a porcentagem do controle e as 17 comparações no DOM. [Resultado](01_8/comparator.txt).
- O teste offline conferiu 896.825 centros de tufo e 1.750 dentro de pixels da máscara de exclusão. A máscara inclui a hidrografia LOD0, o litoral e as reservas. O shader testa a posição do pivô de cada lâmina para suprimir a vegetação. A contagem offline é de centros e pixels, não uma contagem de fragmentos visíveis na GPU. A altura dos 7.725 pontos adicionais de chão difere do terreno por até 0,000075 m.
- Os testes Forward+ registraram 17.004 âncoras de Reborn, 1.287 raízes de grama amostradas, 1.271 colisores de árvores, 1.573 de rochas, 1.825 árvores e objetos FOREST, 10.432 pontos de sub-bosque, 4.862 âncoras de frutas, 5.692 formas de troncos e toras e 6.274 de raízes. O ensaio de caminhada sobre uma raiz teve 24 contatos em 24 passos. As 15 ilhas de controle mantiveram materiais, água e vegetação.
- A primeira tentativa adicional em Ultra expirou porque o critério legado precisava de oito quadros ociosos consecutivos dentro de um ciclo de 220 ms. As filas estavam vazias. A versão atual observa dois ciclos de tempo real e exige que o mundo esteja pronto para salvar a imagem. A repetição com cinco vistas em Ultra terminou sem falha.

[Logs consolidados](01_8/validation.txt) · [Comparador](NOMADE_COMPARAR_01_8.html) · [Benchmark](NOMADE_GRAPHICS_BENCHMARK.md)

### Conferência visual e repetição de amostras

A revisão dos PNGs detectou estiramento da textura na parede vertical do bloco da vista 03. A versão atual combina as normais e as texturas locais de líquen e de musgo nas três projeções ortogonais. O [registro da rocha](01_8/rock_review.txt) preserva a medição inicial e a nova leitura de 62,76 FPS. A vista 03 no comparador usa a captura da correção.

Todas as 16 comparações do jogo usam transformações de câmera idênticas, pela representação serializada do motor. A prévia do editor usa o mesmo foco, distância e ângulo do teste inicial. Ao alternar perfis em sequência, a altura da câmera da mata no Baixo diferiu em 0,00001 m. O verificador permite até 0,00002 m de arredondamento vertical apenas na repetição entre perfis, mantendo a base, os dois outros eixos e a direção solar idênticos.

No primeiro lote dos perfis, a última checagem de estabilidade coincidiu com uma fase periódica do planejador da grama. O lote sinalizou falha. A medição do lago em Cinemático foi descartada. A checagem passou a aguardar o fim do planejador fora da janela cronometrada. A [repetição isolada](01_8/profiles_retry.txt) passou a 58,25 FPS. A série consolidada conserva as primeiras 14 leituras e a nova amostra.

A captura principal do tronco não isola feixes de luz. As vistas 18 e 21 de Ultra mostram o espalhamento contra o sol e as sombras das copas. A queda de folhas é sutil. Na vista 14 o emissor de índice 4 está ativo. O registro do emissor sozinho não mede quantas folhas estão visíveis em cada quadro.

### Estabilidade no Alto

A primeira tentativa a 60 FPS falhou após o último intervalo íntegro de 630 segundos. Os [dados parciais](01_8/session_2_device_lost.jsonl) e o [erro do dispositivo](01_8/session_2_device_lost.txt) foram preservados. A nova execução usa 45 FPS, mantém 1920 × 1080 com Vulkan Forward+ e o mesmo percurso. O teste rejeita intervalos sem quadro superiores a dois segundos e confere o uso do espelho. O [monitor externo](01_8/gpu_2.csv) lê via nvidia-smi a temperatura, potência e alocação total da placa a cada 30 segundos. Esse valor inclui outros processos.

## 01.8 · CP08 · Otimização, validação e entrega local · 2026-12-31 10:25

VALIDAR_GRAFICOS_NOMADE.bat --verify-only passou com 737 hashes protegidos, 60 PNGs em 1080p, 17 pares, cinco perfis e duas explorações de 900 segundos. Médio com limite de 60 FPS registrou 8.891 passos. Alto com limite de 45 registrou 8.895 passos, 135 respingos e 2.248 atualizações do espelho. A primeira execução em Alto a 60 FPS perdeu o dispositivo Vulkan, sem causa determinada. Não há validação de 15 minutos a 60 FPS no Alto.

A captura 12 passou a aguardar 3,9 segundos de movimento real dos emissores para que a fumaça e as brasas se separem da chama. Todas as imagens do comparador são capturas do Godot. Os 60 PNGs a 1920 × 1080 incluem 34 das comparações, 15 dos perfis, dez vistas complementares e uma de SDFGI. Os espelhos são imagens auxiliares em sua resolução de trabalho.

Os tempos de quadro em exploração chegaram a 55,14 ms no Médio e a 190,24 ms na repetição do Alto. O p99 no Alto foi de 37,72 ms. Há picos durante a exploração, mesmo com a aprovação funcional dos percursos. A medição de longa duração no Médio foi feita antes do ajuste de densidade dos blocos e das últimas alterações de material. Os dados finais dos perfis pertencem ao benchmark de câmeras fixas. Os perfis Baixo, Ultra e Cinemático tiveram testes curtos.
