# Gráficos do Nômade · 01.8

Abra o projeto em Godot 4.8, Forward+ com Vulkan. Execute a cena de inspeção pelo F5. O ponto de partida é Médio, exceto se houver um perfil salvo no Thais World. As opções locais só entram em uso no Nômade v001. O painel de desempenho é F3.

| Controle | Função |
|---|---|
| Y | Alterna Baixo, Médio, Alto, Ultra e Cinemático enquanto 01.8 está ligada |
| P | Alterna manhã, dia, entardecer, nebuloso e Lua de inverno no Nômade |
| F12 | Alterna o conjunto de efeitos 01.8 e os materiais anteriores, mantendo as edições |
| F10 e F11 | Percorrem as vistas da floresta e alternam FOREST |
| F9, F8 e N | Preservam os atalhos de comparação de Reborn, biblioteca oficial e terreno |
| F2 | Alterna voo e caminhada física |

## Perfis

| Perfil | Copas próximas | Grama por bloco | Cascatas e alcance | SSAO | Névoa volumétrica | Espelho padrão | Partículas |
|---|---|---:|---|---|---|---|---:|
| Baixo | LOD1 ou 2 | 51% | 2 até 75 m | desligado | desligada | desligado | 32% |
| Médio | LOD0 ou 1 | 85% | 4 até 127 m | sim | reduzida | opcional | 58% |
| Alto | LOD0 | 93% | 4 até 171 m | sim | 119 m | 576 × 324 | 77% |
| Ultra | LOD0 ampliado | 98,5% | 4 até 223 m | sim e SSIL | 146 m | 768 × 432 | 93% |
| Cinemático | LOD0 ampliado | 100% | 4 até 276 m | sim e SSIL | 172 m | 1024 × 576 | 100% |

As porcentagens de grama incidem sobre o orçamento do LOD antes do descarte ecológico. A densidade visual também depende da copa e da umidade. O perfil de jogo compartilha o índice de qualidade anterior até Ultra. O Cinemático usa o mesmo índice 3 e amplia alcance e resolução em 01.8. O alvo de sombras é o do projeto. Os perfis controlam cascatas, distância, suavização, bias e normal bias sem trocar a resolução global das outras ilhas.

## Ajustes do editor

O botão **Salvar alterações para o jogo** grava a qualidade e as intensidades alteradas. O valor neutro é 1 e os limites são 0 e 2. As configurações individuais ficam em `nomade018.settings`.

| Controle | Chave | Efeito |
|---|---|---|
| Solo de pinheiros | pine18 | Acúmulo de agulhas, solo orgânico e rarefação da grama |
| Folhas caídas | litter18 | Cama de folhas sob caducifólias e fração dos detalhes pré-calculados |
| Grama | grass18 | Fração de lâminas mantidas nas áreas permitidas |
| Detalhe da rocha | rock_detail18 | Leitura mineral, fissuras e erosão |
| Deslocamento | displacement18 | Relevo visual limitado a 5,3 cm nas pedras |
| Névoa | fog | Densidade atmosférica e dos volumes locais |
| Sol | sun | Energia do horário selecionado |
| Sombras | shadow | Opacidade das sombras direcionais |
| Brilho emissivo | emission | Emissão da fogueira, partículas e habilitação de glow |
| Vento | wind18 | Movimento da vegetação, água, névoa e partículas |
| Água | water | Escala e ativação do espelho. No Médio, use acima de 1,10. Em até 0,10 o espelho desliga |
| Partículas | particles | Fração do conjunto de nove emissores com teto de 440 partículas |

Valores acima de 1 podem saturar limites de geometria, opacidade ou emissão. A prévia usa o mesmo shader do lago com reflexão ambiental. A segunda câmera, partículas, adaptação de horário e interação com o personagem são avaliadas pelo F5.

SDFGI permanece experimental. Para avaliar, acrescente `-- --nomade-sdfgi` na linha de comando do jogo e selecione Ultra ou Cinemático. A [tabela de desempenho](NOMADE_GRAPHICS_BENCHMARK.md) inclui uma amostra de custo. O HDR é interno e a saída depende do monitor e do sistema.
