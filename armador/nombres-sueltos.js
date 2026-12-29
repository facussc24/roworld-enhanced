// Busca nombres que se usan sin haberlos cargado (el error que en Luau recien salta al jugar: "attempt to index nil").
// Uso: node armador/nombres-sueltos.js [carpeta src]
const fs = require("fs"), path = require("path");
const src = process.argv[2] || path.join(__dirname, fs.existsSync(path.join(__dirname, "../base-roworld")) ? "../base-roworld/src" : "../src");
const G = new Set(("math string table task os debug buffer bit32 utf8 coroutine game script workspace Enum Instance Vector2 Vector3 Color3 CFrame UDim UDim2 Rect Region3 Ray TweenInfo NumberRange NumberSequence NumberSequenceKeypoint ColorSequence ColorSequenceKeypoint Random Font Content BrickColor DateTime PhysicalProperties OverlapParams RaycastParams Vector2int16 Vector3int16 " +
  "print warn error assert pcall xpcall require select type typeof tostring tonumber ipairs pairs next unpack rawget rawset rawequal rawlen setmetatable getmetatable settings tick time wait spawn delay shared loadstring getfenv setfenv newproxy gcinfo plugin SharedTable vector _G _VERSION elapsedTime CatalogSearchParams " +
  "and break do else elseif end false for function if in local nil not or repeat return then true until while continue self export").split(/\s+/));
let malos = 0;
(function rec(d) { for (const e of fs.readdirSync(d)) { const p = path.join(d, e);
  if (fs.statSync(p).isDirectory()) { rec(p); continue; } if (!p.endsWith(".luau")) continue;
  let t = fs.readFileSync(p, "utf8");
  // saca comentarios y textos sin mover los renglones
  t = t.replace(/--\[(=*)\[[\s\S]*?\]\1\]|--[^\n]*|\[(=*)\[[\s\S]*?\]\2\]|"(?:\\[\s\S]|[^"\\\n])*"|'(?:\\[\s\S]|[^'\\\n])*'/g, (m) => m.replace(/[^\n]/g, " "));
  t = t.replace(/`(?:\\[\s\S]|[^`\\])*`/g, (m) => m.replace(/[^\n]/g, " "));
  const dec = new Set();
  for (const m of t.matchAll(/\blocal\s+function\s+(\w+)/g)) dec.add(m[1]);
  for (const m of t.matchAll(/\blocal\s+([\w\s,:?{}\[\].|&()<>\->]*?)(?==|\n|$)/g)) for (const x of m[1].split(",")) { const y = x.trim().match(/^\w+/); if (y) dec.add(y[0]); }
  for (const m of t.matchAll(/\bfunction\b[^(\n]*(?:<[^>]*>)?\(([\s\S]*?)\)/g)) for (const y of m[1].matchAll(/(\w+)/g)) dec.add(y[1]);
  for (const m of t.matchAll(/\bfor\s+([\w\s,:]+?)\s*(?:=|\bin\b)/g)) for (const x of m[1].split(",")) dec.add(x.trim().split(/\W/)[0]);
  for (const m of t.matchAll(/^\s*(?:export\s+)?type\s+(\w+)/gm)) dec.add(m[1]);
  for (const m of t.matchAll(/^\s*function\s+(\w+)\s*\(/gm)) dec.add(m[1]);
  const visto = new Set();
  t.split("\n").forEach((l, i) => { for (const m of l.matchAll(/(?<![\w.:"])([A-Za-z_]\w*)\s*(?=[.:(\[])(?!:\s*[\w({]+\s*[,)=?|])/g)) {
    const x = m[1]; if (G.has(x) || dec.has(x) || visto.has(x)) continue;
    const resto = l.slice(m.index + x.length); if (/^\s*:\s/.test(resto) || /^\s*::/.test(resto)) continue; // tipos
    visto.add(x); malos++; console.log(path.relative(src, p) + ":" + (i + 1) + "  " + x); } });
} })(src);
console.log(malos ? malos + " para mirar" : "BIEN: ningun nombre suelto");
