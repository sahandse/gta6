"""Import licensed JSON data only; never imports upstream application code.
Usage: python tools/import_data.py --atlas PATH --pins PATH --api PATH
The input repositories must be pinned checkouts; revisions are recorded.
"""
import argparse, hashlib, json, pathlib, shutil, subprocess

ROOT = pathlib.Path(__file__).resolve().parents[1]
def revision(path):
    return subprocess.check_output(['git', '-C', str(path), 'rev-parse', 'HEAD'], text=True).strip()
def read(path):
    return json.loads(path.read_text())
def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n')
def atlas_position(coords):
    if coords is None:
        return None
    x,y = coords
    # Documented GTADB -> Atlas registration; never use real-world GPS.
    nx,ny=(2*x+32000)/40000,(-2*y+24000)/40000
    if not (0 <= nx <= 1 and 0 <= ny <= 1):
        return None
    return {'x':nx,'y':ny,'frame':'atlas-v16','precision':'approximate'}
def main():
    p=argparse.ArgumentParser()
    for key in ['atlas','pins','api']: p.add_argument('--'+key, type=pathlib.Path, required=True)
    args=p.parse_args(); records=[]; sources=[]
    def source(key, folder, repo, license, credit):
        sources.append({'id':key,'url':repo,'revision':revision(folder),'license':license,'attribution':credit})
    source('atlas',args.atlas,'https://github.com/lmdatech/gta6-leonida-atlas','CC BY 4.0','GTADB / Map GTA contributors; Yanis v16 cartography; Leonida Atlas data presentation')
    source('players',args.pins,'https://github.com/MussadiqKhan10/gta6-map-data','CC BY 4.0','Leonida Players (https://leonidaplayers.com)')
    source('api',args.api,'https://github.com/jubyuhanna-create/gta-vi','MIT','Copyright (c) 2026 Leonida API contributors')
    raw=args.atlas/'public/assets/street-leonida/maps/gtadb-landmarks-5c1d69f.json'
    for row in read(raw)['landmarks']:
        address=row.get('inGameAddress',''); first=address.split(',')[0].strip()
        records.append({'id':'atlas:'+row['id'],'kind':'locations','name':None if first in ('','?') else first,'description':address,'category':next((t for t in row.get('tags',[]) if not t.startswith('l')),'landmark'),'region':'','sourceId':'atlas','verification':'community','sourceVerified':False,'evidence':row.get('evidence',{}),'position':atlas_position(row.get('inGameCoordinates')),'sourceUrl':'https://map.gtadb.org','details':{'sourceId':row['id'],'tags':row.get('tags',[]),'confidence':row.get('confidence','UNKNOWN')}})
    kinds={'vehicle':'vehicles','collectible':'collectibles','secret':'secrets','activity':'activities'}
    for i,row in enumerate(read(args.pins/'data/pins.json')):
        records.append({'id':f'players:{i}','kind':kinds.get(row['category'],'locations'),'name':row['title'],'description':'','category':row['category'],'region':row.get('region') or '','sourceId':'players','verification':'community','sourceVerified':False,'position':{'x':row['x']/1000,'y':row['y']/1000,'frame':'players-printable-1000','precision':row['precision']},'sourceUrl':row['url'],'details':{'coordinateNote':'Coordinates refer to the source printable map, not the Atlas basemap.'}})
    for path in sorted((args.api/'data').glob('*.json')):
        kind={'radio-stations':'radio','collectibles':'activities'}.get(path.stem,path.stem)
        for row in read(path):
            # Preserve claims without upgrading upstream verified to independent validation.
            details={k:v for k,v in row.items() if k not in ['id','name','description','bio','sourceUrl','verified','source','coordinates']}
            if 'coordinates' in row:details['sourceCoordinates']=row['coordinates']
            details['evidence']=row.get('source','')
            records.append({'id':f"api:{kind}:{row['id']}",'kind':kind,'name':row['name'],'description':row.get('description',row.get('bio','')),'category':row.get('category',row.get('type',row.get('role',''))),'region':row.get('region') or row.get('homeLocation') or '','sourceId':'api','verification':'source_supported' if row.get('verified') else 'speculative','sourceVerified':row.get('verified',False),'position':None,'sourceUrl':row.get('sourceUrl',sources[-1]['url']),'details':details})
    catalog={'schemaVersion':1,'sources':sources,'records':records,'missingCollections':['missions','side_missions'],'notes':['No completeness claim. Source assertions are not independent verification.','Players and API coordinates are not registered to Atlas.','No proprietary photographs, guide text, or AGPL application code imported.']}
    write(ROOT/'assets/data/catalog.json',catalog)
    # Pillow is needed only for the reproducible raster resize, not by the app.
    from PIL import Image
    dest=ROOT/'assets/map/basemap.webp';dest.parent.mkdir(parents=True,exist_ok=True)
    Image.MAX_IMAGE_PIXELS=120_000_000
    with Image.open(args.atlas/'public/assets/gta6-leonida-atlas/basemap.webp') as image:
        image.resize((2048,2048),Image.Resampling.LANCZOS).save(dest,quality=88)
    notices=ROOT/'licenses';notices.mkdir(exist_ok=True)
    for src,name in [(args.api/'LICENSE','LEONIDA_API_MIT.txt'),(args.pins/'README.md','LEONIDA_PLAYERS_DATA.md'),(args.atlas/'public/assets/gta6-leonida-atlas/ATTRIBUTION.md','ATLAS_MAP_ATTRIBUTION.md'),(args.atlas/'public/assets/gta6-leonida-atlas/metadata.json','ATLAS_MAP_METADATA.json')]:shutil.copyfile(src,notices/name)
    manifest={'records':len(records),'atlasMapSha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'catalogSha256':hashlib.sha256((ROOT/'assets/data/catalog.json').read_bytes()).hexdigest(),'sources':sources}
    write(ROOT/'assets/data/manifest.json',manifest)
    print(json.dumps({'total':len(records),'bySource':{s['id']:sum(r['sourceId']==s['id'] for r in records) for s in sources}},indent=2))
if __name__=='__main__':main()
