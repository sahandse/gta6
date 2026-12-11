"""Import GTA Town's explicitly CC BY 4.0 public creator JSON feeds.
Does not use /api/v1/licensed exports, keys, site prose or game images.
Run: python tools/import_town_data.py --input /path/to/downloaded-json
"""
import argparse,hashlib,json,pathlib
root=pathlib.Path(__file__).resolve().parents[1]
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def write(path,data):path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
def main():
    p=argparse.ArgumentParser();p.add_argument('--input',type=pathlib.Path,required=True);args=p.parse_args()
    records=[];inputs=[]
    for kind in ['missions','vehicles','weapons']:
        path=args.input/(kind+'.json');data=json.loads(path.read_text())
        if data.get('licence')!='CC BY 4.0' or data.get('source')!='gtatown.com':
            raise ValueError('Public feed identity/license changed; manual review required')
        if data['count']!=len(data['entries']):raise ValueError('Feed count mismatch')
        inputs.append({'url':f'https://gtatown.com/creators/data/{kind}.json','sha256':digest(path),'updated':data['updated'],'count':data['count'],'license':data['licence'],'attribution':data['attribution']})
        for row in data['entries']:
            actual=kind
            if kind=='missions':
                if row.get('chapter','').startswith('Side:'):actual='side_missions'
                elif '(story task)' in row.get('chapter',''):actual='story_tasks'
            details={k:v for k,v in row.items() if k not in ['slug','name','summary','url']}
            details['datasetUpdated']=data['updated']
            # Never turn a stat-bar rating into a measured top speed or damage amount.
            if kind in ['vehicles','weapons']:details['statScale']='Source in-game bar ratings, 0 to 10; not physical measurements.'
            records.append({'id':f"town:{kind}:{row['slug']}",'kind':actual,'name':row['name'],'description':row.get('summary') or '', 'category':row.get('chapter') or row.get('class') or '', 'region':'','sourceId':'town','verification':'published','sourceVerified':False,'position':None,'sourceUrl':row['url'],'spoiler':bool(row.get('spoiler',False)),'details':details})
    revision=hashlib.sha256(''.join(i['sha256'] for i in inputs).encode()).hexdigest()
    catalog={'schemaVersion':1,'sources':[{'id':'town','url':'https://gtatown.com/creators/data','revision':revision,'license':'CC BY 4.0','attribution':'Source: gtatown.com — GTA Town public creator JSON feeds'}],'records':records,'notes':['Public creator JSON feeds explicitly declare CC BY 4.0. Not licensed-key exports.','Normalized field names and main/side classification; no proprietary site prose, images or licensed export payloads.','Published source claims, not independent verification. Variants and optional steps are separate rows.']}
    output=root/'assets/data/town_catalog.json';write(output,catalog)
    write(root/'assets/data/town_manifest.json',{'records':len(records),'inputs':inputs,'catalogSha256':digest(output),'byKind':{k:sum(r['kind']==k for r in records) for k in ['missions','side_missions','story_tasks','vehicles','weapons']}})
    print(f'Imported {len(records)} public-feed records.')
if __name__=='__main__':main()
