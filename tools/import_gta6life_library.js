#!/usr/bin/env node
// Copies the English articles and wiki pages of gta6-life.com into assets/library.
// Usage: node tools/import_gta6life_library.js
const fs = require('fs');
const path = require('path');

const BASE = 'https://gta6-life.com';
const DEST = process.env.LIBRARY_OUT || path.join(__dirname, '..', 'assets', 'library');
const SECTIONS = [
  'guides',
  'news',
  'in_brief',
  'deals',
  'tools',
  'map_categories',
  'topics',
  'wiki_vehicles',
  'wiki_weapons',
  'wiki_animals',
  'wiki_pages',
  'site_pages',
];
const NOISE = /(?:grid-cols|col-span|lg:|sm:|max-sm:|div:last-child|&amp;|\[\w)/;

async function get(url, tries = 3) {
  for (let i = 0; i < tries; i++) {
    try {
      const res = await fetch(url, { headers: { 'user-agent': 'leonida-guide/0.5' } });
      if (res.ok) return await res.text();
      if (res.status === 404) return null;
    } catch (_) {
      // retry after a short pause
    }
    await new Promise((r) => setTimeout(r, 400 * (i + 1)));
  }
  return null;
}

function decode(s) {
  return s
    .replace(/&#(\d+);/g, (_, d) => String.fromCharCode(+d))
    .replace(/&#x([0-9a-f]+);/gi, (_, h) => String.fromCharCode(parseInt(h, 16)))
    .replace(/&quot;/g, '"')
    .replace(/&apos;/g, "'")
    .replace(/&nbsp;/g, ' ')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>');
}

function plain(html) {
  return decode(
    html
      .replace(/<script[\s\S]*?<\/script>/gi, ' ')
      .replace(/<style[\s\S]*?<\/style>/gi, ' ')
      .replace(/<br\s*\/?>/gi, '\n')
      .replace(/<\/(p|li|h1|h2|h3|h4|div|dt|dd|tr)>/gi, '\n')
      .replace(/<[^>]+>/g, ' ')
  )
    .replace(/[ \t]+/g, ' ')
    .replace(/\s*\n\s*/g, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

function cleanBody(body) {
  return body
    .split('\n')
    .map((l) => l.trim())
    .filter((l) => l && l.length > 1 && !NOISE.test(l))
    .join('\n')
    .replace(/\n{3,}/g, '\n\n');
}

// The corpus file holds every article in both languages, one block per page.
function parseArticles(corpus) {
  const articles = [];
  const bodies = {
    guides: {},
    news: {},
    in_brief: {},
    deals: {},
    map_categories: {},
    topics: {},
  };
  for (const block of corpus.split(/\n---\n/)) {
    if (!/^Langue\s*:\s*en\s*$/m.test(block)) continue;
    const title = (block.match(/^# (.+)$/m) || [])[1];
    const url = (block.match(/^Adresse\s*:\s*(\S+)/m) || [])[1];
    if (!title || !url) continue;
    const slug = url.replace(`${BASE}/en/`, '').split('/')[0];
    const section = slug === 'in-brief' ? 'in_brief' : slug;
    if (!bodies[section]) continue;
    const published = (block.match(/^Publié le\s*:?\s*([\d-]{10})/m) || [])[1] || '';
    const summary = ((block.match(/^Réponse courte\s*:\s*([\s\S]*?)(?:\n\n|$)/m) || [])[1] || '').trim();
    const srcAt = block.search(/^Sources\s*:/m);
    const from = block.indexOf(summary) + summary.length;
    const raw = (srcAt > 0 ? block.slice(from, srcAt) : block.slice(from))
      .replace(/^(Adresse|Langue|Rubrique|Publié le)\s*:.*$/gm, '');
    const sources = [];
    if (srcAt > 0) {
      for (const line of block.slice(srcAt).split('\n').slice(1)) {
        if (!line.startsWith('- ')) continue;
        const m = line.match(/^(.*?),\s*niveau\s*(\d)\s*:\s*(\S+)\s*$/);
        const link = m ? m[3] : (line.match(/(https?:\/\/\S+)/) || [])[1] || '';
        if (!link) continue;
        sources.push({
          title: (m ? m[1] : line.slice(2)).slice(0, 300),
          level: m ? +m[2] : null,
          url: link,
        });
      }
    }
    const id = `${section}:${url.replace(/\/$/, '').split('/').pop()}`;
    if (bodies[section][id]) continue;
    bodies[section][id] = { body: cleanBody(raw), sources };
    articles.push({
      id,
      title: decode(title).trim(),
      section,
      published,
      summary: summary.replace(/\s+/g, ' ').slice(0, 400),
      category: '',
      url,
      image: '',
      words: raw.split(/\s+/).length,
      specs: [],
    });
  }
  return { articles, bodies };
}

function parseWiki(html) {
  const start = html.indexOf('<main');
  const end = html.indexOf('</main>');
  const dirty = start > 0 ? html.slice(start, end) : html;
  const main = dirty.replace(/<nav[\s\S]*?<\/nav>/gi, ' ').replace(/<dl[\s\S]*?<\/dl>/gi, ' ');
  const title = plain((main.match(/<h1[^>]*>([\s\S]*?)<\/h1>/) || [])[1] || '')
    .replace(/\s+/g, ' ')
    .trim();
  const category = plain((main.match(/<p class="caps-label[^"]*"[^>]*>([\s\S]*?)<\/p>/) || [])[1] || '')
    .replace(/\s+/g, ' ')
    .trim();
  const image = (main.match(/<img[^>]+src="(https:\/\/img\.gta6-life\.com[^"]+)"/) || [])[1] || '';
  const specs = [];
  for (const m of dirty.matchAll(/<dt[^>]*>([\s\S]*?)<\/dt>\s*<dd[^>]*>([\s\S]*?)<\/dd>/g)) {
    const key = plain(m[1]).replace(/\s+/g, ' ').trim();
    const value = plain(m[2]).replace(/\s+/g, ' ').trim();
    if (key && value) specs.push([key, value]);
  }
  const stop = main.indexOf('In-game screenshots');
  const region = stop > 0 ? main.slice(0, stop) : main;
  const lines = [];
  for (const m of region.matchAll(/<(h2|h3|p|li)[^>]*>([\s\S]*?)<\/\1>/g)) {
    const text = plain(m[2]).replace(/\s+/g, ' ').trim();
    if (!text) continue;
    if (m[1] === 'h2') lines.push(`## ${text}`);
    else if (m[1] === 'h3') lines.push(`### ${text}`);
    else if (m[1] === 'li') lines.push(`- ${text}`);
    else lines.push(text);
  }
  return {
    title,
    category,
    image,
    specs,
    body: cleanBody(lines.join('\n\n').replace(/\n\n- /g, '\n- ')),
  };
}

function sliceMain(html) {
  const start = html.search(/<main[\s>]/);
  const end = html.indexOf('</main>');
  return start >= 0 && end > start ? html.slice(start, end) : html;
}

function metaContent(html, key) {
  const tag = (
    html.match(new RegExp(`<meta[^>]*(?:property|name)="${key}"[^>]*>`, 'i')) ||
    []
  )[0];
  if (!tag) return '';
  const content = tag.match(/content="([^"]*)"/i);
  return content ? decode(content[1]).trim() : '';
}

function tidy(s) {
  return (s || '').replace(/\s+/g, ' ').trim();
}

function pageTitle(main) {
  return tidy(plain((main.match(/<h1[^>]*>([\s\S]*?)<\/h1>/) || [])[1] || ''));
}

const BOILERPLATE =
  /^(Install|Scan to install|The map in your pocket|The map on your phone|Hide found spots|Previous|Next|Reload the page|The whole map)$/i;

function htmlBody(main) {
  const clean = main.replace(/<nav[\s\S]*?<\/nav>/gi, ' ');
  const prose = clean.search(/prose-gta/);
  const h1End = clean.indexOf('</h1>');
  let region = prose > 0 ? clean.slice(prose) : h1End > 0 ? clean.slice(h1End + 5) : clean;
  const stop = region.search(/The GTA 6 Life app|Related guides|Read next/i);
  if (stop > 0) region = region.slice(0, stop);
  const lines = [];
  for (const m of region.matchAll(/<(h2|h3|p|li)[^>]*>([\s\S]*?)<\/\1>/g)) {
    const text = tidy(plain(m[2]));
    if (!text || BOILERPLATE.test(text)) continue;
    if (m[1] === 'h2') lines.push(`## ${text}`);
    else if (m[1] === 'h3') lines.push(`### ${text}`);
    else if (m[1] === 'li') lines.push(`- ${text}`);
    else lines.push(text);
  }
  return cleanBody(lines.join('\n\n').replace(/\n\n- /g, '\n- '));
}

function parseArticlePage(html) {
  const main = sliceMain(html);
  const crumb = tidy(plain((main.match(/<nav[^>]*>([\s\S]*?)<\/nav>/) || [])[1] || ''));
  const breadcrumb = crumb.split('/').map((s) => s.trim()).filter(Boolean).pop() || '';
  const published = (html.match(/<time[^>]+datetime="([^"]+)"/) || [])[1] || '';
  const summary = metaContent(html, 'og:description') || metaContent(html, 'description');
  return {
    title: pageTitle(main),
    image: metaContent(html, 'og:image'),
    category: breadcrumb.slice(0, 120),
    published: published.slice(0, 10),
    summary: summary.slice(0, 400),
    body: htmlBody(main),
  };
}

function parseBriefPage(html) {
  const main = sliceMain(html);
  const lines = [];
  for (const m of main.matchAll(/<li[^>]*>([\s\S]*?)<\/li>/g)) {
    const item = m[1];
    if (!/<time/i.test(item)) continue;
    const time = tidy(plain((item.match(/<time[^>]*>([\s\S]*?)<\/time>/) || [])[1] || ''));
    const source = tidy(plain((item.match(/<a[^>]*>([\s\S]*?)<\/a>/) || [])[1] || ''));
    const text = tidy(plain((item.match(/<p[^>]*>([\s\S]*?)<\/p>/) || [])[1] || ''));
    if (!text) continue;
    lines.push(`- ${[time, source].filter(Boolean).join(' · ')} — ${text}`);
  }
  const h1End = main.indexOf('</h1>');
  const afterTitle = h1End > 0 ? main.slice(h1End + 5) : main;
  const intro = tidy(plain((afterTitle.match(/<p[^>]*>([\s\S]*?)<\/p>/) || [])[1] || ''));
  const published = (html.match(/<time[^>]+datetime="([^"]+)"/) || [])[1] || '';
  return {
    title: pageTitle(main),
    image: metaContent(html, 'og:image'),
    category: 'In brief',
    published: published.slice(0, 10),
    summary: intro.slice(0, 400),
    body: cleanBody([intro, ...lines].join('\n')),
  };
}

async function fetchPages(urls, parse) {
  const queue = [...urls];
  const out = [];
  await Promise.all(
    Array.from({ length: 8 }, async () => {
      while (queue.length) {
        const url = queue.shift();
        const html = await get(url);
        if (!html) continue;
        const page = parse(html);
        if (page.title && page.body) out.push({ url, page });
      }
    })
  );
  return out;
}

async function main() {
  console.log('reading the corpus…');
  const corpus = await get(`${BASE}/llms-full.txt`);
  const sitemap = await get(`${BASE}/sitemap-0.xml`);
  if (!corpus || !sitemap) throw new Error('The source site did not answer.');

  const { articles, bodies } = parseArticles(corpus);
  console.log('articles', articles.length);

  const groups = { vehicles: [], weapons: [], animals: [], pages: [] };
  for (const m of sitemap.matchAll(/<loc>(https:\/\/gta6-life\.com\/en\/database\/[^<]+)<\/loc>/g)) {
    const url = m[1];
    const parts = url.replace(`${BASE}/en/database/`, '').split('/').filter(Boolean);
    if (parts.length === 2 && groups[parts[0]]) groups[parts[0]].push(url);
    else if (parts.length === 1) groups.pages.push(url);
  }

  for (const [group, urls] of Object.entries(groups)) {
    const section = `wiki_${group}`;
    bodies[section] = {};
    const queue = [...urls];
    console.log('fetching', group, urls.length);
    await Promise.all(
      Array.from({ length: 8 }, async () => {
        while (queue.length) {
          const url = queue.shift();
          const html = await get(url);
          if (!html) continue;
          const page = parseWiki(html);
          if (!page.title) continue;
          const id = `${section}:${url.replace(/\/$/, '').split('/').pop()}`;
          bodies[section][id] = { body: page.body, sources: [] };
          articles.push({
            id,
            title: page.title,
            section,
            published: '',
            summary: page.category || page.body.split('\n')[0].slice(0, 400),
            category: page.category,
            url,
            image: page.image,
            words: page.body.split(/\s+/).length,
            specs: page.specs,
          });
        }
      })
    );
  }

  const allEn = [
    ...sitemap.matchAll(/<loc>(https:\/\/gta6-life\.com\/en[^<]*)<\/loc>/g),
  ].map((m) => `${m[1].replace(/\/$/, '')}/`);
  const extraGroups = [
    ['deals', allEn.filter((u) => /\/en\/deals\/[^/]+\/$/.test(u)), parseArticlePage],
    ['in_brief', allEn.filter((u) => /\/en\/in-brief\/[^/]+\/$/.test(u)), parseBriefPage],
    ['tools', allEn.filter((u) => /\/en\/tools\/(?:[^/]+\/)?$/.test(u)), parseArticlePage],
        ['site_pages',
      ['about', 'contact', 'editorial-standards', 'privacy'].map((s) => `${BASE}/en/${s}/`),
      parseArticlePage,
    ],
    ['map_categories', allEn.filter((u) => /\/en\/tools\/interactive-map\/[^/]+\/$/.test(u)), parseArticlePage],
    ['topics', allEn.filter((u) => /\/en\/topics\/[^/]+\/$/.test(u)), parseArticlePage],
    ['topics', [`${BASE}/en/topics/`], parseArticlePage],
  ];

  for (const [section, urls, parse] of extraGroups) {
    bodies[section] = bodies[section] || {};
    const pages = await fetchPages(urls, parse);
    let added = 0;
    for (const { url, page } of pages) {
      const id = `${section}:${url.replace(/\/$/, '').split('/').pop()}`;
      if (articles.some((a) => a.id === id)) continue;
      bodies[section][id] = { body: page.body, sources: [] };
      articles.push({
        id,
        title: page.title,
        section,
        published: page.published,
        summary: page.summary,
        category: page.category,
        url,
        image: page.image,
        words: page.body.split(/\s+/).length,
        specs: [],
      });
      added++;
    }
    console.log(section, 'pages', pages.length, 'added', added);
  }

  const coverless = articles.filter((a) => !a.image);
  console.log('fetching cover images', coverless.length);
  const coverQueue = [...coverless];
  await Promise.all(
    Array.from({ length: 16 }, async () => {
      while (coverQueue.length) {
        const article = coverQueue.shift();
        const html = await get(article.url);
        if (!html) continue;
        const image = metaContent(html, 'og:image');
        if (image) article.image = image;
      }
    })
  );

  fs.mkdirSync(DEST, { recursive: true });
  const counts = {};
  for (const section of SECTIONS) {
    const rows = articles.filter((a) => a.section === section);
    if (!rows.length) continue;
    counts[section] = rows.length;
    const file = {};
    for (const row of rows) file[row.id] = bodies[section][row.id];
    fs.writeFileSync(path.join(DEST, `${section}.json`), JSON.stringify(file));
  }
  fs.writeFileSync(
    path.join(DEST, 'index.json'),
    JSON.stringify(
      {
        schemaVersion: 1,
        generated: new Date().toISOString().slice(0, 10),
        source: `${BASE}/en/`,
        counts,
        articles,
      },
      null,
      0
    )
  );
  console.log('written', counts, 'to', DEST);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
