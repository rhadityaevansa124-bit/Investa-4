#!/usr/bin/env python3
"""Membuat semua audio game secara prosedural (tanpa sampel luar) -> assets/audio/*.ogg
Pemakaian: python3 tools/make_audio.py   (butuh numpy, scipy, ffmpeg)
"""
import os, subprocess, tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def t_of(dur): return np.arange(int(SR * dur)) / SR
def env_ad(n, a, d):
    e = np.ones(n); na = max(1, int(a * SR)); e[:na] = np.linspace(0, 1, na)
    nd = max(1, int(d * SR)); e[-nd:] *= np.linspace(1, 0, nd) if nd <= n else 1
    return e
def lp(x, fc, order=2): b, a = butter(order, fc / (SR / 2), "low"); return lfilter(b, a, x)
def hp(x, fc, order=2): b, a = butter(order, fc / (SR / 2), "high"); return lfilter(b, a, x)
def bp(x, lo, hi, order=2): b, a = butter(order, [lo / (SR / 2), hi / (SR / 2)], "band"); return lfilter(b, a, x)
def mtof(m): return 440.0 * 2 ** ((m - 69) / 12)
def norm(x, peak=0.9): return x / (np.max(np.abs(x)) + 1e-9) * peak


def save(name, x, stereo=False, q=5):
    x = np.clip(x, -1, 1)
    pcm = (x * 32767).astype(np.int16)
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "a.wav"); wavfile.write(w, SR, pcm)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", str(q),
                        os.path.join(OUT, name + ".ogg")], check=True)
    print("ok", name, round(len(x) / SR, 2), "s")


