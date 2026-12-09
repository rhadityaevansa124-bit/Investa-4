"""Memotong aset layar game langsung dari gambar referensi (1703x924) dan memasang latar bersih.
Pemakaian: python3 tools/slice_reference.py <gambar_referensi.png> <latar_bersih.png>
Hasil: assets/ui/ref/*.png (bg + sprite berkanal alpha) dan ref_layout.json (posisi dalam koordinat 1280x696)."""
import sys, json, os
import numpy as np, cv2
from scipy import ndimage as ndi
from PIL import Image

SRC = sys.argv[1]
BGSRC = sys.argv[2]
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "ref")
os.makedirs(OUT, exist_ok=True)
img = cv2.cvtColor(cv2.imread(SRC), cv2.COLOR_BGR2RGB)
H, W = img.shape[:2]
K = 1280.0 / W                     # skala ke viewport game

def rowfill(im, x0, x1, y0, y1, xl, xr):
    """Hapus teks pada kotak (x0..x1,y0..y1) dengan interpolasi horizontal per baris dari kolom bersih xl dan xr."""
    for y in range(y0, y1):
        a = im[y, xl-2:xl+3].mean(axis=0); b = im[y, xr-2:xr+3].mean(axis=0)
        for x in range(x0, x1):
            t = (x-xl)/float(xr-xl)
            im[y, x] = (a*(1-t)+b*t)
    return im

clean = img.astype(np.float32).copy()
# --- teks dinamis pada chip atas
rowfill(clean, 118, 268, 38, 80, 114, 270)          # "293 Koin"
rowfill(clean, 372, 530, 38, 80, 368, 534)          # "3 Reputasi"
rowfill(clean, 1304, 1472, 38, 80, 1300, 1476)      # "Pelanggan 2/5"
rowfill(clean, 1562, 1662, 38, 80, 1562, 1664)      # "Berhenti" (setelah ikon jeda)
# --- teks soal + petunjuk di papan pesanan
rowfill(clean, 735, 1450, 274, 396, 728, 1456)
rowfill(clean, 780, 1410, 446, 486, 772, 1418)
# --- label + isi bar kesabaran
rowfill(clean, 250, 500, 172, 205, 244, 504)
rowfill(clean, 236, 484, 207, 238, 232, 488)
# --- isi rak bahan (ikon + label)
rowfill(clean, 905, 1600, 752, 880, 900, 1606)
clean = np.clip(clean, 0, 255).astype(np.uint8)
cv2.imwrite("/tmp/clean.png", cv2.cvtColor(clean, cv2.COLOR_RGB2BGR))

def dark_border(im):
    r, g, b = [im[..., i].astype(int) for i in range(3)]
    return (r < 215) & (r > 95) & (g < 140) & (b < 100) & (r > g) & (r-b > 60)

def fill_inside(mask_border, bbox, close=3):
    x0, y0, x1, y1 = bbox
    sub = mask_border[y0:y1, x0:x1].astype(np.uint8)
    sub = cv2.morphologyEx(sub, cv2.MORPH_CLOSE, np.ones((close, close), np.uint8))
    free = ~sub.astype(bool)
    lab, n = ndi.label(free)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])))
    edge.discard(0)
    outside = np.isin(lab, list(edge))
    inside = ~outside
    lab2, n2 = ndi.label(inside)
    if n2 > 1:
        sizes = ndi.sum(inside, lab2, range(1, n2+1)); inside = lab2 == (1+int(np.argmax(sizes)))
    inside = ndi.binary_fill_holes(inside)
    full = np.zeros((H, W), bool); full[y0:y1, x0:x1] = inside
    return full

def smooth_alpha(m, erode=1):
    m = m.astype(np.uint8)*255
    if erode: m = cv2.erode(m, np.ones((3, 3), np.uint8), iterations=erode)
    m = cv2.GaussianBlur(m, (0, 0), 0.9)
    return m

