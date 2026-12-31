"""Build the local adaptation ledger from embedded Sketchfab credits and the Poly Haven catalogue."""
from import_forest_017a import load,save,DOC,CONF,LOCK,OUT,COPY
authors={
    'island_tree_01':'Rico Cilliers e Rob Tuytel','island_tree_03':'Rico Cilliers e Rob Tuytel',
    'tree_small_02':'Rico Cilliers','fir_sapling_medium':'Rico Cilliers e Rob Tuytel',
    'pine_sapling_small':'Rico Cilliers e Rob Tuytel','shrub_03':'Rico Cilliers',
    'weed_plant_02':'Rico Cilliers e Rob Tuytel','rock_07':'Jenelle van Heerden',
    'rock_moss_set_01':'Kless Gyzen','rock_moss_set_02':'Kless Gyzen','leafy_grass':'Charlotte Baglioni',
    'lichen_rock':'Rico Cilliers','mossy_rock':'Rob Tuytel'}
inventory=load(DOC/'inventory.json')
policy=load(LOCK)
models=load(CONF/'manifest_017a.json')
origins={v:k for k,v in policy['sources'].items()}
records={}
lines=['# Créditos dos recursos de terceiros · Nômade 01.7A','',
'Estas atribuições acompanham os derivados, inclusive o atlas de silhuetas. Preservar este arquivo ao distribuir uma versão com os modelos. Os originais de novos_assets ficam fora do pacote. A licença de cada GLB está em asset.extras do próprio arquivo, transcrita no [inventário](01_7a/inventory.json). Para ZIPs, os links apontam ao catálogo do autor.','',
'| Licença | Modificação | Redistribuição | Condições |','|---|---|---|---|',
'| [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Sim | Sim | Manter créditos, fonte, licença e indicação das mudanças. Sem sugerir endosso. |',
'| [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Sim | Sim | [Política dos assets Poly Haven](https://polyhaven.com/license). Créditos informativos. |','',
'Os caminhos abaixo são relativos a assets/nomade. A transformação comum inclui recorte por exemplar, escala métrica uniforme, alinhamento de pivô e níveis de detalhe, adaptação de UV, simplificação, mapas comprimidos e retratos distantes. Os arquivos de malha ficam em forest/<id>.bin, as texturas em forest/maps e o atlas em forest/portraits_leaf.png. O [registro em JSON](01_7a/attributions.json) associa cada original aos derivados diretos. O [manifesto](../resources/nomade/forest/manifest_017a.json) discrimina materiais por superfície e os hashes dos resultados.','',
'Os recursos já tratados em 01.7 permanecem em reborn, com o detalhamento no [manifesto 01.7](../resources/nomade/reborn/manifest_017.json). A camada inicial mantém os [créditos dos 17 itens oficiais](01_6_1/credits.json) e a [allowlist](../resources/nomade/allowed_assets.json). A casca de pine_tree_01 e o musgo de mossy_rock dão detalhe às junções. As raízes procedurais usam casca do pacote de carvalhos.','']
for filename,item in inventory.items():
    origin=origins.get(filename)
    ids=[k for k,v in models['variants'].items() if v['origin']==origin]
    derivatives=['forest/'+k+'.bin' for k in ids]
    if filename.endswith('.glb'):
        src=item['source']
        assert src['license'].startswith('CC-BY-4.0 ')
        author,title,url,lic=src['author'],src['title'],src['source'],'CC-BY-4.0'
    else:
        title=filename.split('_2k')[0]
        author,url,lic=authors[title],'https://polyhaven.com/a/'+title,'CC0-1.0'
    notes='Separação, normalização e LODs.'
    if origin=='cloud':notes='Nuvem de pontos sem faces. Apenas inspeção, sem malha de jogo.'
    elif filename==COPY:notes='Mesmo conteúdo interno que o arquivo sem sufixo. Sem segundo processamento.'
    elif filename=='rock_moss_set_01_2k.blend.zip':notes='Conferência de origem. A versão completa sem .blend fornece o conjunto usado.'
    elif not origin:
        notes='Reutilização da conversão 01.7, com os mapas disponíveis no pacote local.'
        derivatives=['reborn/'+title+'/']
    elif origin in ['cave','oakscan']:notes='Digitalização com enxerto de copa do pacote Oak trees de LOLIPOP, ajuste de colar e musgo.'
    elif origin=='oak':
        notes+=' As copas oak_05 e oak_06 integram cave e oakscan. A casca também reveste as raízes.'
        derivatives+=['forest/cave.bin','forest/oakscan.bin','forest/roots.bin']
    elif origin=='mighty':
        notes+=' Folhagem reutilizada nas copas adicionais de outros modelos. mighty_1 como árvore integral foi excluída.'
        derivatives+=['forest/'+k+'.bin' for k,v in models['variants'].items() if k not in ids and any(m=='mighty_1' for m,_,_ in v['lods'][0])]
    elif origin=='mixed':notes+=' Seleção por espécie e estação, ancoragem de frutos originais do jogo.'
    elif ids:notes+=' Ajuste de galhos e folhagens conforme a estrutura disponível.'
    if ids:
        derivatives.append('forest/portraits_leaf.png')
        materials={m for k in ids for lod in models['variants'][k]['lods'] for m,_,_ in lod}
        for m in sorted(materials):
            if m=='mighty_1' and origin!='mighty':continue
            for p in models['materials'][m].values():
                if isinstance(p,str):derivatives.append('forest/'+p)
    records[filename]=dict(author=author,source=url,title=title,license=lic,sha256=item['sha256'],modification=True,redistribution=True,changes=notes,derivatives=sorted(set(derivatives)))
    lines+=[f'## [{title}]({url})','',f'{author} · {lic}', '', f'`{filename}`', '', f'SHA-256 `{item["sha256"]}`','',notes]
    if ids:lines+=['','IDs de origem · '+', '.join(ids)]
    lines+=['']
save(DOC/'attributions.json',records)
(DOC.parent/'THIRD_PARTY_ASSETS.md').write_text('\n'.join(lines),encoding='utf8')
print('PASS origin and adaptation records',len(records))
