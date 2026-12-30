"""Icono (1024) y miniatura (1920x1080) de Conquistia, dibujados con el mapa mundial del juego.
Uso: python armador/portada.py carpeta_con_ter.bin_y_nat.json carpeta_de_salida   (los hace: node armador/portada-datos.js . carpeta)"""
import json, sys, colorsys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S, out = sys.argv[1], sys.argv[2]
W, H = 2000, 1000
t = np.fromfile(S + "/ter.bin", np.uint8)[:W * H].reshape(H, W); land = t >= 128
nat = json.load(open(S + "/nat.json", encoding="utf-8"))
rng = np.random.default_rng(7)
def ruido(paso, amp):
    a = rng.normal(size=(H // paso + 3, W // paso + 3)).astype(np.float32)
    return np.asarray(Image.fromarray(a).resize((W, H), Image.BICUBIC)) * amp
ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
xs2 = xs + ruido(24, 13) + ruido(7, 4); ys2 = ys + ruido(24, 13) + ruido(7, 4)
best = np.full((H, W), 1e12, np.float32); own = np.zeros((H, W), int)
for i, (_, x, y) in enumerate(nat):
    d = (xs2 - x) ** 2 + (ys2 - y) ** 2; m = d < best; best[m] = d[m]; own[m] = i
pal = [np.array(colorsys.hsv_to_rgb((i * 0.381) % 1, .62 if i % 2 else .74, .95 if i % 3 else .84)) * 255 for i in range(len(nat))]
img = np.zeros((H, W, 3), np.float32); img[:] = (38, 104, 158)
costa = np.asarray(Image.fromarray((land * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7)), np.float32)[..., None] / 255
img += costa * np.array((60, 80, 80))
col = np.array(pal)[own]; mag = (t & 31)[..., None] / 31
col = col * (1.03 - .16 * mag)
img[land] = col[land]
b = np.zeros((H, W), bool)
for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
    o = np.roll(own, (dy, dx), (0, 1)); l = np.roll(land, (dy, dx), (0, 1)); b |= land & ((o != own) | ~l)
img[b] = col[b] * .52
base = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
def recorte(x, y, w, h, k): return base.crop((x, y, x + w, y + h)).resize((w * k, h * k), Image.NEAREST).convert("RGBA")
def vineta(im, f=.55):
    w, h = im.size; Y, X = np.mgrid[0:h, 0:w]; r = np.hypot((X / w - .5) * 1.35, (Y / h - .5) * 1.35)
    a = np.zeros((h, w, 4), np.uint8); a[..., 3] = np.clip((r - .35) * 2, 0, 1) * 255 * f; a[..., 2] = 24; a[..., 1] = 10
    im.alpha_composite(Image.fromarray(a))
def boom(im, cx, cy, R, px):
    n = int(R * 2 / px) + 2; a = np.zeros((n, n, 4), np.uint8); r0 = np.random.default_rng(int(cx))
    Y, X = np.mgrid[0:n, 0:n]; d = np.hypot(X - n / 2, Y - n / 2) / (n / 2); an = np.arctan2(Y - n / 2, X - n / 2)
    d = d + .10 * np.sin(an * 7 + 1) + .06 * np.sin(an * 13) + r0.normal(size=(n, n)) * .03
    for lim, c in ((.92, (120, 30, 20)), (.8, (214, 64, 26)), (.63, (255, 140, 36)), (.45, (255, 214, 90)), (.25, (255, 250, 220))): a[d < lim] = (*c, 255)
    e = Image.fromarray(a).resize((n * px, n * px), Image.NEAREST)
    g = Image.new("RGBA", im.size, (0, 0, 0, 0)); g.paste(Image.new("RGBA", e.size, (255, 150, 40, 210)), (int(cx - n * px / 2), int(cy - n * px / 2)), e)
    im.alpha_composite(g.filter(ImageFilter.GaussianBlur(R * .3))); im.alpha_composite(e, (int(cx - n * px / 2), int(cy - n * px / 2)))
def arco(im, a, b_, alto, ancho):
    d = ImageDraw.Draw(im); p = [(a[0] + (b_[0] - a[0]) * s, a[1] + (b_[1] - a[1]) * s - alto * 4 * s * (1 - s)) for s in np.linspace(0, 1, 60)]
    d.line(p, fill=(60, 14, 10, 255), width=ancho + 8, joint="curve"); d.line(p, fill=(255, 92, 60, 255), width=ancho, joint="curve")
def forma(im, dibujar, c1, c2, borde):
    m = Image.new("L", im.size, 0); dibujar(ImageDraw.Draw(m)); w, h = im.size
    g = m.filter(ImageFilter.MaxFilter(borde * 2 + 1)).filter(ImageFilter.GaussianBlur(1.5))
    s = Image.new("RGBA", im.size, (8, 14, 26, 255)); so = Image.new("RGBA", im.size, (0, 0, 0, 0)); so.paste(s, (0, borde), g); im.alpha_composite(so)
    im.paste(s, (0, 0), g); bb = m.getbbox(); Y = np.clip((np.arange(h) - bb[1]) / (bb[3] - bb[1]), 0, 1)[:, None, None]
    im.paste(Image.fromarray(np.broadcast_to(np.array(c1) * (1 - Y) + np.array(c2) * Y, (h, w, 3)).astype(np.uint8)), (0, 0), m)
F = lambda n: ImageFont.truetype("C:/Windows/Fonts/ariblk.ttf", n)
def texto(im, s, y, n, c1, c2, borde): forma(im, lambda d: d.text((im.size[0] / 2, y), s, font=F(n), fill=255, anchor="mm"), c1, c2, borde)
def corona(im, cx, cy, r):
    p = [(-1, .62), (-1.12, -.42), (-.52, .1), (0, -.86), (.52, .1), (1.12, -.42), (1, .62)]
    def d(q):
        q.polygon([(cx + a * r, cy + b_ * r) for a, b_ in p], fill=255)
        for a, b_ in ((-1.12, -.46), (0, -.92), (1.12, -.46)): q.ellipse((cx + a * r - r * .14, cy + b_ * r - r * .14, cx + a * r + r * .14, cy + b_ * r + r * .14), fill=255)
        q.rounded_rectangle((cx - r, cy + .7 * r, cx + r, cy + .95 * r), r * .06, fill=255)
    forma(im, d, (255, 240, 160), (242, 160, 32), int(r * .1))
# miniatura
im = recorte(760, 130, 480, 270, 4)
vineta(im); arco(im, (330, 900), (1560, 790), 420, 12)
boom(im, 1560, 790, 190, 8); boom(im, 300, 300, 95, 8)
corona(im, 960, 235, 120)
texto(im, "CONQUISTIA", 540, 236, (255, 250, 226), (70, 226, 196), 16)
texto(im, "CONQUER THE WORLD", 742, 96, (255, 236, 150), (255, 178, 46), 10)
im.convert("RGB").save(out + "/miniatura.png", optimize=True)
# icono
im = recorte(905, 170, 256, 256, 4)
vineta(im, .5); corona(im, 490, 470, 285); boom(im, 800, 800, 200, 8)
im.convert("RGB").save(out + "/icono.png", optimize=True)
