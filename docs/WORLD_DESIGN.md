# Direção visual · 01.7

No Nômade, o campo alterna grama baixa e hastes altas com espigas. O sub-bosque recebe arbustos e coníferas jovens. Árvores antigas se destacam nas encostas. As margens usam pedras com musgo e líquen sobre a hidrografia original. Quatro reservas ficam livres para a narrativa. [Vistas em Forward+](NOMADE_COMPARAR_01_7.html).

---

# Direção visual · 01.6.1

A revisão visual do Nômade usa os cinco canais de aplicação do solo, Bermuda junto ao terreno, dois capins médios e detalhes de sub-bosque. Coníferas ocupam as âncoras arbóreas existentes. As quatro reservas, a hidrografia, o relevo e as demais ilhas conservam a base v001. [Vistas lado a lado](NOMADE_COMPARAR_01_6_1.html).

---

## Histórico de desenvolvimento

# Cobertura 01.5.1
11 ilhas elegíveis continuam iguais. Grama 1,8–4,5 cm, grade mais fechada, pequenas aberturas naturais, material base visível. Sem mudanças de geografia, hidrografia, reservas ou altitude.

# 01.5 — Direção da cobertura curta
O tapete de lâminas individuais (2,2–6 cm) se concentra em Nômade, Reino, Planícies, Ancestral, Jardim e Ventos. Moderado em Tropical, Ruínas, Penhascos e Pântanos; esparso em Dragões; excluído de Congelada, Vulcânica, Cristal, Bruxa e Rei Demônio. A grade aninhada e jitter evitam tufos regulares; cores ajustadas por ilha, vento discreto, material fino em distâncias sem malha. Tufos antigos ficam secundários, altura dos modelos grass/tuft reduzida em runtime. A água, áreas narrativas e limites permanecem. Rocha decorativa próxima mais arredondada; nenhuma mudança no mapa-mestre nem na macrogeologia.

# Camada de cobertura 01.4
Gramíneas tridimensionais densas priorizam Nômade, Reino, Planícies, Ancestral, Jardim e Ventos; Ruínas, Tropical, Pântanos, Penhascos, Dragões e Bruxa também recebem cobertura em menor ou distinta densidade. Congelada, Vulcânica, Cristal e Rei Demônio mantêm solo geológico sem nova grama. A camada é decorativa, sem recursos coletáveis, com exclusões narrativas/hídricas; nenhum relevo, ilha, lago, marcador ou mecânica nova alterado.

# Direção artística 01.3
A identidade nórdica é expressa pela luz quente de manhã, azuis acinzentados de montanhas distantes, oceanos profundos, névoa suave, sombras de contato e materiais terrosos discretos. Presets Manhã de Âmbar, Dia Escandinavo, Crepúsculo dos Fiordes e Névoa do Norte são estados selecionáveis, não ciclo climático. Ilhas nas nuvens continuam massas geológicas reais; os bancos translúcidos apenas compõem a atmosfera visual. As 16 ilhas, biomas e áreas narrativas permanecem como antes.

