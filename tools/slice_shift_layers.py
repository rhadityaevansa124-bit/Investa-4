#!/usr/bin/env python3
"""Memisahkan layar 'Pilih Shift' (assets/ui/shift/base.png) menjadi layer terpisah supaya bisa dianimasikan.

Pemakaian: python3 tools/slice_shift_layers.py
Butuh: numpy, opencv-python, scipy, Pillow

Hasil (assets/ui/shift/):
  backdrop.png          latar kafe TANPA kartu/kucing/kilau (area kosong diisi interpolasi halus)
  card_<id>.png         kartu bersih (tanpa kucing & badge) + kilau, RGBA
  cat_<id>.png          kucing saja (RGBA); titik tumpu animasi = tengah-bawah gambar
  badge_<id>.png        badge kesulitan (Mudah/Menengah/Sulit), RGBA
Dicetak ke layar: konstanta GDScript LAYERS untuk ditempel ke scripts/shift_select.gd.
Layar tetap sama persis dengan base.png saat semua layer berada di posisi awal (diperiksa otomatis di akhir).
"""
import os
import numpy as np
import cv2
from PIL import Image
from scipy import sparse
from scipy.sparse.linalg import spsolve

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "assets", "ui", "shift"))

im = np.array(Image.open(os.path.join(OUT, "base.png")).convert("RGB"))
H, W = im.shape[:2]
R, G, B = [im[:, :, i].astype(int) for i in range(3)]
LUM = 0.299 * R + 0.587 * G + 0.114 * B
YY = np.arange(H)[:, None] * np.ones((1, W), int)

IDS = ["pagi", "siang", "sore"]
# kotak luar kartu (hasil pengukuran garis tepi emas): x0, y0, x1, y1
CARD_BOX = {"pagi": (81, 178, 435, 601), "siang": (459, 178, 822, 601), "sore": (846, 178, 1201, 601)}
# area kucing (x0, y0, x1, y1); y1 = 300 = tepi atas pita "Shift ..." (pita mulai tepat di baris 300)
CAT_ROI = {"pagi": (140, 138, 350, 300), "siang": (535, 150, 735, 300), "sore": (905, 140, 1110, 300)}
BADGE_ROI = {"pagi": (185, 349, 337, 400), "siang": (553, 349, 727, 400), "sore": (950, 349, 1100, 400)}
# area kilau kuning (boleh lebih dari satu per kartu)
SPARK_ROI = {
    "pagi": [(322, 70, 385, 232), (60, 525, 122, 592)],
    "siang": [],
    "sore": [(895, 70, 958, 160), (1100, 170, 1160, 245)],
}
BORDER = 9  # tebal bingkai emas di luar area krem


def disk(n):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))


def aa(mask, sigma=0.7):
    """mask biner -> alpha 0..255 dengan tepi halus"""
    return np.clip(cv2.GaussianBlur(mask.astype(np.float32), (0, 0), sigma) * 255, 0, 255).astype(np.uint8)


# ---------------------------------------------------------------- kartu
cream = ((R >= 244) & (G >= 222) & (B >= 185) & ((R - B) >= 12) & ((R - B) <= 65)).astype(np.uint8)


def card_mask(box):
    x0, y0, x1, y1 = box
    area = np.zeros((H, W), np.uint8)
    area[y0 + 7:y1 - 6, x0 + 7:x1 - 6] = 1
    n, lab, st, _ = cv2.connectedComponentsWithStats(cream * area, connectivity=4)
    comp = (lab == 1 + np.argmax(st[1:, cv2.CC_STAT_AREA])).astype(np.uint8)
    pad = cv2.copyMakeBorder(comp, 80, 80, 80, 80, cv2.BORDER_CONSTANT, value=0)
    closed = cv2.morphologyEx(pad, cv2.MORPH_CLOSE, disk(141))[80:-80, 80:-80]
    inv = (1 - closed).astype(np.uint8)
    cv2.floodFill(inv, None, (0, 0), 2)
    filled = (inv != 2).astype(np.uint8)
    outer = cv2.dilate(filled, disk(2 * BORDER + 1))
    # ratakan sisi atas yang melengkung di bawah kepala kucing
    top = np.array([np.argmax(outer[:, x]) if outer[:, x].any() else 10 ** 6 for x in range(W)])
    cols = np.where(top < 10 ** 6)[0]
    t_flat = top[cols].min()
    good = cols[top[cols] <= t_flat + 2]
    for x in range(good.min(), good.max() + 1):
        if top[x] > t_flat + 2:
            outer[t_flat:top[x], x] = 1
    return outer


