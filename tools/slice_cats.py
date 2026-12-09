"""Memotong 6 kucing dari lembar sprite (2 kolom x 3 baris, latar putih) -> assets/cats/cat_<jenis>_<mood>.png
Pemakaian: python3 tools/slice_cats.py <lembar_kucing.png>"""
import sys, os
import numpy as np, cv2
from scipy import ndimage as ndi
from PIL import Image

src = sys.argv[1]
out = os.path.join(os.path.dirname(__file__), "..", "assets", "cats")
im = np.array(Image.open(src).convert("RGB"))
H, W = im.shape[:2]
# latar = piksel hampir putih yang terhubung ke tepi gambar
near_white = (im.min(axis=2) >= 238)
lab, n = ndi.label(near_white)
edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))); edge.discard(0)
bgm = np.isin(lab, list(edge))
fg = ~bgm
fg = ndi.binary_opening(fg, iterations=1) | fg  # pertahankan garis tipis (kumis)
alpha = fg.astype(np.uint8) * 255
alpha = cv2.erode(alpha, np.ones((3, 3), np.uint8), iterations=1)      # buang tepi putih
alpha = cv2.GaussianBlur(alpha, (0, 0), 0.8)
# dekontaminasi tepi putih: tarik warna dari piksel dalam
rgb = im.astype(np.float32)
inner = cv2.erode((alpha > 250).astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool)
dist, idx = ndi.distance_transform_edt(~inner, return_indices=True)
near = (alpha < 250) & (dist < 6)
rgb[near] = rgb[idx[0][near], idx[1][near]]
rgba = np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha])

names = [["orange_happy", "orange_angry"], ["white_happy", "white_angry"], ["calico_happy", "calico_angry"]]
rows = [(0, 352), (352, 676), (676, H)]
cols = [(0, 512), (512, W)]
for r, (y0, y1) in enumerate(rows):
    for c, (x0, x1) in enumerate(cols):
        cell = alpha[y0:y1, x0:x1] > 12
        ys, xs = np.where(cell)
        bx0, bx1, by0, by1 = xs.min()+x0-4, xs.max()+x0+5, ys.min()+y0-4, ys.max()+y0+5
        crop = Image.fromarray(rgba[by0:by1, bx0:bx1], "RGBA")
        crop.save(os.path.join(out, "cat_%s.png" % names[r][c]))
        print(names[r][c], crop.size)
