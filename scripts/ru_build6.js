const fs = require('fs');
const R6 = require('path').resolve(__dirname, '..').replace(/\\/g, '/') + '/';
const strip = (f) => fs.readFileSync(f, 'utf8').replace(/^\uFEFF/, '');
const web = JSON.parse(strip(R6 + 'translations/web-en.json'));
const zhAll = JSON.parse(strip(R6 + 'state/6.0.2.47/ru-work/strings-zh.json'));
const cache = JSON.parse(fs.readFileSync(R6 + 'state/ru-cache.json', 'utf8'));
let miss = 0, cjk = 0, enLeft = 0;
const hasCjk = (s) => /[\u3000-\u9fff\uff00-\uffef]/.test(s);
function tr(en) { if (!en || !en.trim()) return en || ''; if (en in cache) { const v = cache[en]; if (hasCjk(v)) cjk++; return v; } miss++; return en; }
const webRu = {}; for (const k of Object.keys(web)) webRu[k] = tr(web[k]);
fs.writeFileSync(R6 + 'translations/web-ru.json', '\uFEFF' + JSON.stringify(webRu, null, 1), 'utf8');
const rows = []; const missingKeys = [];
for (const r of zhAll) {
  const src = (r.En && r.En.trim()) ? r.En : r.Zh;
  let v;
  if (src && src.trim() && (src in cache)) v = cache[src];
  else if (hasCjk(r.Zh || '') && (r.Zh in cache)) v = cache[r.Zh];
  else { miss++; missingKeys.push(r.Key); v = r.En || r.Zh || ''; }
  if (hasCjk(v)) cjk++;
  rows.push({ Key: r.Key, Value: v });
}
fs.writeFileSync(R6 + 'state/6.0.2.47/ru-work/strings-ru.json', JSON.stringify(rows, null, 1), 'utf8');
console.log('web-ru entries:', Object.keys(webRu).length, '| satellite strings:', rows.length, '| missing:', miss, '| CJK left:', cjk);
if (missingKeys.length) console.log('missing keys sample:', missingKeys.slice(0, 8).join(', '));
const show = ['Toolbox', 'Driver management', 'Cleanup suggested', 'Boot Boost', 'Quiet mode', 'Smart mode', 'Ultra mode', 'Remaining battery', 'Time to full', 'Cleanup suggested'];
for (const [k, v] of Object.entries(web)) if (show.includes(v)) console.log('  web:', k, '→', webRu[k]);
