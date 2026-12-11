"""Import pinned Open GTA 6 Map data, source-linked screenshots and original pins.
Also package Rockstar's unmodified-content official poster (color-managed/resized).
No generated imagery, invented coordinates or invented names are accepted.
"""
import argparse,collections,hashlib,json,math,pathlib,re,shutil,subprocess
from PIL import Image,ImageOps,ImageCms
ROOT=pathlib.Path(__file__).resolve().parents[1]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def write(p,data):p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
def norm(s):return re.sub(r'[^a-z0-9]+','',s.casefold())
def main():
 p=argparse.ArgumentParser();p.add_argument('--source',type=pathlib.Path,required=True);p.add_argument('--poster',type=pathlib.Path,required=True);p.add_argument('--reuse-sheets',action='store_true');args=p.parse_args();pub=args.source/'public'
 revision=subprocess.check_output(['git','-C',str(args.source),'rev-parse','HEAD'],text=True).strip();base='https://github.com/fbritoferreira/gta6';host='https://fbritoferreira.github.io/gta6/'
 categories=json.loads((pub/'data/categories.json').read_text());cat={c['key']:c for c in categories['kinds']};removed={r['id'] for r in json.loads((pub/'data/removed.json').read_text())}
 locations=json.loads((pub/'data/locations.json').read_text());places=json.loads((pub/'data/places.json').read_text());rows=[];dropped=[]
 for row in locations+places:
  if row['id'] in removed or row.get('confidence') in ['unverified','rumor','speculative'] or not row.get('name'):
   dropped.append(row['id']);continue
  if not all(isinstance(row.get(k),(int,float)) and math.isfinite(row[k]) and 0<=row[k]<=1024 for k in ['x','y']):raise ValueError(('Invalid coordinates',row['id']))
  if row['kind'] not in cat:raise ValueError(('Unknown category',row['kind']))
  # Deduplicate only explicit same_as, or identical names within one source map unit.
  match=next((r for r in rows if row.get('same_as')==r['id'] or (norm(row['name'])==norm(r['name']) and math.hypot(row['x']-r['x'],row['y']-r['y'])<=1)),None)
  if match is not None:dropped.append(row['id']);continue
  rows.append(row)
 photos=[]
 for row in rows:
  if row.get('screenshot'):
   path=pub/row['screenshot']
   if not path.resolve().is_relative_to((pub/'screenshots').resolve()):raise ValueError('Screenshot path escapes source directory')
   if not path.is_file():raise ValueError(('Missing source screenshot',row['id']))
   photos.append((row,path))
 # Contact sheets preserve every source-linked screenshot, padded rather than cropped.
 image_refs={};media=ROOT/'assets/game_media';media.mkdir(parents=True,exist_ok=True)
 for offset in range(0,len(photos),16):
  sheet=Image.new('RGB',(1024,576),'#101820');path=media/f'photos-{offset//16:03}.webp'
  for slot,(row,src) in enumerate(photos[offset:offset+16]):
   with Image.open(src) as raw:im=ImageOps.contain(raw.convert('RGB'),(256,144),Image.Resampling.LANCZOS) if not (args.reuse_sheets and path.exists()) else None
   x=(slot%4)*256;y=(slot//4)*144;sheet.paste(im,(x+(256-im.width)//2,y+(144-im.height)//2)) if im is not None else None
   image_refs[row['id']]={'path':str(path.relative_to(ROOT)),'crop':[x,y,256,144],'caption':'تصویر ثبت‌شده در منبع بازی','sourceUrl':host+row['screenshot'],'credit':'Game content © Rockstar Games / Take-Two; capture via Open GTA 6 Map contributors','sourceSha256':sha(src),'type':'source-linked-game-screenshot'}
  if not (args.reuse_sheets and path.exists()):sheet.save(path,quality=78,method=6)
 # The interactive cartography and its points share the documented 0..1024 frame.
 raster=Image.new('RGB',(4096,4096),'#0c2836')
 for y in range(4):
  for x in range(4):
   tile=pub/f'tiles/day/0/0,{y},{x}.webp'
   with Image.open(tile) as im:raster.paste(im.convert('RGB'),(x*1024,y*1024))
 raster.resize((2048,2048),Image.Resampling.LANCZOS).save(ROOT/'assets/map/gameplay.webp',quality=90,method=6)
 # Original Rockstar poster is a separate, unregistered coordinate frame.
 with Image.open(args.poster) as raw:
  if raw.info.get('icc_profile'):
   import io
   im=ImageCms.profileToProfile(raw,ImageCms.ImageCmsProfile(io.BytesIO(raw.info['icc_profile'])),ImageCms.createProfile('sRGB'),outputMode='RGB')
  else:im=raw.convert('RGB')
  im.thumbnail((3400,4096));poster_size=im.size;im.save(ROOT/'assets/map/official-leonida.webp',quality=90,method=6)
 pins=json.loads((pub/'icons/pins/index.json').read_text());icons=Image.new('RGBA',(512,math.ceil(len(pins)/8)*64),(0,0,0,0));iconrefs={}
 for i,key in enumerate(pins):
  path=pub/f'icons/pins/{key}.webp'
  with Image.open(path) as im:im=ImageOps.contain(im.convert('RGBA'),(48,56),Image.Resampling.LANCZOS)
  x=(i%8)*64;y=(i//8)*64
  if y+64>icons.height:raise ValueError('Icon sheet overflow')
  icons.paste(im,(x+(64-im.width)//2,y+(64-im.height)//2),im);iconrefs[key]=[x,y,64,64]
 icons.save(ROOT/'assets/map/game-icons.webp',lossless=True)
 groups={'Collectibles':'collectibles','Activities':'activities','Crime':'activities','Places':'locations','Other':'locations'}
 records=[]
 for row in rows:
  c=cat[row['kind']];kind=groups.get(c['group'],'locations');idtype=re.sub(r'-\d+$','',row['id']);icon=row['kind'] if row['kind'] in iconrefs else idtype if idtype in iconrefs else None
  records.append({'id':'openmap:'+row['id'],'kind':kind,'name':row['name'],'description':row.get('description') or row.get('service') or '', 'category':row.get('type') or c['name'],'region':row.get('area') or row.get('region') or '', 'sourceId':'openmap','verification':'source_map','sourceVerified':False,'sourceUrl':host+'l/'+row['id']+'/','spoiler':kind=='collectibles','position':{'x':row['x']/1024,'y':row['y']/1024,'frame':'open-gta-map-1024','precision':'source-reported'},'image':image_refs.get(row['id']),'details':{'sourceId':row['id'],'mapKind':row['kind'],'group':c['group'],'iconCrop':iconrefs.get(icon),'sourceConfidence':row.get('confidence','not_provided'),'evidenceUrls':row.get('source_urls',[]),'attribution':'Open GTA 6 Map (fbritoferreira), CC BY 4.0'}})
 # Attach a source screenshot to old roster rows only on exact, unambiguous model-name matches.
 overrides={};town=json.loads((ROOT/'assets/data/town_catalog.json').read_text())
 photo_names=collections.defaultdict(list)
 for row,path in photos:photo_names[norm(row['name'])].append(row)
 for old in town['records']:
  if old['kind'] not in ['vehicles','weapons']:continue
  candidates=[norm(old['name'])];maker=old['details'].get('manufacturer') or ''
  if maker and old['name'].casefold().startswith(maker.casefold()+' '):candidates.append(norm(old['name'][len(maker):]))
  matches=[r for k in candidates for r in photo_names.get(k,[]) if (old['kind']=='vehicles' and r['kind']=='vehicle') or (old['kind']=='weapons' and r['kind']=='weapon')]
  if matches:
   overrides[old['id']]={**image_refs[matches[0]['id']],'caption':'تصویر منبع محل یافتن همین مدل','match':'exact-normalized-name','matchedSourceId':matches[0]['id']}
 sources=[{'id':'openmap','url':base,'revision':revision,'license':'CC BY 4.0 (data/original tiles); game screenshots retain Rockstar rights','attribution':'Map data from Open GTA 6 Map (fbritoferreira), CC BY 4.0'}]
 base_snapshot=json.loads((ROOT/'assets/data/catalog.json').read_text())
 core={'schemaVersion':1,'sources':[x for x in base_snapshot['sources'] if x['id']=='api'],'records':[r for r in base_snapshot['records'] if r['sourceId']=='api' and r['sourceVerified'] and r['kind'] in ['characters','locations','radio']],'notes':['Only source-supported characters, regions and trailer soundtrack metadata. Speculative records and obsolete reconstructed places are repository references, not app assets.']}
 write(ROOT/'assets/data/guide_core.json',core)
 output=ROOT/'assets/data/game_map_catalog.json';write(output,{'schemaVersion':1,'sources':sources,'records':records,'imageOverrides':overrides})
 write(ROOT/'assets/map/game_map_metadata.json',{'frame':'open-gta-map-1024','width':1024,'height':1024,'registration':'x=(gx+16384)/32; y=(16384-gy)/32','officialPoster':{'frame':'official-poster-unregistered','width':poster_size[0],'height':poster_size[1],'sourceUrl':'https://media-rockstargames-com.akamaized.net/VI/downloads/artwork_wallpapers/Leonida_Map_Poster_Printable.zip','originalSha256':sha(args.poster),'copyright':'Rockstar Games / Take-Two Interactive; not CC BY','changes':'Color-managed to sRGB, resized and WebP encoded; content not generated or reinterpreted'},'icons':iconrefs,'categories':categories['kinds']})
 manifest={'revision':revision,'records':len(records),'sourceLinkedScreenshots':len(photos),'rosterImageMatches':len(overrides),'excludedIds':dropped,'catalogSha256':sha(output),'assets':{str(p.relative_to(ROOT)):sha(p) for p in sorted(media.glob('*.webp'))+sorted((ROOT/'assets/map').glob('game*.webp'))+[ROOT/'assets/map/official-leonida.webp',ROOT/'assets/map/game_map_metadata.json',ROOT/'assets/data/guide_core.json']},'notes':['No independent claim that every community coordinate or name is confirmed.','Unknown positions were never guessed. Official poster has no registered POI overlay.','Screenshot and official artwork rights are not included in the data CC BY grant.']}
 write(ROOT/'assets/data/game_map_manifest.json',manifest)
 shutil.copyfile(args.source/'LICENSE',ROOT/'licenses/OPEN_GTA_MAP_CC_BY.txt');shutil.copyfile(pub/'icons/LICENSE',ROOT/'licenses/OPEN_GTA_MAP_ICONS_ISC.txt')
 print(json.dumps({k:manifest[k] for k in ['records','sourceLinkedScreenshots','rosterImageMatches']},indent=2))
if __name__=='__main__':main()
