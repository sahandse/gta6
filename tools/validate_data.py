"""Validate the shipped offline snapshot and its coordinate boundaries."""
import hashlib,json,pathlib
root=pathlib.Path(__file__).resolve().parents[1]
catalog=json.loads((root/'assets/data/catalog.json').read_text())
manifest=json.loads((root/'assets/data/manifest.json').read_text())
assert catalog['schemaVersion']==1
town=json.loads((root/'assets/data/town_catalog.json').read_text())
town_manifest=json.loads((root/'assets/data/town_manifest.json').read_text())
assert hashlib.sha256((root/'assets/data/town_catalog.json').read_bytes()).hexdigest()==town_manifest['catalogSha256']
assert len(town['records'])==town_manifest['records']
assert town['sources'][0]['license']=='CC BY 4.0'
game=json.loads((root/'assets/data/game_map_catalog.json').read_text())
game_manifest=json.loads((root/'assets/data/game_map_manifest.json').read_text())
assert hashlib.sha256((root/'assets/data/game_map_catalog.json').read_bytes()).hexdigest()==game_manifest['catalogSha256']
assert len(game['records'])==game_manifest['records']
for path,expected in game_manifest['assets'].items():
 assert hashlib.sha256((root/path).read_bytes()).hexdigest()==expected,path
sources={s['id'] for s in catalog['sources']+town['sources']+game['sources']}
assert len(catalog['records'])==manifest['records']
records=catalog['records']+town['records']+game['records']
assert len({r['id'] for r in records})==len(records)
for record in records:
    assert record['sourceId'] in sources
    for key in ['id','kind','description','category','region','sourceUrl']:
        assert isinstance(record[key],str), (record['id'],key)
    assert record['name'] is None or isinstance(record['name'],str)
    assert record['verification'] in ['community','source_supported','speculative','published','source_map']
    if record['position']:
        position=record['position']
        assert 0<=position['x']<=1 and 0<=position['y']<=1
        if position['frame']=='atlas-v16':assert record['sourceId']=='atlas'
        if position['frame']=='open-gta-map-1024':assert record['sourceId']=='openmap'
    if record['sourceId']=='api' and not record['sourceVerified']:
        assert record['verification']=='speculative'
for path,key in [('assets/data/catalog.json','catalogSha256'),('assets/map/basemap.webp','atlasMapSha256')]:
    assert hashlib.sha256((root/path).read_bytes()).hexdigest()==manifest[key],path
print(f'Validated {len(records)} stored records and {len(game_manifest["assets"])+3} asset checksums.')
official=json.loads((root/'assets/official/manifest.json').read_text())
for image in official.values():
 assert (root/image['path']).is_file()
 assert image['sourceUrl'].startswith('https://www.rockstargames.com/')
 assert image['credit']=='© Rockstar Games / Take-Two Interactive'

cheats=json.loads((root/'assets/data/cheats_catalog.json').read_text())
assert cheats['schemaVersion']==1 and cheats['sources'][0]['id']=='gta6life'
assert len(cheats['records'])==61
assert len({r['id'] for r in cheats['records']})==61
for record in cheats['records']:
    assert record['kind']=='cheats' and record['sourceId']=='gta6life'
    assert record['verification']=='published' and record['sourceUrl'].startswith('https://gta6-life.com/')
    arrows=record['details']['input'].split()
    assert len(arrows)==len(record['details']['inputWords'].split(','))
    assert all(arrow in {'\u2191','\u2193','\u2190','\u2192'} for arrow in arrows)
    assert record['details']['challenge'] and record['details']['datasetUpdated']
print(f"Validated {len(cheats['records'])} GTA6 LIFE cheat records.")
