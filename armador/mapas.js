// CAMBIO PROPIO (2026-12-28): inventa los mapas propios de Conquistia y los deja en el formato del juego.
//   node armador/mapas.js        escribe base-roworld/src/server/MapData/<Modulo>.luau, sus filas en
//                                Data/MapList.luau y sus miniaturas en Data/OwnMapThumbs.luau
// Siempre sale igual (semilla fija). Formato del byte: bit 7 tierra, 6 orilla, 5 oceano, 0-4 altura/profundidad.
const fs = require('fs'), path = require('path'), zlib = require('zlib')
const SRC = path.join(__dirname, '..', 'base-roworld', 'src')

function rng(seed) { return () => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296 } }
function ruido(seed) {
  const r = rng(seed), G = 256, g = new Float32Array(G * G).map(() => r())
  const v = (x, y) => { const x0 = Math.floor(x), y0 = Math.floor(y), s = t => t * t * (3 - 2 * t), fx = s(x - x0), fy = s(y - y0)
    const at = (a, b) => g[((b % G + G) % G) * G + ((a % G + G) % G)]
    return (at(x0, y0) * (1 - fx) + at(x0 + 1, y0) * fx) * (1 - fy) + (at(x0, y0 + 1) * (1 - fx) + at(x0 + 1, y0 + 1) * fx) * fy }
  return (x, y, oct) => { let a = 0.5, s = 0, n = 0; for (let i = 0; i < oct; i++) { s += v(x, y) * a; n += a; a /= 2; x = x * 2 + 17; y = y * 2 + 31 } return s / n * 2 - 1 }
}

const NOMBRES = ['Aurelia','Brennok','Cindral','Dovaria','Eskeland','Fenmoor','Galdora','Hollin','Ilvane','Jorvast','Kestria','Lumora','Marrowen','Nerith','Ostrava Vale','Pellan','Quorra','Ravenna Reach','Solmere','Tarvos','Umberfell','Valdris','Wystan','Xanthe','Ysmar','Zephyra','Ardenfall','Bellmar','Corvane','Duskhollow','Emberlyn','Frostmark','Greywater','Highmere','Ironvale','Juniper Coast','Kaldera','Larkspur','Mistral','Northwick']
// solo nombres inventados: fuera los que ya son lugares reales
const REALES = new Set(['Ostrava Vale', 'Ravenna Reach', 'Kaldera', 'Mistral', 'Xanthe'])

// corre los puntos con ruido: las costas y los puentes salen torcidos, como en un lugar de verdad
const torcer = (u, v, n, f) => [u + n(u * 1.7 + 11, v * 1.7 + 3, 5) * f, v + n(u * 1.7 + 71, v * 1.7 + 37, 5) * f]

const MAPAS = [
  { id: 'thering', name: 'The Ring', module: 'TheRing', w: 1400, h: 1120, seed: 41, naciones: 32,
    // un continente en anillo, un mar adentro y la isla central unida por seis puentes
    tierra(u0, v0, n) { const [u, v] = torcer(u0, v0, n, 0.26), r = Math.hypot(u, v), a = Math.atan2(v, u)
      const j = n(u * 3 + 9, v * 3 + 9, 6) * 0.13, ancho = 0.165 + n(Math.cos(a) * 1.6 + 60, Math.sin(a) * 1.6 + 60, 3) * 0.10
      let d = Math.max(ancho - Math.abs(r - 0.71) + j, 0.235 - r + j)
      const k = Math.abs(((a / (Math.PI / 3) + 0.25 + n(r * 5 + 3, 5, 3) * 0.5) % 1 + 1) % 1 - 0.5) * (Math.PI / 3) * r
      if (r < 0.72) d = Math.max(d, 0.045 + n(u * 9, v * 9, 4) * 0.05 - k)
      return d } },
  { id: 'eightrealms', name: 'Eight Realms', module: 'EightRealms', w: 1500, h: 1200, seed: 77, naciones: 32,
    // ocho islas grandes alrededor de una central: hay que cruzar en barco
    tierra(u0, v0, n) { const [u, v] = torcer(u0, v0, n, 0.24), j = n(u * 3.2 + 4, v * 3.2 + 4, 6) * 0.17
      const r = Math.hypot(u, v); let d = -1
      for (let i = 0; i < 8; i++) { const a = (i + 0.5) * Math.PI / 4, g = 0.215 + [0.02, -0.03, 0.01, 0.03, -0.02, 0.03, -0.01, 0][i]
        const du = u - Math.cos(a) * 0.72, dv = v - Math.sin(a) * 0.72, c = Math.cos(a * 2 + i), q = Math.sin(a * 2 + i)
        d = Math.max(d, g - Math.hypot((du * c + dv * q) * 0.82, (dv * c - du * q) * 1.2) + j) }
      d = Math.max(Math.min(d, r - 0.42), Math.min(0.22 - r + j * 0.8, 0.33 - r)) // la isla del centro, siempre suelta
      for (let i = 0; i < 16; i++) { const a = (i + 0.35) * Math.PI / 8, l = 0.36 + 0.05 * Math.sin(i * 5); d = Math.max(d, 0.028 - Math.hypot(u - Math.cos(a) * l, v - Math.sin(a) * l) + j * 0.3) }
      // canales entre reinos vecinos: siempre hace falta un barco
      const b = Math.atan2(v, u) / (Math.PI / 4), k = Math.abs(b - Math.round(b)) * (Math.PI / 4) * Math.hypot(u, v)
      if (Math.hypot(u, v) > 0.3) d = Math.min(d, k - 0.02)
      return d } },
]

