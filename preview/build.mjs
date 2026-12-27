// Baut die Vorschau der Back2uo-Inhalte mit den Tools aus tools/tomasz/tools.
// Aufruf: node preview/build.mjs [effects weapons menus images sounds]
import { readFileSync, readdirSync, writeFileSync, mkdirSync, existsSync, rmSync } from 'node:fs'
import { execFile } from 'node:child_process'
import { promisify } from 'node:util'
import { dirname, join, relative, basename } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const OUT = dirname(fileURLToPath(import.meta.url))
const ROOT = join(OUT, '..')
const TOOLS = join(ROOT, 'tools/tomasz/tools')
const MOD = join(ROOT, 'back2uo/z_back2uo_2.1_client')
const LOCALIZED = ['german', 'english'].map((l) => join(ROOT, `back2uo/localized_${l}_iw15`))
const env = readFileSync(join(ROOT, '.env'), 'utf8').match(/^cod2_setup_dir=(.*)$/m)
const STOCK = join(env[1].trim(), 'main')

const lib = (f) => import(pathToFileURL(join(TOOLS, 'shared', f)))
const { createSearch } = await lib('assets.js')
const { decodeIwi } = await lib('iwi.js')
const { encodePng } = await lib('png.js')
const stock = createSearch([STOCK])

const walk = (dir) => (existsSync(dir) ? readdirSync(dir, { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? walk(join(dir, e.name)) : [join(dir, e.name)])) : [])
const rel = (from, to) => relative(from, to).replaceAll('\\', '/').split('/').map(encodeURIComponent).join('/')
const only = process.argv.slice(2)
const wanted = (s) => !only.length || only.includes(s)

// ---- Tool-Aufrufe ----
const run = promisify(execFile)
const failures = []
async function tool(name, args, label) {
  // menuview liest nur englische Texte; die Waffen-/Effekt-Tools brauchen keine
  const sources = [STOCK, LOCALIZED[1], MOD].flatMap((s) => ['--source', s])
  try {
    const { stdout } = await run('node', [join(TOOLS, name, `${name}.js`), ...args, ...sources], { maxBuffer: 1 << 26, timeout: 600000 })
    console.log(`ok   ${label}`)
    return stdout
  } catch (e) {
    const msg = (e.stderr || e.message).trim().split('\n').filter((l) => /Error|error/.test(l))[0] ?? e.message.split('\n')[0]
    failures.push(`${label}: ${msg}`)
    console.log(`FAIL ${label}: ${msg}`)
    return null
  }
}
async function pool(jobs, n = 2) {
  const queue = [...jobs]
  await Promise.all(Array.from({ length: n }, async () => { while (queue.length) await queue.shift()() }))
}

