// Escribe un trozo de Luau que pone en un Studio abierto los archivos que cambiaron. Uso: node armador/actualizar.js client/UI/CommandBar ...
const fs = require("fs"), path = require("path");
const src = path.join(__dirname, fs.existsSync(path.join(__dirname, "../base-roworld")) ? "../base-roworld/src" : "../src");
const R = { client: "game.StarterPlayer.StarterPlayerScripts.AirfrontClient", shared: "game.ReplicatedStorage.Airfront", server: "game.ServerScriptService.AirfrontServer" };
for (const a of process.argv.slice(2)) { const p = a.split("/"); const t = fs.readFileSync(path.join(src, a + ".luau"), "utf8");
  let k = "="; while (t.includes("]" + k + "]")) k += "="; console.log(`${R[p[0]]}.${p.slice(1).join(".")}.Source = [${k}[\n${t}]${k}]`); }