function grupos(m, w, n, val) { // componentes de casillas con m[t]==val
  const lab = new Int32Array(n), tam = [0], pila = new Int32Array(n); let c = 0
  for (let s = 0; s < n; s++) { if (m[s] !== val || lab[s]) continue
    c++; let k = 0, z = 0; pila[k++] = s; lab[s] = c
    while (k) { const t = pila[--k], x = t % w; z++
      for (const u of [x > 0 ? t - 1 : -1, x < w - 1 ? t + 1 : -1, t - w, t + w < n ? t + w : -1]) if (u >= 0 && m[u] === val && !lab[u]) { lab[u] = c; pila[k++] = u } }
    tam.push(z) }
  return { lab, tam }
}

const filas = [], minis = []
function mini(id, w, h, b) { const mw = 60, mh = 40, f = [], e = Math.max(w / mw, h / mh)
  for (let y = 0; y < mh; y++) { let s = ''
    for (let x = 0; x < mw; x++) { const X = Math.floor(w / 2 + (x - mw / 2 + .5) * e), Y = Math.floor(h / 2 + (y - mh / 2 + .5) * e), a = b[Y * w + X]
      s += X < 0 || Y < 0 || X >= w || Y >= h || a < 128 || (a & 31) === 31 ? '0' : (a & 31) < 10 ? '1' : (a & 31) < 20 ? '2' : '3' }
    f.push('\t\t"' + s + '",') }
  minis.push(`\t${id} = {\n${f.join('\n')}\n\t},`) }