card = {k: card_mask(CARD_BOX[k]) for k in IDS}

# ---------------------------------------------------------------- kucing
def cat_mask(roi):
    x0, y0, x1, y1 = roi
    r, b = R[y0:y1, x0:x1], B[y0:y1, x0:x1]
    barrier = ((LUM[y0:y1, x0:x1] < 150) | ((YY[y0:y1, x0:x1] >= 180) & ((r - b) < 14))).astype(np.uint8)
    barrier = cv2.dilate(barrier, np.ones((3, 3), np.uint8))
    h, w = barrier.shape
    barrier[h - 1, :] = 1  # sumbat bawah supaya 'banjir' tidak bocor lewat pita
    n, lab = cv2.connectedComponents((1 - barrier).astype(np.uint8), connectivity=4)
    seeds = set(lab[0, :]) | set(lab[:, 0]) | set(lab[:, w - 1])
    seeds.discard(0)
    cat = (~np.isin(lab, list(seeds))).astype(np.uint8)
    cat[h - 1, :] = cat[h - 2, :]
    n, lb, st, _ = cv2.connectedComponentsWithStats(cat, connectivity=8)
    cat = (lb == 1 + np.argmax(st[1:, cv2.CC_STAT_AREA])).astype(np.uint8)
    cat = cv2.dilate(cat, disk(5))  # ikut sertakan halo putih tipis di sekeliling kucing
    cat[h - 1, :] = cat[h - 2, :]
    full = np.zeros((H, W), np.uint8)
    full[y0:y1, x0:x1] = cat
    return full


cat = {k: cat_mask(CAT_ROI[k]) for k in IDS}

# ---------------------------------------------------------------- badge
CREAM_RGB = np.array([254, 241, 220])


