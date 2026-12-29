"""Dibuja las 10 imagenes que en RoWorld son privadas. Solo pide numpy y Pillow (y node para descomprimir el mapa).
Uso: python armador/imagenes.py carpeta_de_salida      Despues se suben y su numero va en Assets/{MapFx,CrateArt,ArsenalMaps}.luau"""
import math, os, re, subprocess, sys, types, shutil
import numpy as np
from PIL import Image, ImageDraw
aca = os.path.dirname(os.path.abspath(__file__))
base = os.path.join(aca, "../base-roworld") if os.path.isdir(os.path.join(aca, "../base-roworld")) else os.path.join(aca, "..")
out = sys.argv[1]; os.makedirs(out, exist_ok=True)

def guardar(nombre, a):
    im = np.zeros(a.shape + (4,), np.uint8); im[..., :3] = 255; im[..., 3] = np.round(np.clip(a, 0, 1) * 255)
    Image.fromarray(im).save(os.path.join(out, nombre + ".png"), optimize=True)
def malla(w, h):
    ys, xs = np.mgrid[0:h, 0:w].astype(float); return (xs + .5) / w * 2 - 1, (ys + .5) / h * 2 - 1
def poligonos(px, vb, dibujar, k=8):
    im = Image.new("L", (px * k, px * k), 0); dibujar(ImageDraw.Draw(im), px * k / vb)
    return np.asarray(im.resize((px, px), Image.LANCZOS), float) / 255

# --- brillos del menu (mismas formas que assets/crate/*.svg y tools/assets/make_crate_art.py)
x, y = malla(256, 256); r = np.hypot(x, y); guardar("glow", np.interp(r, [0, .4, 1], [1, .45, 0]))
guardar("ring", np.exp(-(((r - .8) / .075) ** 2)) + .12 * np.clip(1 - r / .8, 0, 1) * (r < .8))
def rayos(d, s):
    for i in range(16):
        a = math.radians(i * 22.5); f = lambda px, py: ((256 + (px - 256) * math.cos(a) - (py - 256) * math.sin(a)) * s, (256 + (px - 256) * math.sin(a) + (py - 256) * math.cos(a)) * s)
        d.polygon([f(256, 256), f(236, 0), f(276, 0)], fill=255)
x, y = malla(512, 512); guardar("rays", poligonos(512, 512, rayos, 4) * np.interp(np.hypot(x, y), [0, .35, 1], [1, .75, 0]))
def chispa(d, s):
    p = []
    def curva(a, b, c, e): p.extend([(((1-t)**3*a[0]+3*(1-t)**2*t*b[0]+3*(1-t)*t*t*c[0]+t**3*e[0])*s, ((1-t)**3*a[1]+3*(1-t)**2*t*b[1]+3*(1-t)*t*t*c[1]+t**3*e[1])*s) for t in np.linspace(0, 1, 24)])
    curva((32,2),(34,22),(42,30),(62,32)); curva((62,32),(42,34),(34,42),(32,62)); curva((32,62),(30,42),(22,34),(2,32)); curva((2,32),(22,30),(30,22),(32,2)); d.polygon(p, fill=255)
guardar("sparkle", poligonos(64, 64, chispa))
def cofre(d, s):
    R = lambda a, b, c, e, r, n: d.rounded_rectangle([a*s, b*s, c*s, e*s], r*s, fill=255, corners=n)
    R(5, 12, 59, 25, 4, (True, True, False, False)); R(5, 29, 59, 53, 5, (False, False, True, True))
    d.ellipse([27.6*s, 33*s, 36.4*s, 41.8*s], fill=0); d.polygon([(29.2*s, 40.8*s), (34.8*s, 40.8*s), (36.1*s, 47.4*s), (27.9*s, 47.4*s)], fill=0)
guardar("icon", poligonos(128, 64, cofre))
x, y = malla(128, 512); v = (y + 1) / 2; guardar("beam", np.exp(-((x / .42) ** 2)) * v ** 1.6 * np.clip((1 - v) / .06, 0, 1) ** .5)
x, y = malla(512, 64); guardar("flare", np.exp(-((y / .18) ** 2)) * np.clip(1 - abs(x), 0, 1) ** 1.4)
x, y = malla(32, 256); guardar("streak", np.exp(-((x / .3) ** 2)) * np.clip(1 - abs(y), 0, 1) ** 1.2)

# --- explosiones, humo y bandera: la lamina ya dibujada
shutil.copy(os.path.join(base, "assets/map_fx/map_fx.png"), os.path.join(out, "map_fx.png"))

# --- fondo del Arsenal: el programa del original, con node en lugar de la libreria zstandard
class Descomprime:
    def decompress(self, b): return subprocess.run(["node", "-e", "const c=[];process.stdin.on('data',d=>c.push(d)).on('end',()=>process.stdout.write(require('zlib').zstdDecompressSync(Buffer.concat(c))))"], input=b, capture_output=True, check=True).stdout
z = types.ModuleType("zstandard"); z.ZstdDecompressor = Descomprime; sys.modules["zstandard"] = z
sys.path.insert(0, os.path.join(base, "tools/assets")); sys.dont_write_bytecode = True
import make_arsenal_maps as m
m.BUILD = out; _, puestos, tam = m.build()
man = open(m.MANIFEST, encoding="utf-8").read()
assert tuple(map(int, re.search(r"size = Vector2.new\((\d+), (\d+)\)", man).groups())) == tam, "el tamaño no coincide"
for k, l in puestos.items():
    for a, b in l: assert f"Vector2.new({a}, {b})" in man, (k, a, b)
print("coinciden los lugares de cada escena")
