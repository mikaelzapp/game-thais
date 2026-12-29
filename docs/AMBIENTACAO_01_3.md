# Atmosfera 01.3
## Uso
P — cicla 4 perfis; B — habilita/desabilita as névoas das ilhas celestes; H — esconde/restaura a interface, fechando mapa e menu; F1 — controles; F3 — dados; T — teletransporte; V — vegetação. A manhã de âmbar inicia por padrão. Os perfis são editáveis no JSON, reinicie para reler.

## Composição e performance
Sky com textura de nuvens periódica 512×512 compartilhada, radiância 128, atualização incremental por preset. Luz solar quente, ambiente do céu e tonemapping Filmic, neblina com perspectiva aérea; SSAO nos perfis de qualidade média/alta/ultra. 3 planos de névoa estilizada por ilha celeste (18 total); próximos à câmera desaparecem para não bloquear exploração. Desligados em Baixa/Inspeção ou por B. O shader de água usa a profundidade da geometria opaca para graduar a cor, aproximar espuma e variar transparência. Ondulação apenas na normal; água física e contorno não mudam. Terreno recebe transições menos agressivas, escala reduzida e detalhe de normal suavizado; vegetação recebe transmissão aproximada de luz e variação de vento. Mesmos modelos, posições, orçamento e instâncias de 01.2.

## Referência técnica
Godot 4.8 Environment: https://docs.godotengine.org/en/4.8/classes/class_environment.html
Sky shader: https://docs.godotengine.org/en/latest/tutorials/shaders/shader_reference/sky_shader.html
Profundidade reverse-Z: https://docs.godotengine.org/en/stable/tutorials/shaders/advanced_postprocessing.html

## Validação
O arquivo `validation_atmosphere.log` contém os resultados offline, não screenshots. Para verificar no Windows, abrir F5, observar água, sombra, névoa, F3 e testar P/B/H. Depois fechar Godot e executar `VALIDAR_AMBIENTACAO.bat`, `VALIDAR_MUNDO.bat`, `VALIDAR_REFINAMENTO.bat`, `VALIDAR_VEGETACAO.bat`. Se houver erro de shader, salvar a mensagem inteira. Nenhuma alteração foi publicada.
