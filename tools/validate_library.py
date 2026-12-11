"""Validate the offline article library copied from GTA6 LIFE."""
import json
import pathlib

root = pathlib.Path(__file__).resolve().parents[1]
library = root / 'assets/library'
index = json.loads((library / 'index.json').read_text())
assert index['schemaVersion'] == 1
assert index['source'].startswith('https://gta6-life.com/')

articles = index['articles']
assert len(articles) > 1500, len(articles)
assert len({a['id'] for a in articles}) == len(articles)

counts = {}
bodies = {}
for article in articles:
    section = article['section']
    counts[section] = counts.get(section, 0) + 1
    if section not in bodies:
        path = library / f'{section}.json'
        assert path.is_file(), section
        bodies[section] = json.loads(path.read_text())
    body = bodies[section][article['id']]
    assert body['body'].strip(), article['id']
    assert article['url'].startswith('https://gta6-life.com/en/')
    assert article['title'].strip()
    assert article['image'].startswith('https://'), article['id']
    for source in body['sources']:
        assert source['url'].startswith('http')

for section, rows in bodies.items():
    for key in rows:
        assert any(a['id'] == key for a in articles if a['section'] == section)

assert counts == index['counts'], (counts, index['counts'])
assert all(counts.get(k, 0) > 0 for k in ['guides', 'news', 'wiki_vehicles', 'wiki_weapons', 'wiki_animals', 'wiki_pages'])
print(f'Validated {len(articles)} articles in {len(counts)} sections: {counts}.')