# ---------------------------------------------------------------- SFX
def meow(dur=0.55, f0=520, rise=1.35, seed=0, soft=True):
    """Mengeong lembut: pitch naik lalu turun, bentuk formant 'miau'."""
    n = int(SR * dur); t = np.arange(n) / SR; u = t / dur
    contour = np.where(u < 0.35, 1 + (rise - 1) * np.sin(u / 0.35 * np.pi / 2), rise - (rise - 0.8) * (np.clip(u - 0.35, 0, None) / 0.65) ** 1.4)
    f = f0 * contour * (1 + 0.012 * np.sin(2 * np.pi * 6 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    src = sum(np.sin(k * ph) / k ** 1.3 for k in range(1, 14))
    # formant bergeser: 'mi' (sempit) -> 'a' (lebar) -> 'u'
    out = np.zeros(n)
    for lo, hi, w in [(300, 700, 1.0), (900, 1900, 0.8), (2200, 3200, 0.25)]:
        out += w * bp(src, lo, hi)
    morph = np.clip(np.sin(np.pi * u) ** 0.8, 0, 1)
    out = out * (0.6 + 0.4 * morph)
    e = np.sin(np.pi * np.clip(u, 0, 1)) ** 0.7 * np.where(u < 0.08, u / 0.08, 1.0)
    out = lp(out, 4200) * e
    return norm(out, 0.55)


def click():
    n = int(SR * 0.09); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * 880 * t) * np.exp(-t * 55) + 0.6 * np.sin(2 * np.pi * 1320 * t) * np.exp(-t * 70)
    x += 0.25 * lp(rng.standard_normal(n), 2500) * np.exp(-t * 120)
    return norm(x, 0.6)


def oven_in():
    """Nampan kue didorong ke oven: geser logam -> klunk pintu -> 'ting' kecil."""
    dur = 0.75; n = int(SR * dur); t = np.arange(n) / SR
    slide = bp(rng.standard_normal(n), 900, 3800) * np.clip(np.sin(np.pi * np.clip(t / 0.28, 0, 1)), 0, 1) * (t < 0.28) * 0.35
    thump = np.zeros(n); i0 = int(0.30 * SR); tt = np.arange(n - i0) / SR
    thump[i0:] = (np.sin(2 * np.pi * 110 * tt) * np.exp(-tt * 14) + 0.5 * np.sin(2 * np.pi * 220 * tt) * np.exp(-tt * 22)) * 0.9
    thump[i0:] += lp(rng.standard_normal(n - i0), 1200) * np.exp(-tt * 40) * 0.4
    ding = np.zeros(n); i1 = int(0.42 * SR); td = np.arange(n - i1) / SR
    ding[i1:] = (np.sin(2 * np.pi * 2093 * td) + 0.4 * np.sin(2 * np.pi * 3136 * td)) * np.exp(-td * 7) * 0.28
    return norm(slide + thump + ding, 0.7)


def coins():
    """Gemerincing koin: beberapa denting logam acak naik-turun."""
    dur = 1.1; n = int(SR * dur); out = np.zeros(n)
    hits = [(0.00, 2637), (0.07, 3136), (0.14, 2794), (0.23, 3520), (0.31, 3136), (0.42, 3951), (0.55, 3520), (0.70, 4186)]
    for t0, fr in hits:
        i = int(t0 * SR); m = n - i; tt = np.arange(m) / SR
        amp = 0.55 * np.exp(-t0 * 1.6)
        tone = (np.sin(2 * np.pi * fr * tt) + 0.55 * np.sin(2 * np.pi * fr * 1.5 * tt) + 0.3 * np.sin(2 * np.pi * fr * 2.76 * tt))
        out[i:] += amp * tone * np.exp(-tt * 14) * np.minimum(1, tt * 2000)
    out = hp(out, 900)
    return norm(out, 0.65)


# ---------------------------------------------------------------- Musik lofi
def pluck(f, dur, bright=0.6):
    """Gitar/kalimba akustik sederhana (Karplus-Strong halus)."""
    n = int(SR * dur); N = max(2, int(SR / f)); buf = rng.uniform(-1, 1, N) * 0.8
    buf = lp(buf, 6000); out = np.zeros(n); idx = 0
    for i in range(n):
        out[i] = buf[idx]; nxt = (idx + 1) % N
        buf[idx] = (buf[idx] + buf[nxt]) * 0.5 * (0.996 - 0.002 * (1 - bright)); idx = nxt
    return out


def epiano(f, dur):
    n = int(SR * dur); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 3) + 0.12 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t * 7)
    x *= np.exp(-t * 2.2) * np.minimum(1, t * 120) * np.minimum(1, (dur - t) * 25)
    return x * (1 + 0.04 * np.sin(2 * np.pi * 4.5 * t))