DB = dark_border(clean)
objs = {}
objs["order"]    = fill_inside(DB, (630, 80, 1545, 548), 11)
objs["patience"] = fill_inside(DB, (208, 160, 548, 278), 17)
objs["shelf"]    = fill_inside(DB, (850, 732, 1655, 900), 17)
def rrect(box, r, extra=None):
    m = np.zeros((H, W), np.uint8)
    x0, y0, x1, y1 = box
    cv2.rectangle(m, (x0+r, y0), (x1-r, y1), 1, -1); cv2.rectangle(m, (x0, y0+r), (x1, y1-r), 1, -1)
    for cx, cy in [(x0+r, y0+r), (x1-r, y0+r), (x0+r, y1-r), (x1-r, y1-r)]:
        cv2.circle(m, (cx, cy), r, 1, -1)
    if extra is not None: cv2.fillPoly(m, [np.array(extra, np.int32)], 1)
    return m.astype(bool)
objs["shelf"] = rrect((859, 739, 1644, 889), 62)
objs["patience"] = rrect((216, 166, 540, 246), 30, [(362, 240), (396, 240), (378, 272)])
# nampan: piksel hampir tak berwarna (putih/abu) -> isi lubang
r, g, b = [clean[..., i].astype(int) for i in range(3)]
tray = ((np.max(clean, axis=2).astype(int)-np.min(clean, axis=2).astype(int)) < 42) & (np.max(clean, axis=2) > 150)
tm = np.zeros((H, W), bool); tm[565:745, 635:1335] = tray[565:745, 635:1335]
tm = cv2.morphologyEx(tm.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
lab, n = ndi.label(tm); sizes = ndi.sum(tm, lab, range(1, n+1)); tm = lab == (1+int(np.argmax(sizes)))
objs["tray"] = ndi.binary_fill_holes(tm)
# tombol hijau
green = (g > r+25) & (g > b+60)
gm = np.zeros((H, W), bool); gm[585:725, 95:605] = green[585:725, 95:605]
gm = cv2.morphologyEx(gm.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8)); lab, n = ndi.label(gm)
sizes = ndi.sum(gm, lab, range(1, n+1)); objs["serve"] = ndi.binary_fill_holes(lab == (1+int(np.argmax(sizes))))
# tombol merah muda (kosongkan) & merah (berhenti)
pink = ((b-g) > -22) & (r > 200) | ((r-g) > 88)
def pill(box, rule, close=7):
    x0, y0, x1, y1 = box
    m = np.zeros((H, W), bool); m[y0:y1, x0:x1] = rule[y0:y1, x0:x1]
    m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((close, close), np.uint8)); lab, n = ndi.label(m)
    sizes = ndi.sum(m, lab, range(1, n+1)); return ndi.binary_fill_holes(lab == (1+int(np.argmax(sizes))))
objs["reset"] = pill((115, 715, 590, 812), pink)
objs["quit"]  = pill((1490, 10, 1695, 104), pink)

# --- sprite berkanal alpha
layout = {}
names = {"order": "order_bubble", "patience": "patience_bubble", "shelf": "shelf", "tray": "tray", "serve": "btn_serve", "reset": "btn_reset", "quit": "btn_quit"}
for key, name in names.items():
    m = objs[key]
    ys, xs = np.where(m)
    x0, x1, y0, y1 = xs.min()-3, xs.max()+4, ys.min()-3, ys.max()+4
    a = smooth_alpha(m)
    rgba = np.dstack([clean, a])[y0:y1, x0:x1]
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name + ".png"))
    layout[name] = [round(x0*K, 1), round(y0*K, 1), round((x1-x0)*K, 1), round((y1-y0)*K, 1)]
    print(name, layout[name])

