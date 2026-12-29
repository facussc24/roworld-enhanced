// Arma un lugar con las pruebas del original adentro. Uso: node armador/armar-pruebas.js salida.rbxlx [nombre=carpeta ...]
const fs = require("fs"), path = require("path");
const aca = fs.existsSync(path.join(__dirname, "../base-roworld")) ? path.join(__dirname, "../base-roworld") : path.join(__dirname, "..");
const cdata = (t) => "<![CDATA[" + t.split("]]>").join("]]]]><![CDATA[>") + "]]>";
let n = 0;
const item = (c, nombre, src, hijos) => `<Item class="${c}" referent="R${n++}"><Properties><string name="Name">${nombre}</string>${src === null ? "" : `<ProtectedString name="Source">${cdata(src)}</ProtectedString>`}</Properties>${hijos}</Item>\n`;
function carpeta(p) {
  return fs.readdirSync(p).sort().map((e) => { const q = path.join(p, e);
    if (fs.statSync(q).isDirectory()) return e === "Dev" || e === "legacy" ? "" : item("Folder", e, null, carpeta(q));
    return e.endsWith(".luau") ? item("ModuleScript", e.slice(0, -5), fs.readFileSync(q, "utf8"), "") : ""; }).join("");
}
const arboles = process.argv.slice(3).length ? process.argv.slice(3).map((a) => a.split("=")) : [["nuestro", aca]];
const cuerpo = arboles.map(([k, d]) => item("Folder", k, null, item("Folder", "src", null, carpeta(path.join(d, "src"))) + item("Folder", "tests", null, carpeta(path.join(d, "tests"))) + (fs.existsSync(path.join(d, "tools/parity")) ? item("Folder", "tools", null, item("Folder", "parity", null, carpeta(path.join(d, "tools/parity")))) : ""))).join("");
fs.writeFileSync(process.argv[2], '<roblox version="4">\n' + item("ServerStorage", "ServerStorage", null, item("ModuleScript", "PruebasOriginales", fs.readFileSync(path.join(__dirname, "pruebas-originales.luau"), "utf8"), "") + item("Folder", "Arboles", null, cuerpo)) + "</roblox>\n");
console.log("Listo:", process.argv[2]);