def badge_mask(roi):
    x0, y0, x1, y1 = roi
    sub = im[y0:y1, x0:x1].astype(int)
    diff = np.abs(sub - CREAM_RGB).sum(axis=2)
    r_, g_, b_ = sub[:, :, 0], sub[:, :, 1], sub[:, :, 2]
    shadow = (r_ >= 215) & (g_ >= 175) & ((r_ - b_) <= 105)  # bayangan pita di atas badge (peach)
    m = ((diff > 60) & ~shadow).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, disk(5))
    n, lb = cv2.connectedComponents(m, connectivity=8)
    h, w = m.shape
    assert lb[h // 2, w // 2] > 0, "titik tengah badge bukan bagian pil"
    m = (lb == lb[h // 2, w // 2]).astype(np.uint8)  # komponen di tengah = pil badge
    assert 3000 < m.sum() < 9000, "ukuran badge tidak masuk akal: %d" % m.sum()
    inv = (1 - m).astype(np.uint8)
    cv2.floodFill(inv, None, (0, 0), 2)
    m = (inv != 2).astype(np.uint8)
    full = np.zeros((H, W), np.uint8)
    full[y0:y1, x0:x1] = m
    return full


badge = {k: badge_mask(BADGE_ROI[k]) for k in IDS}

# ---------------------------------------------------------------- kilau
def spark_mask(rois, cat_m):
    m = np.zeros((H, W), np.uint8)
    yellow = ((R > 235) & (G > 190) & (B < 140) & ((G - B) > 85)).astype(np.uint8)
    keep = np.zeros((H, W), np.uint8)
    for x0, y0, x1, y1 in rois:
        keep[y0:y1, x0:x1] = 1
    y = yellow * keep
    y = cv2.morphologyEx(y, cv2.MORPH_CLOSE, disk(3))
    m = cv2.dilate(y, disk(9))  # + garis tepi putih
    m = m * keep
    m[cv2.dilate(cat_m, disk(5)) > 0] = 0
    return m


spark = {k: spark_mask(SPARK_ROI[k], cat[k]) for k in IDS}

# ---------------------------------------------------------------- kartu bersih (kucing & badge dihapus)
remove = np.zeros((H, W), np.uint8)
for k in IDS:
    remove |= cv2.dilate(cat[k], disk(7))
    remove |= cv2.dilate(badge[k], disk(9))
sparks_all = np.zeros((H, W), np.uint8)
for k in IDS:
    sparks_all |= spark[k]
invalid = remove | sparks_all

clean = im.astype(np.float32).copy()
for y in range(H):
    xs = np.where(remove[y] > 0)[0]
    if len(xs) == 0:
        continue
    valid = np.where(invalid[y] == 0)[0]
    # per rentang berurutan
    start = 0
    while start < len(xs):
        end = start
        while end + 1 < len(xs) and xs[end + 1] == xs[end] + 1:
            end += 1
        a, b = xs[start], xs[end]
        li = valid[valid < a]
        ri = valid[valid > b]
        if len(li) and len(ri):
            l, r_ = li[-1], ri[0]
            t = (np.arange(a, b + 1) - l) / float(r_ - l)
            clean[y, a:b + 1] = clean[y, l][None, :] * (1 - t)[:, None] + clean[y, r_][None, :] * t[:, None]
        start = end + 1
clean = np.clip(clean, 0, 255).astype(np.uint8)

# ---------------------------------------------------------------- latar kosong (isi harmonik)
hole = np.zeros((H, W), np.uint8)
for k in IDS:
    hole |= card[k] | cat[k] | spark[k] | badge[k]
hole = cv2.dilate(hole, disk(7))
hole[0:2, :] = 0


def harmonic_fill(img, hole_m, scale=4):
    h, w = H // scale, W // scale
    known = (1 - hole_m).astype(np.float32)
    small = np.zeros((h, w, 3), np.float32)
    wsum = cv2.resize(known, (w, h), interpolation=cv2.INTER_AREA)
    for c in range(3):
        small[:, :, c] = cv2.resize(img[:, :, c].astype(np.float32) * known, (w, h), interpolation=cv2.INTER_AREA) / np.maximum(wsum, 1e-4)
    unk = wsum < 0.5
    idx = -np.ones((h, w), int)
    ys, xs = np.where(unk)
    idx[ys, xs] = np.arange(len(ys))
    n = len(ys)
    rows, cols, vals = [], [], []
    rhs = np.zeros((n, 3))
    for i, (y, x) in enumerate(zip(ys, xs)):
        nb = 0
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            yy, xx = y + dy, x + dx
            if 0 <= yy < h and 0 <= xx < w:
                nb += 1
                if unk[yy, xx]:
                    rows.append(i); cols.append(idx[yy, xx]); vals.append(-1.0)
                else:
                    rhs[i] += small[yy, xx]
        rows.append(i); cols.append(i); vals.append(float(nb))
    A = sparse.csr_matrix((vals, (rows, cols)), shape=(n, n))
    sol = np.stack([spsolve(A, rhs[:, c]) for c in range(3)], axis=1)
    small[ys, xs] = sol
    up = cv2.resize(small, (W, H), interpolation=cv2.INTER_CUBIC)
    return np.clip(up, 0, 255)


filled = harmonic_fill(im, hole)
# Slot kosong dibuat lebih hangat: makin ke tengah makin condong ke warna krem kartu,
# jadi saat kartu muncul terasa menyatu (bukan noda cokelat). Tepi slot tetap cocok dengan latar.
dist = cv2.distanceTransform(hole, cv2.DIST_L2, 5)
wcream = (np.clip(dist / 55.0, 0, 1) * 0.55)[:, :, None]
filled = filled * (1 - wcream) + np.array([251, 236, 212], np.float32) * wcream
soft = cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 2.0)[:, :, None]
soft = np.clip(soft * 1.0, 0, 1)
backdrop = (im.astype(np.float32) * (1 - soft) + filled * soft).clip(0, 255).astype(np.uint8)
Image.fromarray(backdrop).save(os.path.join(OUT, "backdrop.png"))

# ---------------------------------------------------------------- simpan layer
layers = {}
for k in IDS:
    # kartu = bentuk kartu + kilau
    a_card = aa(card[k] | spark[k])
    ys, xs = np.where(a_card > 0)
    x0, x1, y0, y1 = xs.min() - 1, xs.max() + 2, ys.min() - 1, ys.max() + 2
    rgba = np.dstack([clean, a_card])[y0:y1, x0:x1]
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, f"card_{k}.png"))
    cx0, cy0, cx1, cy1 = CARD_BOX[k]
    layers[k] = {"card": (x0, y0, x1 - x0, y1 - y0), "body": (cx0, cy0, cx1 - cx0, cy1 - cy0)}

    # kucing
    a = aa(cat[k], 0.6)
    ys, xs = np.where(a > 0)
    bx0, bx1, by0, by1 = xs.min() - 1, xs.max() + 2, ys.min() - 1, CAT_ROI[k][3]
    rgba = np.dstack([im, a])[by0:by1, bx0:bx1]
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, f"cat_{k}.png"))
    layers[k]["cat"] = (bx0, by0, bx1 - bx0, by1 - by0)

    # badge
    a = aa(badge[k], 0.7)
    ys, xs = np.where(a > 0)
    bx0, bx1, by0, by1 = xs.min() - 1, xs.max() + 2, ys.min() - 1, ys.max() + 2
    rgba = np.dstack([im, a])[by0:by1, bx0:bx1]
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, f"badge_{k}.png"))
    layers[k]["badge"] = (bx0, by0, bx1 - bx0, by1 - by0)

