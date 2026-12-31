# Arquitetura ativa · Nômade 01.7A

A ativação continua no coordenador Reborn da ilha nomade. ForestBank estende o leitor de 01.7 e valida os hashes da política, do manifesto e das dependências. forest.gd organiza malhas e retratos por setor e escolhe um LOD por posição. O processamento incremental lê somente o trecho de malha necessário. forest_physics.gd administra formas reutilizáveis separadamente das decisões de câmera. Os pontos de plantio e as raízes derivam de consultas locais compartilhadas em tools/nomade_ground.py. O [guia técnico](NOMADE_01_7A.md) detalha a validação e a cadeia de geração dos derivados.

---

# Arquitetura ativa · Nômade 01.7

O mundo liga a extensão somente ao Nômade da base v001. O carregador bank_017 valida manifestos, arquivos, materiais e malhas antes de ligar reborn.gd. O coordenador mantém lotes por variante e LOD, colisão na camada 3, máscara de solo e material local da água. meadow_017 carrega blocos de grama por distância. Perto da ilha, o mundo distribui as atualizações periódicas do terreno, micrograma e tapete por três quadros. Teleportes e chamadas diretas mantêm a atualização imediata. [Guia técnico](NOMADE_01_7.md).

---

# Arquitetura ativa · Nômade 01.6.1

Somente a ilha com o ID `nomade` recebe a biblioteca visual. `scripts/nomade/assets.gd` carrega o perfil PBR e planeja os LODs das árvores. `official_assets.gd` valida a lista de IDs, os arquivos de cada modelo e os materiais. Terreno, micrograma e tapete consultam a biblioteca da própria ilha. Cada grupo MultiMesh reutiliza uma malha preparada. Uma falha na biblioteca 3D preserva a seleção anterior do terreno e mantém disponíveis os modelos 01.6. As fontes ficam isoladas por `.gdignore`. [Detalhes de integração](NOMADE_ASSETS_01_6_1.md).

---

## Histórico de desenvolvimento

# Renderização 01.5.1
Refino de arrays CPU conhecidos (vértices, normais, cor, UV2, índice), validação de cardinalidade e índice; fallback base. `ensure_visual` protege o streaming e a contagem. Colisão continua na base. Grade de tapete aninhada 120/60/30 com limites próprios.

# Arquitetura 01.5
`CarpetGrass` é independente de `MicroGrass`, reutilizando somente seu índice imutável de triângulos secos. Células locais de 4m, amostra estratificada via hash e grades 96/48/24; a menor grade é subconjunto da maior, suporte pelo triângulo LOD0; filtros adicionais de praia, inclinação, reservas, perfis e pincéis. Fila fatiada por tempo e número de amostras, um buffer 3x4 + custom de 16 floats por lâmina, um MultiMesh/célula, quotas conservadoras. Limpeza segue o ciclo de vida do chunk. `terrain_refinement.gd` divide faces no centróide mantendo arestas; `island.gd` retém o ArrayMesh base para colisões e usa o refinado para renderização LOD0/1. O alterna sem reconstruir a colisão do chunk estável. `vegetation_library.gd` escolhe rock_near.json somente perto; todos os registros vegetais existentes ficam intocados. U registra diagnóstico em JSONL local. `material_library.gd` importa a nova textura via ResourceLoader.

# Micrograma 01.4
`MicroGrass` RefCounted separado do `VegetationLibrary`, integrado após a fila de terreno e da flora existente. Sidecar de triângulos/índice com hashes, cache por ilha, amostragem baricêntrica por setor, MultiMesh e remoção imediata ao trocar de LOD; pincéis locais vinculados ao manifesto. 3 LODs de tufos independentes; quatro LODs do terreno intactos. Carregadores de texturas importadas via ResourceLoader. Ver MICROGRAMA_01_4.md.