def lofi_music(bpm=72, bars=8):
    beat = 60 / bpm; step = beat / 2  # satu langkah = not 1/8
    total = bars * 4 * beat; n = int(SR * total) + SR * 2
    L = np.zeros(n); R = np.zeros(n)
    chords = [  # Fmaj7, Em7, Dm7, Cmaj7 (suasana hangat) -> tiap akor 2 bar
        ([53, 57, 60, 64], 41), ([52, 55, 59, 62], 40), ([50, 53, 57, 60], 38), ([48, 52, 55, 59], 36)]
    prog = [0, 1, 2, 3, 0, 1, 2, 3]

    def add(x, at, pan=0.0, gain=1.0):
        i = int(at * SR); m = min(len(x), n - i)
        if m <= 0: return
        L[i:i + m] += x[:m] * gain * (1 - max(0, pan)); R[i:i + m] += x[:m] * gain * (1 + min(0, pan))

    for b in range(bars):
        notes, bass = chords[prog[b % len(prog)] if bars > 4 else b % 4]
        t0 = b * 4 * beat
        # pad e-piano: akor ditahan (di-strum halus)
        for k, m in enumerate(notes):
            add(epiano(mtof(m), 4 * beat * 0.98), t0 + k * 0.025, pan=(-0.3 + 0.2 * k), gain=0.11)
        # bass lembut
        for bt in (0, 1.5, 2.5):
            add(np.sin(2 * np.pi * mtof(bass) * t_of(beat * 1.2)) * np.exp(-t_of(beat * 1.2) * 3) * 0.55, t0 + bt * beat, gain=0.34)
        # arpeggio gitar akustik (8an, swing ringan)
        pattern = [0, 2, 1, 3, 2, 1, 3, 2]
        for s_i, pi_ in enumerate(pattern):
            sw = 0.07 * step if s_i % 2 else 0.0
            m = notes[pi_] + 12
            add(pluck(mtof(m), beat * 1.4), t0 + s_i * step + sw, pan=0.25 if s_i % 2 else -0.25, gain=0.2)
        # melodi kalimba/pluck jarang (pentatonik C)
        mel = [(0.5, 79), (2.0, 76), (3.0, 72)] if b % 2 == 0 else [(1.0, 74), (2.5, 79), (3.5, 76)]
        if b % 4 != 3:
            for bt, m in mel:
                tt = t_of(beat * 1.8)
                bell = (np.sin(2 * np.pi * mtof(m) * tt) + 0.25 * np.sin(2 * np.pi * mtof(m) * 4 * tt)) * np.exp(-tt * 3.2)
                add(bell * 0.12, t0 + bt * beat, pan=0.4)
        # drum lofi: kick lembut, brush snare, hat tipis
        for bt, kind in [(0, "k"), (1, "s"), (2.5, "k"), (3, "s")]:
            at = t0 + bt * beat
            if kind == "k":
                tt = t_of(0.3); f = 50 + 70 * np.exp(-tt * 28)
                add(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 9) * 0.55, at, gain=0.7)
            else:
                tt = t_of(0.22); add(bp(rng.standard_normal(len(tt)), 1200, 6000) * np.exp(-tt * 22) * 0.35, at, gain=0.55)
        for h in range(8):
            tt = t_of(0.05); add(hp(rng.standard_normal(len(tt)), 6500) * np.exp(-tt * 70) * (0.5 if h % 2 else 0.8), t0 + h * beat * 0.5 + (0.04 * step if h % 2 else 0), pan=0.3, gain=0.07)
    # vinyl crackle halus
    crack = np.zeros(n); idx = rng.integers(0, n, int(total * 22)); crack[idx] = rng.uniform(-1, 1, len(idx)); crack = lp(crack, 7000)
    L += crack * 0.025; R += crack * 0.025
    hiss = lp(rng.standard_normal(n), 3000) * 0.004; L += hiss; R += hiss
    # lowpass 'hangat' + reverb sederhana
    L = lp(L, 7500); R = lp(R, 7500)
    def reverb(x):
        y = x.copy()
        for d, g in [(0.037, 0.35), (0.071, 0.28), (0.113, 0.2), (0.167, 0.14)]:
            k = int(d * SR); y[k:] += x[:-k] * g
        return lp(y, 5000)
    L = L + 0.45 * (reverb(L) - L); R = R + 0.45 * (reverb(R) - R)
    L = L[:int(total * SR)]; R = R[:int(total * SR)]
    # ujung loop: fade-in/out singkat supaya sambungan tidak 'klik' (musik diulang lewat kode)
    xf = int(0.35 * SR)
    L[:xf] *= np.linspace(0, 1, xf); R[:xf] *= np.linspace(0, 1, xf)
    L[-xf:] *= np.linspace(1, 0, xf); R[-xf:] *= np.linspace(1, 0, xf)
    st = np.stack([L, R], 1); st = st / (np.max(np.abs(st)) + 1e-9) * 0.8
    return st


if __name__ == "__main__":
    save("meow_soft", meow(0.55, 520, 1.35))
    save("meow_happy", meow(0.7, 600, 1.5))
    save("meow_sad", meow(0.5, 400, 1.1))
    save("click", click())
    save("oven_in", oven_in())
    save("coins", coins())
    st = lofi_music()
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "m.wav"); wavfile.write(w, SR, (np.clip(st, -1, 1) * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "4",
                        os.path.join(OUT, "bgm_cozy.ogg")], check=True)
    print("ok bgm_cozy", round(st.shape[0] / SR, 1), "s")