# World Design
Escala 1 unidade = 1 m; mundo 24.000 × 24.000 m. Coordenadas X/Z, envelopes horizontais e picos reais do snapshot.
| Ilha | X | Z | Dimensões m | Altitude referência | Pico real m | Chunks | Bioma |
|---|---:|---:|---|---:|---:|---:|---|
| Ilha do Nômade | -2500 | -1250 | 600 × 500 | 0 | 44.06 | 6 | temperada |
| Ilha do Reino | -3000 | -3550 | 4000 × 3000 | 0 | 650.00 | 192 | temperada |
| Ilha das Planícies | 3800 | 1000 | 5000 × 4000 | 0 | 287.17 | 320 | planicies |
| Floresta Ancestral | -7600 | 2800 | 3500 × 3000 | 0 | 800.00 | 168 | bambu |
| Cordilheira Congelada | -4700 | -8750 | 5000 × 4000 | 0 | 2400.00 | 320 | neve |
| Ilha Vulcânica | 8500 | -7900 | 4000 × 3500 | 0 | 1800.00 | 224 | vulcanico |
| Ilha dos Pântanos | -1700 | 6800 | 3000 × 2500 | 0 | 120.00 | 120 | pantano |
| Ilha Tropical | 7600 | 8200 | 3000 × 2500 | 0 | 400.00 | 120 | selva |
| Ilha dos Penhascos | 8200 | -2900 | 2500 × 2000 | 0 | 949.91 | 80 | rocha |
| Ilha das Ruínas | -8400 | -3400 | 2000 × 1500 | 0 | 248.93 | 48 | temperada |
| Jardim dos Céus | -4500 | 1700 | 2500 × 2000 | 600 | 818.91 | 80 | celestial |
| Templo dos Ventos | 2100 | -4400 | 3000 × 2500 | 1000 | 1344.29 | 120 | rocha |
| Ilha de Cristal | -9200 | -8100 | 2000 × 2000 | 1400 | 1750.00 | 64 | neve |
| Domínio da Bruxa | 3200 | 6600 | 3500 × 3000 | 1800 | 2250.00 | 168 | corrompido |
| Santuário dos Dragões | -6000 | 8500 | 1500 × 1200 | 2500 | 2782.52 | 30 | rocha |
| Domínio do Rei Demônio | 10000 | 1000 | 4000 × 3000 | 3000 | 3500.00 | 192 | cinzas |

Marcadores e elementos de água: `generated/snapshots/v001/manifest.json`. Mapas reais na pasta `maps`. A geografia nórdica predomina; região tropical explicitamente preservada conforme especificação.

## Refinamento 01.1
As 16 ilhas e todas as coordenadas acima continuam iguais. Novas paletas: areia clara na costa, terra/grama/musgo temperados, rocha cinza triplanar nas encostas, basalto e cinzas na vulcânica, neve/gelo na congelada, lama no pântano, rocha roxa/cristal na ilha de Cristal e no domínio da Bruxa, solo corrompido e cinzas no domínio demoníaco. Cotas hídricas refinadas no sidecar `generated/hydrology/v001/report.json`; as cotas antigas no manifesto do snapshot são preservadas como registro de geração, não usadas na renderização desta revisão.

## Fase 01.2
Sem alterações de coordenadas, dimensões, altitudes, água ou reservas. Flora por bioma: pinheiros/carvalhos e capim no Nômade/Reino/Ruínas; gramíneas/flores e arbustos nas Planícies; bambus, árvores ancestrais e samambaias na Floresta; coníferas e rochas abaixo da linha fria; rocha e vegetação morta esparsa na vulcânica e no Demônio; juncos/mato e árvores secas no Pântano; palmeiras e samambaias na Tropical; cristais e rochas na ilha de Cristal; árvores secas no domínio da Bruxa; vegetação celeste nas regiões apropriadas. Distribuição por manchas, não simulação botânica.

## Atualização 01.6 — Nômade
01.6 exclusivamente Nômade: dimensão 600 × 500 m, seed 12001, 6 chunks, quatro marcadores/reservas mantidos. Praia arenosa, clareira inicial protegida, bosque temperado com pinheiros e carvalhos, colinas e margens do lago com vegetação apropriada. Composição deriva da geometria e das posições existentes, sem alteração de topografia, hidrografia, rotas ou marcadores. Nenhuma outra ilha recebe a variante local.


## Complemento 01.6 — ambientCG
Nômade: materiais fotogramétricos candidatos de solo florestal, gramado com musgo, areia, casca e pedra; gramíneas e árvores 3D continuam existentes. As demais ilhas não são alvo.


## Entrega completa — ambientCG local
Três ZIPs do usuário integrados em 1K, perfil parcial ativo; restantes materiais 01.6 preservados. Veja `docs/NOMADE_AMBIENTCG_LOCAL.md` (ou `NOMADE_AMBIENTCG_LOCAL.md` dentro de docs). Esta atualização sucede as notas anteriores de ausência de assets. Testes gráficos pendentes.


## Histórico · 01.6.1 parcial antes da retomada
01.6.1: Nômade exclusivamente, Ground078 em solo florestal, Ground110 em solo pedregoso, Grass004 em áreas verdes. Modelos autorizados mapeados a posições anteriores, incluindo coníferas em vez de carvalhos apenas quando o banco estiver completo. Sem mudanças topográficas ou narrativas.
