const fs=require('fs'),z=require('zlib');const [,,root,out]=process.argv;
const w=fs.readFileSync(root+'/base-roworld/src/shared/Data/Maps/World.luau','utf8');
const m=[...w.matchAll(/terrain\s*=\s*(\[\[|")([A-Za-z0-9+\/=\s]+)/g)][0];
fs.writeFileSync(out+'/ter.bin',z.zstdDecompressSync(Buffer.from(m[2].replace(/\s/g,''),'base64')));
const n=[];for(const q of w.matchAll(/name = "([^"]+)", flag = "[^"]*", x = (\d+), y = (\d+)/g))n.push([q[1],+q[2],+q[3]]);
fs.writeFileSync(out+'/nat.json',JSON.stringify(n));console.log(n.length);