# --- chip atas (koin, reputasi, pelanggan): pil berbingkai coklat, kotak diukur dari gambar referensi
def pill_sprite(name, box):
    bx0, by0, bx1, by1 = box
    m = rrect(box, (by1-by0)//2)
    objs[name] = m
    a = smooth_alpha(m, erode=1)
    Image.fromarray(np.dstack([clean, a])[by0-2:by1+3, bx0-2:bx1+3], "RGBA").save(os.path.join(OUT, name + ".png"))
    layout[name] = [round((bx0-2)*K, 1), round((by0-2)*K, 1), round((bx1-bx0+5)*K, 1), round((by1-by0+5)*K, 1)]
    print(name, layout[name])
pill_sprite("chip_coin", (41, 21, 281, 93))
pill_sprite("chip_star", (299, 21, 544, 93))
pill_sprite("chip_person", (1241, 21, 1484, 92))

# --- alas kotak-kotak di bawah nampan: jajaran genjang dari referensi; bagian yang tertutup nampan/rak
#     diisi ulang dari pita gingham yang terlihat (dipantulkan bolak-balik)
poly_mat = np.array([(668, 620), (1290, 620), (1334, 725), (1336, 771), (607, 771)], np.int32)
mmask = np.zeros((H, W), np.uint8); cv2.fillPoly(mmask, [poly_mat], 1)
matimg = clean.copy()
colmean = clean[753:763, :, :].astype(np.float32).mean(axis=0)        # warna rata-rata pita gingham per kolom
for y in range(620, 772):
    for x in range(600, 1340):
        if not mmask[y, x]: continue
        if y >= 748 and x < 850: continue                       # piksel asli yang terlihat
        xs_ = x if x < 850 else 610 + ((x-610) % 240)
        matimg[y, x] = colmean[min(xs_, 849)]
ma = smooth_alpha(mmask.astype(bool), erode=1)
Image.fromarray(np.dstack([matimg, ma])[620:773, 600:1340], "RGBA").save(os.path.join(OUT, "mat.png"))
layout["mat"] = [round(600*K, 1), round(620*K, 1), round(740*K, 1), round(153*K, 1)]
print("mat", layout["mat"])

# --- latar: dinding dari latar bersih (pengguna) + meja kasir dari referensi.
#     Area meja yang ditempati sprite/kucing diisi halus (Laplace) + tepi meja disalin dari kolom bersih.
import scipy.sparse as sp, scipy.sparse.linalg as spl
rm = np.zeros((H, W), np.uint8)
for key in names:
    rm |= cv2.dilate(objs[key].astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31)))
cat = np.zeros((H, W), np.uint8)
poly = np.array([(185,330),(200,300),(285,285),(300,262),(330,262),(350,290),(430,262),(470,262),(490,300),(512,372),(545,400),(545,520),(540,548),(240,548),(238,500),(232,470),(200,440),(190,400),(185,350)], np.int32)
cv2.fillPoly(cat, [poly], 1)
cat[258:352, 508:596] = 1
rm |= cv2.dilate(cat, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (27, 27)))

def laplace_fill(im, mask, f=4):
    h, w = H//f, W//f
    s = cv2.resize(im, (w, h), interpolation=cv2.INTER_AREA).astype(np.float64)
    m = cv2.resize(mask, (w, h), interpolation=cv2.INTER_NEAREST) > 0
    m = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool)
    idx = -np.ones((h, w), int); ys, xs = np.where(m); idx[ys, xs] = np.arange(len(ys))
    n = len(ys); A = sp.lil_matrix((n, n)); B = np.zeros((n, 3))
    for i, (y, x) in enumerate(zip(ys, xs)):
        cnt = 0
        for dy, dx in ((1,0),(-1,0),(0,1),(0,-1)):
            yy, xx = y+dy, x+dx
            if 0 <= yy < h and 0 <= xx < w:
                cnt += 1
                if m[yy, xx]: A[i, idx[yy, xx]] = -1
                else: B[i] += s[yy, xx]
        A[i, i] = cnt
    A = A.tocsr(); out = s.copy()
    for c in range(3): out[ys, xs, c] = spl.spsolve(A, B[:, c])
    return cv2.resize(np.clip(out, 0, 255).astype(np.uint8), (W, H), interpolation=cv2.INTER_CUBIC)

