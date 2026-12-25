"""Hand-painted style, seamless textures. Run from the project root."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = np.random.default_rng(8)
def hexc(h): return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)
def noise(n, cells):
    g = (R.random((cells, cells)) * 255).astype(np.uint8)
    big = Image.fromarray(np.tile(g, (3, 3))).resize((n * 3, n * 3), Image.BICUBIC)
    return np.asarray(big.crop((n, n, n * 2, n * 2)), float) / 255
def wash(n, a, b, cells):
    t = np.clip((noise(n, cells) - .5) * 1.7 + .5, 0, 1)[..., None]
    return hexc(a) * (1 - t) + hexc(b) * t
def canvas(a): return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
def col(h, k=1.0): return tuple(int(v) for v in np.clip(hexc(h) * k, 0, 255))
def wrap(n, pts, fn):
    for dx in (-n, 0, n):
        for dy in (-n, 0, n):
            fn([(x + dx, y + dy) for x, y in pts])
def blob(d, n, x, y, rx, ry, fill):
    a = np.linspace(0, 6.283, 11)[:-1]
    k = R.uniform(.8, 1.15, 10)
    wrap(n, [(x + np.cos(t) * rx * s, y + np.sin(t) * ry * s) for t, s in zip(a, k)], lambda p: d.polygon(p, fill=fill))
def save(img, path):
    img.save(path, "WEBP", quality=92)

def meadow():
    n = 1024; im = canvas(wash(n, "5f9431", "8bb83f", 7)); d = ImageDraw.Draw(im)
    for _ in range(2600):
        x, y = R.uniform(0, n, 2); c = ["4f8229", "74a836", "96c247", "b3cf55"][R.choice(4, p=[.3, .35, .27, .08])]
        for i in range(4):
            bx = x + R.uniform(-14, 14); tip = (bx + R.uniform(-9, 9), y - R.uniform(14, 28))
            wrap(n, [(bx - 3.5, y), tip, (bx + 3.5, y)], lambda p: d.polygon(p, fill=col(c)))
    save(im.filter(ImageFilter.GaussianBlur(.8)), "assets/terrain/meadow_albedo.webp")

def cobbles(n, path, mortar, tones, count, gap):
    im = canvas(wash(n, mortar, mortar, 4)); d = ImageDraw.Draw(im); s = n / count
    for j in range(count):
        for i in range(count):
            x = (i + .5 * (j % 2) + R.uniform(-.12, .12)) * s; y = (j + .5 + R.uniform(-.1, .1)) * s
            c = tones[R.integers(len(tones))]; rx = s * .5 - gap; ry = s * .47 - gap
            blob(d, n, x, y + s * .05, rx, ry, col(c, .68))
            blob(d, n, x, y, rx * .96, ry * .94, col(c))
            blob(d, n, x - s * .06, y - s * .09, rx * .66, ry * .52, col(c, 1.10))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.1)), float) * (.9 + .2 * noise(n, 24))[..., None]
    save(canvas(a), path)

def trail():
    n = 1024; im = canvas(wash(n, "b48a52", "d6b276", 6)); d = ImageDraw.Draw(im)
    for _ in range(900):
        x, y = R.uniform(0, n, 2); r = R.uniform(3, 11)
        blob(d, n, x, y + 3, r, r * .7, col("8f6c40")); blob(d, n, x, y, r, r * .7, col("dfc38e"))
    save(im.filter(ImageFilter.GaussianBlur(1)), "assets/terrain/trail_albedo.webp")

def plaster():
    n = 512; a = wash(n, "eee0bd", "fff5da", 6) * (.95 + .09 * noise(n, 40))[..., None]
    save(canvas(a), "assets/town/plaster.webp")

def roof():
    n = 1024; im = Image.new("RGB", (n, n), col("6e2b20")); d = ImageDraw.Draw(im); w, h = 128, 128
    for j in range(8, -2, -1):
        for i in range(-1, 9):
            x = i * w + (w // 2) * (j % 2); y = j * h; k = R.uniform(.82, 1.16)
            for step, shade in enumerate((.74, .86, .96, 1.05)):
                d.rounded_rectangle([x + 4 + step * 6, y - 40, x + w - 4 - step * 6, y + h + 12 - step * 9], 46 - step * 7, fill=col("d35a36", k * shade))
            d.line([x + 40, y - 8, x + 38, y + h - 36], fill=col("f39a63", k), width=9)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1)), float) * (.88 + .24 * noise(n, 48))[..., None]
    save(canvas(a), "assets/town/roof.webp")

def wood():
    n = 1024; im = canvas(wash(n, "94602f", "bb8249", 6)); d = ImageDraw.Draw(im)
    for _ in range(1500):
        x, y = R.uniform(0, n, 2); l = R.uniform(50, 280)
        wrap(n, [(x, y), (x + R.uniform(-4, 4), y + l / 2), (x + R.uniform(-4, 4), y + l)], lambda p: d.line(p, fill=col(["70431f", "cd975c", "85532a"][R.integers(3)]), width=int(R.integers(2, 6))))
    for _ in range(14):
        x, y = R.uniform(0, n, 2)
        for r, c in ((22, "6b3e1e"), (13, "8d5a2e"), (6, "4f2c14")): blob(d, n, x, y, r * .6, r, col(c))
    for x in range(0, n, 256):
        d.rectangle([x, 0, x + 9, n], fill=col("51301a")); d.rectangle([x + 10, 0, x + 15, n], fill=col("d8a56a"))
        for y in (40, 490, 540, 990): blob(d, n, x + 34, y, 7, 7, col("3d2a1c"))
    save(im.filter(ImageFilter.GaussianBlur(.6)), "assets/town/wood.webp")

def plaster():
    n = 1024; a = wash(n, "ecdcb6", "fff4d6", 7) * (.95 + .09 * noise(n, 90))[..., None]
    im = canvas(a); d = ImageDraw.Draw(im)
    for _ in range(26):
        p = [tuple(R.uniform(0, n, 2))]
        for _ in range(5): p.append((p[-1][0] + R.uniform(-14, 14), p[-1][1] + R.uniform(6, 26)))
        wrap(n, p, lambda q: d.line(q, fill=col("cdb88c"), width=2))
    save(im, "assets/town/plaster.webp")

def ashlar(path, rows, tones, mortar, moss):
    n = 1024; im = canvas(wash(n, mortar, mortar, 4)); d = ImageDraw.Draw(im); h = n / rows
    for j in range(rows):
        x = start = R.uniform(0, 90)
        while x < start + n - 60:
            w = min(R.uniform(h * 1.1, h * 2.1), start + n - x)
            if start + n - x - w < h * .8: w = start + n - x
            c = tones[R.integers(len(tones))]; y = j * h
            def stone(dx0, dy0, dx1, dy1, fill, radius):
                for o in (-n, 0):
                    d.rounded_rectangle([x + o + dx0, y + dy0, x + o + w - dx1, y + h - dy1], radius, fill=fill)
            stone(5, 5, 5, 5, col(c, .68), 20)
            stone(8, 7, 9, 14, col(c), 18)
            stone(14, 11, 18, h * .45, col(c, 1.09), 14)
            for _ in range(10):
                blob(d, n, (x + R.uniform(20, max(21, w - 20))) % n, y + R.uniform(18, h - 22), R.uniform(3, 12), R.uniform(2, 6), col(c, R.choice([.84, 1.12])))
            x += w
    for _ in range(moss):
        x, y = R.uniform(0, n), R.integers(rows) * h
        for k in range(7):
            blob(d, n, x + R.uniform(-26, 26), y + R.uniform(-3, 12), R.uniform(5, 15), R.uniform(3, 9), col(["6f8a35", "87a043", "57702c"][R.integers(3)]))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.3)), float) * (.87 + .26 * noise(n, 20))[..., None] * (.93 + .14 * noise(n, 110))[..., None]
    save(canvas(a), path)

ashlar("assets/town/city_wall.webp", 7, ["cbb48c", "b9a17b", "d8c49c", "a99676", "c4a57e"], "7d6b51", 26)
ashlar("assets/town/city_paving.webp", 6, ["b6a184", "a08c72", "c2ac8a", "94846e", "b29272"], "57493a", 10)
meadow(); trail(); plaster(); roof(); wood()
cobbles(1024, "assets/town/stone.webp", "8d7458", ["d9c39a", "c9ae85", "e4d2ab", "bda88a"], 6, 4)