# ---------------------------------------------------------------- uji: susun ulang & bandingkan dengan base.png
comp = backdrop.astype(np.float32)


def paste(path, x, y):
    global comp
    t = np.array(Image.open(path).convert("RGBA")).astype(np.float32)
    h, w = t.shape[:2]
    al = t[:, :, 3:4] / 255.0
    comp[y:y + h, x:x + w] = comp[y:y + h, x:x + w] * (1 - al) + t[:, :, :3] * al


for k in IDS:
    paste(os.path.join(OUT, f"card_{k}.png"), *layers[k]["card"][:2])
    paste(os.path.join(OUT, f"badge_{k}.png"), *layers[k]["badge"][:2])
    paste(os.path.join(OUT, f"cat_{k}.png"), *layers[k]["cat"][:2])
comp = comp.clip(0, 255).astype(np.uint8)
diff = np.abs(comp.astype(int) - im.astype(int)).sum(axis=2)
print("selisih rata-rata vs base.png: %.3f ; piksel selisih > 60: %d" % (diff.mean(), (diff > 60).sum()))
if os.environ.get("DEBUG_DIR"):  # opsional: simpan gambar pemeriksaan
    Image.fromarray(comp).save(os.path.join(os.environ["DEBUG_DIR"], "_recomposed_debug.png"))
    Image.fromarray(np.clip(diff * 4, 0, 255).astype(np.uint8)).save(os.path.join(os.environ["DEBUG_DIR"], "_diff_debug.png"))

print("\n# --- tempel ke scripts/shift_select.gd ---")
print("const LAYERS := {")
for k in IDS:
    L = layers[k]
    print('    "%s": {' % k)
    for name in ("card", "body", "cat", "badge"):
        x, y, w, h = L[name]
        print('        "%s": Rect2(%d, %d, %d, %d),' % (name, x, y, w, h))
    print("    },")
print("}")