bgc = cv2.resize(np.array(Image.open(BGSRC).convert("RGB")), (W, H), interpolation=cv2.INTER_CUBIC).astype(np.float32)
# kayu meja dari latar bersih (dipetakan ke area meja referensi), warna disamakan dengan kayu referensi
yy = np.arange(H, dtype=np.float32)
ysrc = np.clip(690.0 + (yy-596.0)*0.54, 660, 872).astype(np.float32)
xs_ = np.arange(W, dtype=np.float32)
xs_ = np.where(xs_ < 160, 160 + (160-xs_), xs_); xs_ = np.where(xs_ > 1540, 1540 - (xs_-1540), xs_)   # hindari tanaman di tepi
mapx = np.tile(np.abs(xs_), (H, 1)); mapy = np.tile(ysrc[:, None], (1, W))
wood = cv2.remap(bgc, mapx, mapy, cv2.INTER_LINEAR)
ok = (cv2.dilate(rm, np.ones((41, 41), np.uint8)) == 0)
ok[:600] = False; ok[870:] = False; ok[:, :110] = False; ok[:, 1610:] = False
gain = clean[ok].astype(np.float32).mean(axis=0) / np.maximum(wood[ok].mean(axis=0), 1.0)
wood = np.clip(wood*gain, 0, 255)                                   # samakan warna kayu dengan referensi
strip = clean[:, 597:606].astype(np.float32).mean(axis=1)                # tepi atas meja dari kolom bersih
stripimg = np.repeat(strip[:, None, :], W, axis=1)
ws = (np.clip((yy-488)/14.0, 0, 1) * np.clip((614-yy)/14.0, 0, 1))[:, None, None]   # 1 di pita tepi meja, 0 di bawahnya
fill = stripimg*ws + wood*(1-ws)
soft = cv2.GaussianBlur(rm.astype(np.float32), (0, 0), 2.0)[..., None]
refbg = np.clip(fill*soft + clean.astype(np.float32)*(1-soft), 0, 255)

SEAM = 538                                   # tepi atas meja pada referensi ~ y=540
wseam = np.clip((yy-(SEAM-6))/12.0, 0, 1)[:, None, None]   # 0 = latar bersih, 1 = referensi
final = np.clip(bgc*(1-wseam) + refbg*wseam, 0, 255).astype(np.uint8)
Image.fromarray(final).save(os.path.join(OUT, "bg.png"))
Image.fromarray(final).crop((0, 542, W, H)).save(os.path.join(OUT, "counter_front.png"))
json.dump(layout, open(os.path.join(OUT, "ref_layout.json"), "w"), indent=1)

# --- varian tombol (hover / ditekan / nonaktif) + bagian depan meja kasir
def variant(path, kind):
    im = Image.open(path).convert("RGBA"); a = np.array(im).astype(np.float32)
    rgb = a[..., :3]
    if kind == "hover":
        rgb = np.clip(rgb*1.07 + 8, 0, 255)
    elif kind == "press":
        rgb = np.clip(rgb*0.86, 0, 255)
    elif kind == "off":
        gray = rgb.mean(axis=2, keepdims=True)
        rgb = np.clip(rgb*0.35 + gray*0.65 + 28, 0, 255)
    a[..., :3] = rgb
    return Image.fromarray(a.astype(np.uint8), "RGBA")
for n in ("btn_serve", "btn_reset", "btn_quit"):
    pth = os.path.join(OUT, n + ".png")
    for kind in ("hover", "press", "off"):
        variant(pth, kind).save(os.path.join(OUT, "%s_%s.png" % (n, kind)))
