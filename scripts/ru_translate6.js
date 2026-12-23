// Translate 6.0.2.47 strings (fork web dict values + official en-US satellite strings + zh-only strings) to Russian.
const fs = require('fs');
const R6 = require('path').resolve(__dirname, '..').replace(/\\/g, '/') + '/';
const CACHE = R6 + 'state/ru-cache.json';
const PROGRESS = R6 + 'state/ru-progress6.txt';
const settingsPath = process.env.CLAUDE_SETTINGS || require('path').join(require('os').homedir(), '.claude', 'settings.json');
const settings = JSON.parse(fs.readFileSync(settingsPath, 'utf8'));
const KEY = settings.env.ANTHROPIC_AUTH_TOKEN;
const BASE = settings.env.ANTHROPIC_BASE_URL;
const MODEL = 'deepseek-flash';
const strip = (f) => fs.readFileSync(f, 'utf8').replace(/^\uFEFF/, '');

const web = JSON.parse(strip(R6 + 'translations/web-en.json'));
const zhAll = JSON.parse(strip(R6 + 'state/6.0.2.47/ru-work/strings-zh.json'));
const enS = new Set(), zhS = new Set();
for (const k of Object.keys(web)) { const v = web[k]; if (v && v.trim()) enS.add(v); }
for (const r of zhAll) { if (r.En && r.En.trim()) enS.add(r.En); else if (r.Zh && r.Zh.trim()) zhS.add(r.Zh); }
let cache = {};
try { cache = JSON.parse(fs.readFileSync(CACHE, 'utf8')); } catch {}
const todo = [...enS, ...zhS].filter(t => !(t in cache));
const log = (s) => fs.appendFileSync(PROGRESS, new Date().toISOString().slice(11, 19) + ' ' + s + '\n');
const PH = /\{[0-9]+\}|%[0-9$]*[sd]|\$\{[^}]*\}|<\/?[a-zA-Z][^>]*>|\\n|\n/g;
const phOf = (s) => (s.match(PH) || []).sort().join('|');
const hasCjk = (s) => /[\u3000-\u9fff\uff00-\uffef]/.test(s);

function systemPrompt() {
  return [
    'You are a professional software UI localizer. Translate UI strings of Xiaomi PC Manager (Windows PC manager app, version 6.0) into natural, concise Russian (ru-RU).',
    'Input: a JSON array of strings. Some are English, some are Simplified Chinese. Output: ONLY a JSON array of the same length with Russian translations in the same order. No explanations, no markdown fences.',
    'Rules:',
    '- Keep placeholders and markup verbatim: {0}, {1}, %s, %d, %1$s, ${...}, \\n, <...> tags, URLs, file paths, keyboard key names in ASCII.',
    '- Keep brand/product names as is: Xiaomi, Redmi, HyperOS, HyperConnect, Mi, Mi Share, Mi Drop, Mi Mover, Wi-Fi, Bluetooth, NFC, USB, BIOS, Intel, Windows, OneDrive, PowerPoint, Word, Excel, Xiaomi account, PC Manager.',
    '- Preserve leading/trailing spaces and punctuation of the source string exactly.',
    '- Use short Russian UI wording (e.g. Toolbox -> Инструменты, Settings -> Настройки, Driver management -> Управление драйверами).',
    '- Very short fragments are UI pieces of larger sentences: translate them as fragments.',
    '- If a string is a pure symbol/number or a product/setting code (e.g. "OK", "Wi-Fi", "DPI"), return it unchanged.',
    '- Never leave Chinese characters in the output.'
  ].join('\n');
}
async function callModel(arr) {
  const body = { model: MODEL, max_tokens: 16000, system: systemPrompt(), messages: [{ role: 'user', content: JSON.stringify(arr) }] };
  const controller = new AbortController(); const timer = setTimeout(() => controller.abort(), 240000);
  try {
    const r = await fetch(BASE + '/v1/messages', { method: 'POST', headers: { 'content-type': 'application/json', 'x-api-key': KEY, 'anthropic-version': '2023-06-01' }, body: JSON.stringify(body), signal: controller.signal });
    const j = await r.json();
    if (!r.ok) throw new Error('HTTP ' + r.status + ' ' + JSON.stringify(j).slice(0, 200));
    const text = (j.content || []).filter(b => b.type === 'text').map(b => b.text).join('\n');
    const s = text.indexOf('['), e = text.lastIndexOf(']');
    if (s < 0 || e < 0) throw new Error('no JSON array: ' + text.slice(0, 150));
    const out = JSON.parse(text.slice(s, e + 1));
    if (!Array.isArray(out) || out.length !== arr.length) throw new Error('length mismatch');
    return out;
  } finally { clearTimeout(timer); }
}
async function processBatch(batch) {
  let todo = batch.slice();
  for (let attempt = 1; attempt <= 3 && todo.length; attempt++) {
    try {
      const out = await callModel(todo);
      const bad = [];
      for (let i = 0; i < todo.length; i++) { const s = todo[i], d = out[i]; if (typeof d === 'string' && !hasCjk(d) && phOf(s) === phOf(d)) cache[s] = d; else bad.push({ s, d }); }
      if (attempt === 3) { for (const { s, d } of bad) cache[s] = (typeof d === 'string' && !hasCjk(d)) ? d : s; if (bad.length) log('best-effort for ' + bad.length + ': ' + bad.slice(0, 3).map(x => JSON.stringify(x.s).slice(0, 40)).join(' ; ')); }
      todo = bad.map(x => x.s);
      if (todo.length) log('retry ' + todo.length + ' (attempt ' + attempt + ')');
    } catch (e) { log('attempt ' + attempt + ' error: ' + e.message.slice(0, 160)); await new Promise(r => setTimeout(r, 3000 * attempt)); if (attempt === 3) log('giving up on ' + todo.length); }
  }
}
(async () => {
  fs.writeFileSync(PROGRESS, 'start ' + new Date().toISOString() + ' en=' + enS.size + ' zh=' + zhS.size + ' todo=' + todo.length + '\n');
  const BATCH = 40, batches = [];
  for (let i = 0; i < todo.length; i += BATCH) batches.push(todo.slice(i, i + BATCH));
  log('batches=' + batches.length);
  let done = 0;
  async function worker() { while (batches.length) { const b = batches.shift(); await processBatch(b); done++; fs.writeFileSync(CACHE, JSON.stringify(cache)); if (done % 4 === 0) log('progress ' + done + ' cached=' + Object.keys(cache).length); } }
  await Promise.all([worker(), worker(), worker()]);
  fs.writeFileSync(CACHE, JSON.stringify(cache));
  log('DONE cached=' + Object.keys(cache).length);
})();
