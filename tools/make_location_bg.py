"""Buat latar lokasi baru dari assets/ui/ref/bg.png: pemandangan jendela diganti + warna ruangan disesuaikan.
Jalankan: python3 tools/make_location_bg.py"""
import math, random
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
SRC = "assets/ui/ref/bg.png"; OUT = "assets/ui/locations/"
S = 1703 / 640
WINDOWS = [(48, 30, 190, 165), (248, 0, 438, 195)]  # kotak jendela (koordinat pratinjau 640 px)

def window_mask(im):
    w, h = im.size; px = im.load()
    m = Image.new("L", im.size, 0); mp = m.load()
    for x0, y0, x1, y1 in WINDOWS:
        for y in range(int(y0 * S), min(h, int(y1 * S))):
            for x in range(int(x0 * S), int(x1 * S)):
                r, g, b = px[x, y]
                if not (r > b + 22 and r > g + 12):
                    mp[x, y] = 255
    return m.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.5))

def scene_pantai(w, h):
    im = Image.new("RGB", (w, h)); d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / h; d.line([(0, y), (w, y)], fill=(int(255 - 40 * t), int(190 + 30 * t), int(150 + 70 * t)))
    d.ellipse((900, 150, 1060, 310), fill=(255, 236, 170))
    sea = int(h * 0.34)
    for y in range(sea, int(h * 0.52)):
        t = (y - sea) / (h * 0.18); d.line([(0, y), (w, y)], fill=(int(70 + 60 * t), int(170 + 40 * t), int(205 + 20 * t)))
    for i in range(14):
        y = sea + 20 + i * 12; x = (i * 137) % w
        d.line([(x, y), (x + 90, y)], fill=(225, 245, 250), width=3)
    d.rectangle((0, int(h * 0.52), w, h), fill=(244, 214, 160))
    for px_, top in [(250, 0.12), (1180, 0.08)]:
        d.line([(px_, h * 0.6), (px_ + 30, h * top + 40)], fill=(150, 100, 60), width=22)
        cx, cy = px_ + 30, h * top + 40
        for a in range(0, 360, 45):
            ex = cx + 150 * math.cos(math.radians(a)); ey = cy + 70 * math.sin(math.radians(a)) + 30
            d.line([(cx, cy), (ex, ey)], fill=(70, 160, 90), width=26)
    return im

def scene_salju(w, h):
    im = Image.new("RGB", (w, h)); d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / h; d.line([(0, y), (w, y)], fill=(int(170 + 50 * t), int(200 + 35 * t), int(235 + 15 * t)))
    for x0, peak, base in [(-100, 0.15, 0.55), (500, 0.05, 0.55), (1050, 0.18, 0.55)]:
        d.polygon([(x0, h * base), (x0 + 420, h * peak), (x0 + 840, h * base)], fill=(150, 170, 205))
        d.polygon([(x0 + 300, h * (peak + 0.12)), (x0 + 420, h * peak), (x0 + 540, h * (peak + 0.12))], fill=(250, 252, 255))
    d.rectangle((0, int(h * 0.55), w, h), fill=(242, 247, 252))
    for tx in range(80, w, 230):
        b = h * 0.62 + (tx % 3) * 30
        for k in range(3):
            d.polygon([(tx - 70 + k * 12, b - k * 70), (tx, b - 150 - k * 70), (tx + 70 - k * 12, b - k * 70)], fill=(60, 120, 100))
    rnd = random.Random(7)
    for _ in range(400):
        x, y, r = rnd.randrange(w), rnd.randrange(h), rnd.choice([3, 4, 5])
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255))
    return im

def build(name, scene_fn, tint, bright, sat):
    src = Image.open(SRC).convert("RGB"); w, h = src.size
    mask = window_mask(src)
    room = ImageEnhance.Color(ImageEnhance.Brightness(src).enhance(bright)).enhance(sat)
    room = Image.blend(room, Image.new("RGB", (w, h), tint), 0.12)
    room.paste(scene_fn(w, h), (0, 0), mask)
    room.save(OUT + "bg_%s.png" % name)

# build("pantai", scene_pantai, (255, 200, 140), 1.03, 1.1)  # level 2 kini memakai bg_teras.png (ilustrasi)
# build("salju", scene_salju, (170, 200, 255), 1.0, 0.85)  # level 3 kini memakai bg_pantai.png (ilustrasi)
print("ok")
