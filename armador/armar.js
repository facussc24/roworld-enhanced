// Arma JuegoBase.rbxlx con el codigo de base-roworld, siguiendo su default.project.json. No usa programas externos.
// Uso: node armador/armar.js [salida.rbxlx] [pruebas | publicar]
const fs = require("fs"), path = require("path");
// (esta carpeta puede estar al lado de base-roworld o adentro del repositorio)
const base = fs.existsSync(path.join(__dirname, "../base-roworld")) ? path.join(__dirname, "../base-roworld") : path.join(__dirname, "..");
const salida = process.argv[2] || path.join(__dirname, "../JuegoBase.rbxlx");
const esc = (t) => String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
const cdata = (t) => "<![CDATA[" + t.split("]]>").join("]]]]><![CDATA[>") + "]]>";
let n = 0; const cuenta = {};
const item = (clase, nombre, props, hijos) => { cuenta[clase] = (cuenta[clase] || 0) + 1;
  return `<Item class="${clase}" referent="RBX${n++}"><Properties><string name="Name">${esc(nombre)}</string>${props}</Properties>${hijos}</Item>\n`; };
const fuente = (p) => `<ProtectedString name="Source">${cdata(fs.readFileSync(p, "utf8"))}</ProtectedString>`;
const publicar = process.argv.includes("publicar");
const TIPOS = [[".server.luau", "Script"], [".client.luau", "LocalScript"], [".luau", "ModuleScript"]];

// Una carpeta con init.luau (o .server / .client) es ese programa, con el resto adentro.
function desdeRuta(p, nombre) {
  if (fs.statSync(p).isDirectory()) {
    const init = TIPOS.find(([fin]) => fs.existsSync(path.join(p, "init" + fin)));
    const hijos = fs.readdirSync(p).sort().filter((e) => !(init && e === "init" + init[0]) && !(publicar && e === "Dev")).map((e) => desdeRuta(path.join(p, e))).join("");
    nombre = nombre || path.basename(p);
    return init ? item(init[1], nombre, fuente(path.join(p, "init" + init[0])), hijos) : item("Folder", nombre, "", hijos);
  }
  const tipo = TIPOS.find(([fin]) => p.endsWith(fin));
  return tipo ? item(tipo[1], nombre || path.basename(p).slice(0, -tipo[0].length), fuente(p), "") : "";
}

const ENUMS = { Technology: { Legacy: 0, Voxel: 1, Compatibility: 2, ShadowMap: 3, Future: 4 }, ScreenOrientation: { LandscapeLeft: 0, LandscapeRight: 1, LandscapeSensor: 2, Portrait: 3, Sensor: 4 }, TonemapperPreset: { Default: 0, Retro: 1 } };
const propiedad = ([k, v]) => {
  if (ENUMS[k]) { if (!(v in ENUMS[k])) throw new Error("Valor desconocido: " + k + " " + v); return `<token name="${k}">${ENUMS[k][v]}</token>`; }
  if (typeof v === "boolean") return `<bool name="${k}">${v}</bool>`;
  if (typeof v === "number") return `<float name="${k}">${v}</float>`;
  if (Array.isArray(v)) return `<Color3 name="${k}"><R>${v[0]}</R><G>${v[1]}</G><B>${v[2]}</B></Color3>`;
  return `<string name="${k}">${esc(v)}</string>`;
};
function nodo(nombre, d) {
  if (d.$path) return desdeRuta(path.join(base, d.$path), nombre);
  return item(d.$className || nombre, nombre, Object.entries(d.$properties || {}).map(propiedad).join(""),
    Object.entries(d).filter(([k]) => !k.startsWith("$")).map(([k, v]) => nodo(k, v)).join(""));
}
// Con "publicar" al final sigue release.project.json: sin las herramientas de prueba (client/Dev, server/Dev).
const proyecto = publicar ? "release.project.json" : "default.project.json";
const arbol = JSON.parse(fs.readFileSync(path.join(base, proyecto), "utf8")).tree;
// Con "pruebas" al final van tambien las simulaciones: require(game.ServerStorage.Pruebas.partidas)
const pruebas = !process.argv.includes("pruebas") ? "" : item("ServerStorage", "ServerStorage", "", item("Folder", "Pruebas", "",
  desdeRuta(path.join(__dirname, "probar-errores.luau")) + desdeRuta([path.join(__dirname, "partidas.luau"), path.join(__dirname, "../.claude/skills/balance-del-juego/partidas.luau")].find((p) => fs.existsSync(p)))));
const xml = '<roblox version="4">\n' + Object.entries(arbol).filter(([k]) => !k.startsWith("$")).map(([k, v]) => nodo(k, v)).join("") + pruebas + "</roblox>\n";
fs.writeFileSync(salida, xml);
console.log(`Listo: ${salida} (${(xml.length / 1048576).toFixed(1)} MB)`, cuenta);