for (const M of MAPAS) {
  const { w, h } = M, n = w * h, R = ruido(M.seed), esc = Math.min(w, h) / 2 * 0.98
  const m = new Uint8Array(n), alt = new Uint8Array(n)
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const u = (x - w / 2) / (esc * w / h * 0.86), v = (y - h / 2) / esc, d = M.tierra(u, v, R)
    if (d > 0 && x > 3 && y > 3 && x < w - 4 && y < h - 4) { m[y * w + x] = 1
      const e = (R(u * 4 + 50, v * 4 + 50, 5) + 0.02) * 1.5 + Math.min(d, 0.12) * 1.6
      alt[y * w + x] = Math.max(0, Math.min(29, Math.floor(e < 0.32 ? Math.max(0, e) / 0.32 * 10 : e < 0.72 ? 10 + (e - 0.32) / 0.4 * 10 : 20 + (e - 0.72) * 14))) } }
  let g = grupos(m, w, n, 1); for (let t = 0; t < n; t++) if (m[t] && g.tam[g.lab[t]] < 120) m[t] = 0
  g = grupos(m, w, n, 0); const mar = g.lab[0]; for (let t = 0; t < n; t++) if (!m[t] && g.tam[g.lab[t]] < 250) m[t] = 1
  g = grupos(m, w, n, 0)
  const out = Buffer.alloc(n), dist = new Int32Array(n).fill(-1), cola = new Int32Array(n); let q0 = 0, q1 = 0, tierra = 0
  const vec = t => { const x = t % w; return [x > 0 ? t - 1 : -1, x < w - 1 ? t + 1 : -1, t - w, t + w < n ? t + w : -1].filter(u => u >= 0) }
  for (let t = 0; t < n; t++) { const lado = vec(t).some(u => m[u] !== m[t])
    if (m[t]) { tierra++; out[t] = 128 | (lado ? 64 : 0) | alt[t] }
    else { out[t] = (g.lab[t] === g.lab[0] ? 32 : 0) | (lado ? 64 : 0); if (lado) { dist[t] = 0; cola[q1++] = t } } }
  while (q0 < q1) { const t = cola[q0++]; for (const u of vec(t)) if (!m[u] && dist[u] < 0) { dist[u] = dist[t] + 1; cola[q1++] = u } }
  for (let t = 0; t < n; t++) if (!m[t] && dist[t] > 0) out[t] |= Math.min(Math.ceil(dist[t] / 2), 31)
  // el centro de la zona: el medio de la isla central (Data/Zones.luau)
  let zx = 0, zy = 0, zn = 0; for (let t = 0; t < n; t++) { const x = t % w, y = (t / w) | 0; if (m[t]) { const p = torcer((x - w / 2) / (esc * w / h * 0.86), (y - h / 2) / esc, R, M.id === 'thering' ? 0.26 : 0.24); if (Math.hypot(p[0], p[1]) < 0.22) { zx += x; zy += y; zn++ } } }
  // naciones: repartidas, la mas lejana a las ya puestas; ninguna en la isla del centro
  const r = rng(M.seed + 1), cand = [], nac = []
  while (cand.length < 5000) { const t = Math.floor(r() * n); const x = t % w, y = (t / w) | 0
    if (m[t] && dentro(x, y) && Math.hypot((x - w / 2) / (w / 2), (y - h / 2) / (h / 2)) > 0.4) cand.push([x, y]) }
  function dentro(x, y) { for (const [a, b] of [[6, 0], [-6, 0], [0, 6], [0, -6]]) if (!m[(y + b) * w + x + a]) return false; return true }
  const nombres = NOMBRES.filter(a => !REALES.has(a))
  nac.push(cand[0]); while (nac.length < M.naciones) { let b = null, bd = -1; for (const c of cand) { let d = 1e9; for (const o of nac) d = Math.min(d, (c[0] - o[0]) ** 2 + (c[1] - o[1]) ** 2); if (d > bd) { bd = d; b = c } } nac.push(b) }
  const z = zlib.zstdCompressSync(out, { params: { [zlib.constants.ZSTD_c_compressionLevel]: 19, [zlib.constants.ZSTD_c_contentSizeFlag]: 1 } })
  const cab = `id = "${M.id}", name = "${M.name}", module = "${M.module}", width = ${w}, height = ${h}, k_lin = 1.0, categories = { "featured", "invented" }, multiplayer_frequency = 20, land_tiles = ${tierra}`
  fs.writeFileSync(path.join(SRC, 'server/MapData', M.module + '.luau'), `-- Mapa inventado de Conquistia. Lo escribe armador/mapas.js; no editar a mano.\nreturn {\n\t${cab},\n\tforced_modifiers = {},\n\tnations = {\n${nac.map((c, i) => `\t\t{ name = "${nombres[i]}", x = ${c[0]}, y = ${c[1]} },`).join('\n')}\n\t},\n\tcodec = "zstd+base64",\n\tsize = ${n},\n\tterrain = "${z.toString('base64')}",\n}\n`)
  filas.push(`\t{ ${cab}, nations = ${M.naciones} }, -- CAMBIO PROPIO (armador/mapas.js)`)
  // miniatura: 60 x 40, un caracter por punto (0 agua, 1 llano, 2 alto, 3 montania)
  mini(M.id, w, h, out)
  const c = [0, 0, 0]; for (let t = 0; t < n; t++) if (m[t]) c[alt[t] < 10 ? 0 : alt[t] < 20 ? 1 : 2]++
  console.log(M.name, w + 'x' + h, 'tierra', tierra, (100 * tierra / n).toFixed(0) + '%', 'llano/alto/montania', c.map(a => (100 * a / tierra).toFixed(0)).join('/'), 'islas', grupos(m, w, n, 1).tam.length - 1, 'zona', (zx / zn / w).toFixed(3), (zy / zn / h).toFixed(3), 'KB', z.length >> 10)
  if (process.argv[2]) { // vista previa en PPM
    const p = Buffer.alloc(n * 3); for (let t = 0; t < n; t++) { const k = m[t] ? alt[t] < 10 ? [236, 231, 208] : alt[t] < 20 ? [226, 180, 112] : [180, 192, 214] : [22, 59, 76]; p[t * 3] = k[0]; p[t * 3 + 1] = k[1]; p[t * 3 + 2] = k[2] }
    fs.writeFileSync(path.join(process.argv[2], M.id + '.ppm'), Buffer.concat([Buffer.from(`P6 ${w} ${h} 255\n`), p])) }
}
// las miniaturas de los mapas reales, con los mismos colores
const propios = new Set(MAPAS.map(M => M.module + '.luau'))
for (const d of ['shared/Data/Maps', 'server/MapData']) for (const a of fs.readdirSync(path.join(SRC, d))) { if (propios.has(a)) continue
  const s = fs.readFileSync(path.join(SRC, d, a), 'utf8'), g = k => s.match(new RegExp('\\b' + k + ' = "?([^",\\n]+)'))[1]
  mini(g('id'), +g('width'), +g('height'), zlib.zstdDecompressSync(Buffer.from(s.match(/terrain = "([^"]+)"/)[1], 'base64'))) }
fs.writeFileSync(path.join(SRC, 'shared/Data/OwnMapThumbs.luau'), `-- Miniaturas de todos los mapas (armador/mapas.js): 60 x 40, 0 agua, 1 llano, 2 alto, 3 montania.\nreturn {\n${minis.join('\n')}\n}\n`)
const L = path.join(SRC, 'shared/Data/MapList.luau'); let s = fs.readFileSync(L, 'utf8'); const crlf = s.includes('\r\n'); s = s.replace(/\r\n/g, '\n').split('\n').filter(l => !l.includes('armador/mapas.js')).join('\n')
s = s.replace('\n}\n\nlocal by_id', '\n' + filas.join('\n') + '\n}\n\nlocal by_id'); fs.writeFileSync(L, crlf ? s.replace(/\n/g, '\r\n') : s)
