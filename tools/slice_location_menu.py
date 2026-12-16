#!/usr/bin/env python3
"""Memotong gambar mini tiap lokasi untuk pemilih lokasi (layar Pilih Shift).

Pemakaian: python3 tools/slice_location_menu.py   (butuh Pillow)
Sumber : assets/ui/shift/reference_menu.png (1672 x 941)
Hasil  : assets/ui/shift/loc_<id>.png (tanpa gembok; gembok lokasi terkunci ditambahkan oleh game)
"""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "shift")
ref = Image.open(os.path.join(OUT, "reference_menu.png")).convert("RGB")

for key, top in {"kota": 112, "teras": 190, "pantai": 264, "salju": 335}.items():
    img = ref.crop((1248, top, 1374, top + 63))
    k = 4
    mask = Image.new("L", (img.width * k, img.height * k), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, mask.width - 1, mask.height - 1], 14 * k, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask.resize(img.size, Image.LANCZOS))
    out.save(os.path.join(OUT, f"loc_{key}.png"))
