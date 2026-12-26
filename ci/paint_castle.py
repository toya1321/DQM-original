import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = np.random.default_rng(5)
def noise(n, c):
    g = Image.fromarray((R.random((c, c)) * 255).astype(np.uint8))
    return np.asarray(g.resize((n, n), Image.BICUBIC), float) / 255
def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save("assets/town/%s.webp" % name, "WEBP", quality=93)
n = 1024
# marble checker floor with veins and inlaid corners
a = np.zeros((n, n, 3))
for j in range(4):
    for i in range(4):
        a[j*256:(j+1)*256, i*256:(i+1)*256] = (214, 208, 196) if (i+j) % 2 else (112, 116, 134)
veins = np.abs(noise(n, 14) + 0.5 * noise(n, 40) - 0.75)
a = a * (0.86 + 0.28 * noise(n, 20))[..., None] + (np.clip(1 - veins * 22, 0, 1) * 34)[..., None]
im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
for k in range(0, n + 1, 256):
    d.line([k, 0, k, n], fill=(84, 76, 70), width=5); d.line([0, k, n, k], fill=(84, 76, 70), width=5)
    for l in range(0, n + 1, 256): d.polygon([(k-16, l), (k, l-16), (k+16, l), (k, l+16)], fill=(186, 150, 78))
save(np.asarray(im, float), "marble")
# woven carpet: medallions and a gold lattice
im = Image.new("RGB", (512, 512), (138, 30, 44)); d = ImageDraw.Draw(im)
for x in range(0, 513, 128):
    for y in range(0, 513, 128):
        d.polygon([(x-64, y), (x, y-64), (x+64, y), (x, y+64)], outline=(196, 142, 64), width=4)
        d.ellipse([x-14, y-14, x+14, y+14], fill=(214, 166, 80))
        for dx, dy in ((28, 0), (-28, 0), (0, 28), (0, -28)): d.ellipse([x+dx-8, y+dy-8, x+dx+8, y+dy+8], fill=(172, 52, 60))
save(np.asarray(im, float) * (0.84 + 0.3 * noise(512, 200))[..., None], "carpet")
# arched stained glass window
w, h = 256, 640
im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
def arch(m, fill):
    d.ellipse([m, m, w-m, w-m], fill=fill); d.rectangle([m, w//2, w-m, h-m], fill=fill)
arch(0, (206, 198, 182, 255)); arch(18, (52, 44, 48, 255))
mask = Image.new("L", (w, h), 0); md = ImageDraw.Draw(mask)
md.ellipse([28, 28, w-28, w-28], fill=255); md.rectangle([28, w//2, w-28, h-28], fill=255)
glass = Image.new("RGBA", (w, h)); g = ImageDraw.Draw(glass)
colors = [(70, 130, 210), (232, 188, 76), (196, 62, 78), (86, 172, 128), (150, 190, 235), (240, 226, 170)]
for j in range(-1, 20):
    for i in range(-1, 6):
        x = i * 52 + (26 if j % 2 else 0); y = j * 36
        g.polygon([(x, y), (x+26, y+36), (x, y+72), (x-26, y+36)], fill=colors[R.integers(len(colors))] + (255,), outline=(40, 34, 40, 255), width=4)
g.ellipse([78, 130, 178, 230], fill=(246, 214, 110, 255), outline=(40, 34, 40, 255), width=7)
for k in range(8):
    t = k * 0.785
    g.line([128, 180, 128 + 50*np.cos(t), 180 + 50*np.sin(t)], fill=(40, 34, 40, 255), width=4)
g.line([128, 0, 128, h], fill=(40, 34, 40, 255), width=10); g.line([0, 300, w, 300], fill=(40, 34, 40, 255), width=10)
im.paste(glass, (0, 0), mask)
im.save("assets/town/stained_glass.webp", "WEBP", quality=93)

# warm hand-painted ashlar: soft bevels, colour drift, small chips
def stones(name):
    n = 1024; im = Image.new("RGB", (n, n), (150, 128, 104)); d = ImageDraw.Draw(im); h = 128
    for j in range(8):
        off = 128 if j % 2 else 0
        for i in range(-1, 5):
            x, y = i * 256 + off, j * h; k = R.uniform(.92, 1.07)
            c = lambda f, t=(226, 208, 176): tuple(int(min(255, v * k * f)) for v in t)
            d.rounded_rectangle([x+4, y+4, x+252, y+h-4], 14, fill=c(.82))
            d.rounded_rectangle([x+7, y+6, x+247, y+h-11], 12, fill=c(1.0))
            d.rounded_rectangle([x+14, y+11, x+236, y+44], 10, fill=c(1.07))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(2)), float)
    save(a * (.9 + .2 * noise(n, 18))[..., None] * (.96 + .08 * noise(n, 120))[..., None], name)
stones("castle_wall")
# tapestry with an original crest (crown, star and laurel)
w, h = 256, 512
im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
gold = (226, 180, 84, 255)
d.polygon([(8, 0), (248, 0), (248, 440), (128, 508), (8, 440)], fill=gold)
d.polygon([(22, 12), (234, 12), (234, 432), (128, 490), (22, 432)], fill=(132, 26, 46, 255))
d.ellipse([52, 150, 204, 302], outline=gold, width=9)
pts = [(128 + (62 if i % 2 == 0 else 26) * np.sin(i * np.pi / 8), 226 - (62 if i % 2 == 0 else 26) * np.cos(i * np.pi / 8)) for i in range(16)]
d.polygon(pts, fill=gold)
d.polygon([(72, 126), (68, 62), (98, 94), (128, 46), (158, 94), (188, 62), (184, 126)], fill=gold)
for t in np.linspace(.5, 2.6, 9):
    for s in (-1, 1):
        x, y = 128 + s * 92 * np.sin(t), 240 - 108 * np.cos(t)
        d.ellipse([x-9, y-15, x+9, y+15], fill=(188, 160, 70, 255))
for x in range(30, 232, 18): d.line([x, 440 - abs(x-128) * .1, x, 462 - abs(x-128) * .55], fill=gold, width=5)
a = np.asarray(im, float); a[..., :3] *= (.85 + .3 * noise(512, 160))[:, :256, None]
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save("assets/town/tapestry.webp", "WEBP", quality=93)
# soft gradients for contact shadows and candle glow
g = np.zeros((128, 128, 4), np.uint8); g[..., 3] = (np.linspace(0, 1, 128) ** 1.6 * 170).astype(np.uint8)[:, None]
Image.fromarray(g).save("assets/town/shade.webp", "WEBP", lossless=True)
y, x = np.mgrid[-1:1:128j, -1:1:128j]
g = np.zeros((128, 128, 4), np.uint8); g[..., :3] = (255, 196, 110); g[..., 3] = (np.clip(1 - np.hypot(x, y), 0, 1) ** 2 * 190).astype(np.uint8)
Image.fromarray(g).save("assets/town/glow.webp", "WEBP", lossless=True)