// ---- Effekte ----
const effects = walk(join(MOD, 'fx')).map((f) => relative(MOD, f).replaceAll('\\', '/').replace(/\.efx$/, ''))
const effectFile = (fx) => fx.replace(/^fx\//, '').replaceAll('/', '_')
if (wanted('effects')) {
  await pool(effects.map((fx) => () => tool('fxview', ['render', fx, '-o', join(OUT, 'effects', `${effectFile(fx)}.png`), '--bg', /rain|snow|thunder|lightning|breath/.test(fx) ? 'dark' : 'mid'], fx)))
}

// ---- Waffen und Animationen ----
// Nur Waffen mit eigenem Aussehen rendern; Sprint-/Special-Varianten unterscheiden sich nur in Werten.
const WEAPONS = [
  ['satchel_charge_mp', 'Satchel Charge (neu, eigenes Modell und eigene Animationen)'],
  ['satchel_charge_thrown_mp', 'Satchel Charge, geworfen'],
  ['shotgun_mp_allies', 'Shotgun Alliierte'],
  ['shotgun_mp_axis', 'Shotgun Achse'],
  ['g43_sniper_mp', 'G43 Sniper'],
  ['binoculars_mp', 'Fernglas (geändert)'],
  ['binoculars_mp2', 'Fernglas 2'],
  ['panzerfaust_mp', 'Panzerfaust (geändert)'],
  ['panzerschreck_mp', 'Panzerschreck (geändert)'],
  ['sprint_mp', 'Sprint-Dummywaffe'],
]
if (wanted('weapons')) {
  await pool(WEAPONS.flatMap(([w]) => ['first', 'third'].map((person) => () =>
    tool('modelview', ['render', w, '--person', person, '--bg', 'mid', '-o', join(OUT, 'weapons', `${w}_${person}.png`)], `${w} ${person}`))))
  // Die eigenen Satchel-Animationen und Modelle
  const anims = readdirSync(join(MOD, 'xanim'))
  await pool(anims.map((a) => () => tool('modelview', ['render', 'satchel_charge_mp', '--person', 'first', '--anim', a, '--bg', 'mid', '-o', join(OUT, 'animations', `${a}.png`)], a)))
  await pool(readdirSync(join(MOD, 'xmodel')).map((m) => () => tool('modelview', ['render', m, '--bg', 'mid', '-o', join(OUT, 'models', `${m}.png`)], m)))
}

// ---- Menüs und HUD ----
// Dateien ohne menuDef sind nur Include-Fragmente
const menus = walk(join(MOD, 'ui_mp')).filter((f) => f.endsWith('.menu') && /^\s*menudef/im.test(readFileSync(f, 'latin1')))
const menuFile = (f) => relative(join(MOD, 'ui_mp'), f).replaceAll('\\', '/').replace(/\.menu$/, '').replaceAll('/', '_')
if (wanted('menus')) {
  rmSync(join(OUT, 'menus'), { recursive: true, force: true })
  await pool(menus.map((f) => () => tool('menuview', ['render', f, '-o', join(OUT, 'menus', `${menuFile(f)}.png`)], basename(f))))
}

// ---- Bilder ----
const images = walk(join(MOD, 'images')).filter((f) => f.endsWith('.iwi'))
const imageInfo = []
if (wanted('images')) mkdirSync(join(OUT, 'images'), { recursive: true })
for (const f of images) {
  const name = basename(f, '.iwi')
  const png = join(OUT, 'images', `${name}.png`)
  try {
    if (wanted('images')) {
      const img = decodeIwi(readFileSync(f))
      writeFileSync(png, encodePng(img.width, img.height, img.rgba))
    }
    imageInfo.push({ name, replaces: !!stock.read(`images/${name}.iwi`) })
  } catch (e) {
    failures.push(`${name}.iwi: ${e.message}`)
  }
}

// ---- index.html ----
const esc = (s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('"', '&quot;')
const card = (dir, file, title, wide = false) => {
  const png = join(OUT, dir, `${file}.png`)
  const html = join(OUT, dir, `${file}.html`)
  if (!existsSync(png)) return `<figure><div class="missing">keine Vorschau</div><figcaption>${esc(title)}</figcaption></figure>`
  const live = existsSync(html) ? ` · <a href="${rel(OUT, html)}">interaktiv</a>` : ''
  return `<figure${wide ? ' class="wide"' : ''}><a href="${rel(OUT, png)}"><img loading="lazy" src="${rel(OUT, png)}"></a><figcaption>${esc(title)}${live}</figcaption></figure>`
}
const section = (id, title, body) => `<h2 id="${id}">${title}</h2><div class="grid">${body}</div>`

// Sounds: Alias-Namen aus der CSV den Dateien zuordnen
const aliases = new Map()
for (const line of walk(join(MOD, 'soundaliases')).flatMap((f) => readFileSync(f, 'latin1').split(/\r?\n/))) {
  const [alias, , file] = line.split(',')
  if (!alias || alias.startsWith('#') || !file || !/\.(wav|mp3)$/i.test(file)) continue
  const key = file.toLowerCase()
  aliases.set(key, (aliases.get(key) ?? new Set()).add(alias))
}
const soundGroups = new Map()
for (const root of [MOD, ...LOCALIZED]) {
  for (const f of walk(join(root, 'sound')).filter((f) => /\.(wav|mp3)$/i.test(f))) {
    const inGame = relative(join(root, 'sound'), f).replaceAll('\\', '/')
    const lang = root === MOD ? '' : ` (${basename(root).split('_')[1]})`
    const group = `${dirname(inGame)}${lang}`
    const names = [...(aliases.get(inGame.toLowerCase()) ?? [])].join(', ')
    if (!soundGroups.has(group)) soundGroups.set(group, [])
    soundGroups.get(group).push(`<tr><td>${esc(basename(f))}</td><td>${esc(names)}</td><td><audio controls preload="none" src="${rel(OUT, f)}"></audio></td></tr>`)
  }
}

const sections = [
  section('effekte', 'Effekte', effects.map((fx) => card('effects', effectFile(fx), fx, true)).join('')),
  section('waffen', 'Waffen', WEAPONS.map(([w, t]) => card('weapons', `${w}_first`, `${t} – Ego-Sicht`, true) + card('weapons', `${w}_third`, `${t} – dritte Person`, true)).join('')),
  section('animationen', 'Animationen', readdirSync(join(MOD, 'xanim')).map((a) => card('animations', a, a, true)).join('')),
  section('modelle', 'Modelle', readdirSync(join(MOD, 'xmodel')).map((m) => card('models', m, m, true)).join('')),
  section('menues', 'Menüs und HUD', menus.map((f) => card('menus', menuFile(f), relative(MOD, f).replaceAll('\\', '/'), true)).join('')),
  section('bilder', 'Bilder', imageInfo.map((i) => card('images', i.name, `${i.name}${i.replaces ? ' (ersetzt Original)' : ''}`)).join('')),
  `<h2 id="sounds">Sounds</h2>${[...soundGroups].map(([g, rows]) => `<details><summary>${esc(g)} (${rows.length})</summary><table>${rows.join('')}</table></details>`).join('')}`,
]

writeFileSync(join(OUT, 'index.html'), `<!doctype html>
<html lang="de"><meta charset="utf-8"><title>Back2uo Vorschau</title>
<style>
body{font:14px system-ui,sans-serif;background:#1b1d1a;color:#ddd;margin:24px}
a{color:#c9b458} nav a{margin-right:16px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:12px}
figure{margin:0;background:#262923;padding:8px;border-radius:6px}
figure.wide{grid-column:span 3}
img{max-width:100%;display:block;margin:auto;background:repeating-conic-gradient(#555 0 25%,#444 0 50%) 0 0/16px 16px}
figcaption{margin-top:6px;word-break:break-word}
.missing{padding:40px;text-align:center;color:#888}
details{margin:6px 0} td{padding:2px 12px 2px 0}
</style>
<h1>Back2uo Reloaded – Vorschau der Mod-Inhalte</h1>
<nav><a href="#effekte">Effekte</a><a href="#waffen">Waffen</a><a href="#animationen">Animationen</a><a href="#modelle">Modelle</a><a href="#menues">Menüs</a><a href="#bilder">Bilder</a><a href="#sounds">Sounds</a></nav>
${sections.join('\n')}
</html>
`)
console.log(`\n${join(OUT, 'index.html')}\n${failures.length} Fehler`)
for (const f of failures) console.log(`  ${f}`)
