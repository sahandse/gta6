"""Validate the shipped offline snapshot and its coordinate boundaries."""
import hashlib,json,pathlib
root=pathlib.Path(__file__).resolve().parents[1]
catalog=json.loads((root/'assets/data/catalog.json').read_text())
manifest=json.loads((root/'assets/data/manifest.json').read_text())
assert catalog['schemaVersion']==1
sources={s['id'] for s in catalog['sources']}
records=catalog['records']
assert len({r['id'] for r in records})==len(records)==manifest['records']
for record in records:
    assert record['sourceId'] in sources
    for key in ['id','kind','description','category','region','sourceUrl']:
        assert isinstance(record[key],str), (record['id'],key)
    assert record['name'] is None or isinstance(record['name'],str)
    assert record['verification'] in ['community','source_supported','speculative']
    if record['position']:
        position=record['position']
        assert 0<=position['x']<=1 and 0<=position['y']<=1
        if position['frame']=='atlas-v16':assert record['sourceId']=='atlas'
    if record['sourceId']=='api' and not record['sourceVerified']:
        assert record['verification']=='speculative'
for path,key in [('assets/data/catalog.json','catalogSha256'),('assets/map/basemap.webp','atlasMapSha256')]:
    assert hashlib.sha256((root/path).read_bytes()).hexdigest()==manifest[key],path
print(f'Validated {len(records)} records and 2 asset checksums.')
