#!/usr/bin/env python3
"""Memotong gambar referensi layar 'Shift Selesai!' menjadi aset game.
Pemakaian: python3 tools/slice_summary.py [referensi.png]
Hasil (assets/ui/summary/): base_cat.png (latar+panel+kucing, tanpa bagian dinamis), base.png (sama, tanpa kucing), star_on.png, star_off.png, btn_shop/next/menu.png, layout.json
"""
import os, sys, json
import numpy as np, cv2
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "ui", "summary")
REF = sys.argv[1] if len(sys.argv) > 1 else os.path.join(OUT, "reference.png")
W, H = 1280, 696

src = Image.open(REF).convert("RGB")
SW, SH = src.size
sx, sy = W / SW, H / SH
a = np.array(src).astype(np.float32)


def erase_rows(img, x0, x1, y0, y1, sl, sr):
    """Hapus area dengan interpolasi horizontal antara piksel kiri (x=sl) dan kanan (x=sr) per baris."""
    out = img.copy()
    L = img[y0:y1, sl:sl + 3].mean(axis=1)
    R = img[y0:y1, sr:sr + 3].mean(axis=1)
    t = np.linspace(0, 1, x1 - x0)[None, :, None]
    out[y0:y1, x0:x1] = L[:, None, :] * (1 - t) + R[:, None, :] * t
    return out


# ---- bagian dinamis (dihapus dari latar, digambar ulang oleh game) ----
regions = {
    "subtitle": (868, 1328, 242, 292, 856, 1340),
    "stars":    (912, 1275, 282, 394, 902, 1284),
    "num1":     (672, 828, 452, 514, 662, 838),
    "num2":     (1028, 1158, 452, 514, 1016, 1168),
    "num3":     (1382, 1472, 452, 514, 1372, 1484),
    "total":    (1162, 1238, 584, 628, 1160, 1233),
}
base = a.copy()
for k, (x0, x1, y0, y1, sl, sr) in regions.items():
    base = erase_rows(base, x0, x1, y0, y1, sl, sr)

Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "base_cat.png"))

# ---- kucing + garis seru: isian untuk latar tanpa kucing ----
mask = np.zeros((SH, SW), np.uint8)
mask[290:740, 55:512] = 255
# jangan menyentuh kotak tips
mask[752:, :] = 0
# isian area kucing: gradasi per baris antara tepi kiri & kanan, lalu diburamkan (latar aslinya sudah buram)
y0m, y1m, x0m, x1m = 285, 745, 52, 515
filled = base.copy()
Lc = base[y0m:y1m, 40:44].mean(axis=1)
Rc = base[y0m:y1m, 524:528].mean(axis=1)
tt = np.clip((np.arange(x1m - x0m) - 25) / 90.0, 0, 1)[None, :, None]
tt = tt * tt * (3 - 2 * tt)
filled[y0m:y1m, x0m:x1m] = Lc[:, None, :] * (1 - tt) + Rc[:, None, :] * tt
filled[y0m:y1m, x0m - 20:x1m + 20] = cv2.GaussianBlur(filled[y0m:y1m, x0m - 20:x1m + 20], (0, 0), 14)
feather = cv2.GaussianBlur(cv2.dilate(mask, np.ones((9, 9), np.uint8)).astype(np.float32) / 255.0, (0, 0), 6)[..., None]
nocat = base * (1 - feather) + filled * feather

Image.fromarray(np.clip(nocat, 0, 255).astype(np.uint8)).resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "base.png"))


def cut(box, bg, alpha_fn, name, pad=0):
    x0, y0, x1, y1 = box
    crop = a[y0:y1, x0:x1]
    diff = np.abs(crop - bg[y0:y1, x0:x1]).max(axis=2)
    al = alpha_fn(diff, crop)
    rgba = np.dstack([crop, al * 255]).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA")
    tw, th = max(1, round((x1 - x0) * sx)), max(1, round((y1 - y0) * sy))
    im = im.resize((tw, th), Image.LANCZOS)
    im.save(os.path.join(OUT, name))
    return (x0 * sx, y0 * sy, tw, th)


soft = lambda d, c: np.clip((d - 10.0) / 40.0, 0, 1)
layout = {}

# bintang: ambil dari latar yang sudah bersih
slots = [(915, 1032), (1035, 1152), (1155, 1275)]
bgstar = base  # latar dengan area bintang sudah dihapus
cent = []
for i, (x0, x1) in enumerate(slots):
    crop = a[282:394, x0:x1]
    d = np.abs(crop - bgstar[282:394, x0:x1]).max(axis=2)
    ys, xs = np.where(d > 25)
    bx0, bx1, by0, by1 = xs.min() + x0 - 3, xs.max() + x0 + 4, ys.min() + 282 - 3, ys.max() + 282 + 4
    box = (bx0, by0, bx1, by1)
    name = "star_on.png" if i == 0 else None
    if i in (0, 2):
        r = cut(box, bgstar, soft, "star_on.png" if i == 0 else "star_off.png")
        layout["star_on" if i == 0 else "star_off"] = list(r)
    cent.append([(bx0 + bx1) / 2 * sx, (by0 + by1) / 2 * sy])
layout["star_centers"] = cent

# tombol (dipotong berbentuk pil supaya bisa di-hover/scale)
btns = {"btn_shop": (588, 648, 1053, 753), "btn_next": (1063, 648, 1575, 753), "btn_menu": (876, 764, 1288, 859)}
for name, (x0, y0, x1, y1) in btns.items():
    crop = Image.fromarray(a[y0:y1, x0:x1].astype(np.uint8)).convert("RGBA")
    m = Image.new("L", crop.size, 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([2, 2, crop.size[0] - 3, crop.size[1] - 3], radius=int((y1 - y0) * 0.46), fill=255)
    crop.putalpha(m)
    tw, th = round((x1 - x0) * sx), round((y1 - y0) * sy)
    crop.resize((tw, th), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    layout[name] = [x0 * sx, y0 * sy, tw, th]

# posisi teks dinamis (pusat) dalam koordinat game
layout["subtitle_center"] = [1097 * sx, 265 * sy]
layout["num1_center"] = [748 * sx, 483 * sy]
layout["num2_center"] = [1092 * sx, 483 * sy]
layout["num3_center"] = [1427 * sx, 483 * sy]
layout["total_num_left"] = [1166 * sx, 604 * sy]
json.dump(layout, open(os.path.join(OUT, "layout.json"), "w"), indent=1)
print(json.dumps(layout, indent=1))
