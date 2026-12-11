"""Read actual image URLs from Rockstar's public media page, never guessed URLs."""
import concurrent.futures,hashlib,json,pathlib,re,urllib.request
from PIL import Image
ROOT=pathlib.Path(__file__).resolve().parents[1]
PAGE='https://www.rockstargames.com/VI/media/artwork-wallpapers'
def main():
 html=urllib.request.urlopen(PAGE,timeout=45).read().decode();chunks=[]
 for m in re.finditer(r'self\.__next_f\.push\((\[.*?\])\)</script>',html,re.S):
  try:
   a=json.loads(m.group(1))
   if len(a)>1 and isinstance(a[1],str):chunks.append(a[1])
  except (ValueError,TypeError):pass
 raw=''.join(chunks);start=raw.index('"slides":')+len('"slides":');slides,_=json.JSONDecoder().raw_decode(raw[start:])
 choose={'Vice City Postcard':'vice-city','Leonida Keys Postcard':'leonida-keys','Port Gellhorn Postcard':'port-gellhorn','Ambrosia Postcard':'ambrosia','Grassrivers Postcard':'grassrivers','Mount Kalaga National Park Postcard':'mount-kalaga','Jason and Lucia Rooftop':'jason-lucia','Cal Hampton':'cal-hampton','Boobie Ike':'boobie-ike',"Dre'Quan Priest":'dre-quan-priest','Real Dimez':'real-dimez','Raul Bautista':'raul-bautista','Brian Heder':'brian-heder'}
 def fetch(slide):
  key=choose[slide['title']];url='https://www.rockstargames.com'+slide['thumbnail']['src'];data=urllib.request.urlopen(url,timeout=45).read()
  import io
  with Image.open(io.BytesIO(data)) as im:
   im=im.convert('RGB');im.thumbnail((1280,1280));im.save(ROOT/f'assets/official/{key}.webp',quality=87,method=6)
  return key,{'path':f'assets/official/{key}.webp','sourceUrl':url,'publisherPage':PAGE,'caption':'تصویر رسمی Rockstar — '+slide['title'],'credit':'© Rockstar Games / Take-Two Interactive','type':'official-published-artwork','sourceSha256':hashlib.sha256(data).hexdigest()}
 with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:manifest=dict(pool.map(fetch,[x for x in slides if x['title'] in choose]))
 (ROOT/'assets/official/manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n');print('Official assets:',len(manifest))
if __name__=='__main__':main()
