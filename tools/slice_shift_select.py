#!/usr/bin/env python3
"""Memotong gambar referensi layar 'Pilih Shift' menjadi aset game.
Pemakaian: python3 tools/slice_shift_select.py [referensi.png]
Hasil (assets/ui/shift/): base.png (seluruh layar), btn_pick_pagi/siang/sore.png, btn_back.png, layout.json
"""
import os, sys, json
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "ui", "shift")
REF = sys.argv[1] if len(sys.argv) > 1 else os.path.join(OUT, "reference.png")
W, H = 1280, 696

src = Image.open(REF).convert("RGB")
SW, SH = src.size
sx, sy = W / SW, H / SH
src.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "base.png"))

btns = {
    "btn_pick_pagi": (163, 689, 525, 781),
    "btn_pick_siang": (669, 689, 1030, 781),
    "btn_pick_sore": (1180, 689, 1541, 781),
    "btn_back": (674, 825, 1017, 914),
}
layout = {}
for name, (x0, y0, x1, y1) in btns.items():
    crop = src.crop((x0, y0, x1, y1)).convert("RGBA")
    m = Image.new("L", crop.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([2, 2, crop.size[0] - 3, crop.size[1] - 3], radius=int((y1 - y0) * 0.46), fill=255)
    crop.putalpha(m)
    tw, th = round((x1 - x0) * sx), round((y1 - y0) * sy)
    crop.resize((tw, th), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    layout[name] = [round(x0 * sx, 1), round(y0 * sy, 1), tw, th]
json.dump(layout, open(os.path.join(OUT, "layout.json"), "w"), indent=1)
print(json.dumps(layout))
