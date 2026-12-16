#!/usr/bin/env python3
"""Memotong ikon gembok dari gambar referensi layar terkunci.

Pemakaian: python3 tools/slice_lock.py   (butuh Pillow)
Sumber : assets/ui/shift/reference_locked.png (1699 x 926)
Hasil  : lock_big.png (gembok emas di kartu terkunci & lokasi terkunci)
"""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "shift")
ref = Image.open(os.path.join(OUT, "reference_locked.png")).convert("RGBA")
S = 8  # supersampling mask


def crop(box, draw_mask, out_scale):
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    m = Image.new("L", (w * S, h * S), 0)
    draw_mask(ImageDraw.Draw(m), lambda x, y: ((x - x0) * S, (y - y0) * S))
    size = (round(w * out_scale), round(h * out_scale))
    img = ref.crop(box).resize(size, Image.LANCZOS)
    img.putalpha(m.resize(size, Image.LANCZOS))
    return img


def big(d, p):
    # sengkang (busur luar), lalu lubang di dalamnya, lalu badan gembok
    d.rounded_rectangle([p(822, 351.5), p(896, 405)], radius=36.5 * S, fill=255, corners=(True, True, False, False))
    d.rounded_rectangle([p(840.5, 370), p(877.5, 405)], radius=18 * S, fill=0, corners=(True, True, False, False))
    d.rounded_rectangle([p(813.5, 388.5), p(905, 464)], radius=18 * S, fill=255)


scale = 1280 / 1699
crop((812, 350, 907, 466), big, scale * 2).save(os.path.join(OUT, "lock_big.png"))