# Camada de apresentação 01.3
`world.gd` instancia `Atmosphere` depois da biblioteca de materiais e delega configuração de ambiente, presets e qualidade. `atmosphere.gd` cria WorldEnvironment, sol e planos de névoa; `nordic_sky.gdshader` e `celestial_mist.gdshader` compartilham textura periódica. `surface_water.gdshader` recebe os parâmetros de paleta; `terrain_surface.gdshader` e `vegetation.gdshader` ajustam aparência sem mudar malhas. `controller.gd` alterna perfis, névoa e interface. Geografia, colisões e alocação de chunks não dependem da aparência.

# Arquitetura
Geração offline Python -> snapshot versionado com dados float32 (x,y,z) little-endian por ilha e máscara de água -> GDScript carrega as grades e monta ArrayMesh por chunk com quatro níveis. Amostragem compartilha índices de borda de resolução fina; terreno marítimo retangular, ilha celeste domínio quadrado deformado em silhueta irregular, topo/base se encontram no perímetro. Normais calculadas por diferenças centrais globais, não isoladamente por chunk. LOD0 padrão 32 intervalos por chunk (aprox. 8 m), editável para 64/128 com regeneração. Essa resolução é inicial, não final de gameplay.
A região distante usa proxy de 32x32; dentro de 4200m começa a geração progressiva dos chunks. Mantém proxy até completar os chunks, depois o esconde. Distância de descarregamento 4500m, colisão trimesh apenas LOD0 dentro de 180m. Até 4 trabalhos e limite aproximado de 8.5 ms de fila por frame (uma única tarefa pode ultrapassar). Mantém as grades em RAM, libera nós/malhas ao sair da região. Frustum culling padrão do Godot; não há oclusão explícita. Vegetação MultiMesh provisória. Proxy não tem colisões. Não existe floating origin; coordenadas limitadas a 12 km, futura avaliação multiplayer. Nenhum componente anterior foi substituído.


## Fase 01.1
`material_library.gd` compartilha texturas e materiais por ilha; UV2 guarda umidade da margem e flag de face inferior. `terrain_surface.gdshader` mistura texturas em coordenadas mundiais. `refine_hydrology.py` cria sidecar independente com bytes float32 e índice por chunk/LOD/proxy. `island.gd` verifica SHA-256 de top.bin e associa as malhas de água aos nós visuais, descartadas/trocadas junto com o LOD. Colisão continua exclusivamente na malha de terreno. `generate.py` gera hidrografia antes de ativar um novo snapshot.

## Fase 01.2
`bake_vegetation.py` cria sidecar de posições/normal por tile/LOD/tier e hashes; `vegetation_library.gd` carrega 26 malhas e cria MultiMesh agrupadas por espécie. `world.gd` seleciona chunks próximos por quota, triângulos e prioridade de terreno/física; `island.gd` troca e descarta decoração com o tile. Material shader com albedo/NR compartilhados e fade de detalhe. O topo, fundo, topologia, água e colisão permanecem originais.

## Atualização 01.6 — Nômade
01.6: world.gd habilita NomadeAssets somente no ID nomade e baseline geográfico v001 validado; banco de recursos local, material original preservado, fallback se inicialização falhar. Island troca materiais e grupos locais, sem recriar colisões para alternância. Micrograss e carpet reutilizam máscaras, posições e pinturas. Orçamento de vegetação original continua sendo a base do planejamento; limites extras locais são separados. Nenhum perfil global foi substituído.


## Complemento 01.6 — ambientCG
Complemento ambientCG: source_cache não importado; library possui conversões e recibos; active.json publicado atomicamente; biblioteca local verifica hashes e não modifica recursos globais.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: OfficialAssets (scripts/nomade/official_assets.gd) verifica manifesto e GLBs e carrega sob demanda, somente através do banco local Nômade; scripts compartilhados têm guardas de island.nomade_assets. A camada Bermuda usa a mesma indexação seca e conta superfícies reais. Nenhuma alteração física.
