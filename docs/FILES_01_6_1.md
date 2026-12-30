# Inventário da entrega 01.6.1

O [inventário de arquivos](01_6_1/files.txt) identifica os novos e alterados no pacote em relação aos 508 registros anteriores à retomada. Inclui os parâmetros de importação da biblioteca. Exclui o próprio índice, metadados do editor e do Git, caches e ensaios rejeitados. Os recibos individuais e o [manifesto](../resources/nomade/allowed_assets.json) registram os arquivos de cada modelo. A relação inicial abaixo corresponde ao checkpoint parcial recuperado.

---

## Histórico de desenvolvimento

# Arquivos novos e modificados

- `AGENTS.md`
- `CHANGELOG.md`
- `GALERIA_NOMADE.bat`
- `IMPORTAR_NOMADE_ASSETS.bat`
- `PROCESSAR_NOMADE_ASSETS.bat`
- `README.md`
- `ROADMAP.md`
- `VALIDAR_NOMADE_ASSETS.bat`
- `assets/nomade/ambientcg/active.json`
- `assets/nomade/source/.gdignore`
- `docs/ARCHITECTURE.md`
- `docs/DECISIONS.md`
- `docs/DEVELOPMENT_PROGRESS.md`
- `docs/KNOWN_ISSUES.md`
- `docs/NEXT_STEPS.md`
- `docs/NOMADE_ASSETS_01_6_1.md`
- `docs/NOMADE_ASSETS_LICENSES.md`
- `docs/NOMADE_ASSET_BENCHMARK.md`
- `docs/NOMADE_ASSET_IMPORT.md`
- `docs/TEST_RESULTS.md`
- `docs/WORLD_DESIGN.md`
- `docs/nomade_api_attempt_0161.log`
- `docs/validation_nomade_assets_0161.log`
- `resources/nomade/allowed_assets.json`
- `resources/nomade/ambientcg_selection.json`
- `resources/nomade/official_foliage.gdshader`
- `resources/nomade/terrain.gdshader`
- `scenes/debug/nomade_asset_gallery.tscn`
- `scripts/carpet_grass.gd`
- `scripts/controller.gd`
- `scripts/island.gd`
- `scripts/micrograss.gd`
- `scripts/nomade/assets.gd`
- `scripts/nomade/gallery.gd`
- `scripts/nomade/official_assets.gd`
- `scripts/world.gd`
- `tests/test_nomade_assets.py`
- `tests/validate_nomade.gd`
- `tools/import_ambientcg.py`
- `tools/import_ambientcg_local.py`
- `tools/import_nomade_assets.py`
- `tools/process_nomade_assets.py`
- `docs/FILES_01_6_1.md`

## 01.6.1 · Retomada · CP01, 02 e 04 · 2026-12-29 09:03

Inventário em docs/01_6_1/baseline.json e recuperação em recovery.log. O acompanhamento inclui este registro, ROADMAP, CHANGELOG, DEVELOPMENT_PROGRESS, DECISIONS, TEST_RESULTS, FILES_01_6_1 e checkpoints.log.

## 01.6.1 · CP03 · aquisição concluída · 2026-12-29 09:04

tools/import_nomade_assets.py, resources/nomade/allowed_assets.json e assets/nomade/source/polyhaven/{pine_tree_01,grass_bermuda_01}.

## 01.6.1 · CP05 · processamento · 2026-12-29 09:08

tools/nomade_blend.py, tools/process_nomade_assets.py, assets/nomade/processed/models, resources/nomade/allowed_assets.json e respectivos recibos.

## 01.6.1 · CP06 · galeria e diagnóstico · 2026-12-29 09:10

docs/.gdignore, tests/nomade_gallery.gd, scripts/nomade/gallery.gd, scripts/nomade/official_assets.gd, arquivos GLB.import, docs/screenshots/01_6_1/gallery/.

## 01.6.1 · CP07–13 · integração e LOD · 2026-12-29 09:13

scripts/{island,world,carpet_grass,micrograss,controller}.gd, scripts/nomade/{assets,official_assets}.gd, resources/nomade/{terrain,official_foliage}.gdshader, perfis visual_profile e quality_profiles, importações PNG, tests/nomade_capture.gd e tools/validate_nomade_suite.py.

## 01.6.1 · CP14 · regressão e correção de captura · 2026-12-29 14:06

tests/nomade_capture.gd, tools/validate_nomade_suite.py e docs/01_6_1/legacy_*.log.

## 01.6.1 · CP14 · validação Forward+ · 2026-12-29 14:07

tests/validate_nomade.gd, docs/01_6_1/runtime_final.log.

## 01.6.1 · CP14 · integridade e imagens · 2026-12-29 14:10

tests/{nomade_integrity,check_nomade_evidence,test_nomade_assets,test_import_ambientcg}.py, tools/import_{nomade_assets,ambientcg}.py, docs/screenshots/01_6_1/{gallery,captures} e docs/01_6_1/.

## 01.6.1 · CP15 · desempenho e comparação · 2026-12-29 14:16

tools/report_nomade_benchmark.py, tools/validate_nomade_suite.py, VALIDAR_NOMADE_ASSETS.bat, docs/NOMADE_ASSET_BENCHMARK.md, docs/NOMADE_COMPARAR_01_6_1.html, docs/01_6_1/{benchmark.log,benchmark.jsonl,working_set.log,comparador.log}.

## 01.6.1 · CP16 · entrega local · 2026-12-29 14:19

README, ROADMAP, CHANGELOG, docs/{ARCHITECTURE,DECISIONS,DEVELOPMENT_PROGRESS,KNOWN_ISSUES,NEXT_STEPS,TEST_RESULTS,WORLD_DESIGN,FILES_01_6_1}, guias NOMADE_ASSET*, docs/screenshots/01_6_1/README.md, docs/01_6_1/credits.json, docs/01_6_1/files.txt, tools/process_nomade_assets.py.
