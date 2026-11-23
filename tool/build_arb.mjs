// Merges tool/l10n_new.json (new English keys with Amharic) and tool/l10n_am_existing.json into the ARB files.
// Idempotent: keys already present in app_en.arb are not added again. Run: node tool/build_arb.mjs
import fs from 'node:fs';

const enPath = 'lib/l10n/app_en.arb', amPath = 'lib/l10n/app_am.arb';
const en = JSON.parse(fs.readFileSync(enPath, 'utf8'));
const amExisting = JSON.parse(fs.readFileSync('tool/l10n_am_existing.json', 'utf8'));
const added = JSON.parse(fs.readFileSync('tool/l10n_new.json', 'utf8'));

const am = { '@@locale': 'am' };
let newKeys = 0;
for (const [k, v] of Object.entries(added)) {
  if (k in en) continue;
  en[k] = v.en;
  if (v.ph) en['@' + k] = { placeholders: Object.fromEntries(Object.entries(v.ph).map(([p, t]) => [p, { type: t }])) };
  newKeys++;
}
const keys = Object.keys(en).filter((k) => !k.startsWith('@'));
const missing = [];
for (const k of keys) {
  const t = amExisting[k] ?? added[k]?.am;
  if (t === undefined) missing.push(k);
  else am[k] = t;
}
const extra = Object.keys(amExisting).filter((k) => !(k in en));
const problems = [];
const ph = (s) => [...new Set([...s.matchAll(/\{([A-Za-z_]\w*)[},]/g)].map((m) => m[1]).filter((x) => x !== 'plural'))].sort().join(',');
for (const k of keys) {
  if (!(k in am)) continue;
  const a = ph(en[k]), b = ph(am[k]);
  if (a !== b) problems.push(`${k}: en {${a}} am {${b}}`);
}
if (missing.length || extra.length || problems.length) {
  console.error('MISSING am:', missing, '\nEXTRA am:', extra, '\nPLACEHOLDER MISMATCH:', problems);
  process.exit(1);
}
fs.writeFileSync(enPath, JSON.stringify(en, null, 2) + '\n');
fs.writeFileSync(amPath, JSON.stringify(am, null, 2) + '\n');
console.log(`app_en.arb: ${keys.length} keys (${newKeys} added); app_am.arb: ${Object.keys(am).length - 1} keys`);
