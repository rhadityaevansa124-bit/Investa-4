# Cat Cafe Baker (Godot 4.3+)

Game edukasi matematika: layani kucing di kafe sambil berhitung.

## Cara membuka
1. Buka Godot 4.3 atau lebih baru -> Import -> pilih `project.godot`.
2. Tunggu proses import aset selesai, lalu tekan F5 (Run).

## Alur layar
Menu Utama -> Pilih Shift (tampilan sama persis dengan gambar referensi) -> Game (melayani kucing) -> Ringkasan Shift -> (Toko Kafe / Shift berikutnya / Menu)

## Struktur
- `scenes/` : main_menu, shift_select, game, summary, shop
- `scripts/game_state.gd` : autoload (koin, reputasi, shift, simpan data, transisi fade)
- `scripts/ui_style.gd` : helper gaya UI
- `assets/ui/title_screen.png` : gambar Menu Utama (tombol tergambar, ditimpa hotspot transparan)
- `assets/ui/title_bg.png` : latar layar lain (dipotong dari ilustrasi kafe)
- `assets/ui/shift/` : aset layar Pilih Shift, dipotong dari gambar referensi (`reference.png`) oleh `tools/slice_shift_select.py` (latar penuh `base.png` + tombol Pilih/Kembali), lalu dipisah menjadi layer oleh `tools/slice_shift_layers.py`: `backdrop.png` (latar tanpa kartu), `card_*.png`, `cat_*.png`, `badge_*.png`. Urutan bila gambar referensi diganti: `slice_shift_select.py` dulu, lalu `slice_shift_layers.py` (hasilnya berupa konstanta `LAYERS` yang ditempel ke `scripts/shift_select.gd`).
- `assets/ui/summary/` : aset layar Ringkasan Shift, dipotong dari gambar referensi (`reference.png`) oleh `tools/slice_summary.py` (latar+panel, bintang, tombol)
- `scripts/audio.gd` : autoload `Audio` (musik latar + efek suara)
- `assets/audio/` : `bgm_cozy.ogg` (lofi/akustik, loop), `meow_*.ogg`, `click.ogg`, `oven_in.ogg`, `coins.ogg`
- `tools/make_audio.py` : pembuat semua file audio secara prosedural (`python3 tools/make_audio.py`)
- `assets/cats/` : 6 sprite kucing (senang/cemberut: orange, white, calico)
- `assets/food/` : ikan (fish), macaron, cupcake, kue (cake), piring (plate)

## Animasi layar Pilih Shift (scripts/shift_select.gd)
- Kartu muncul satu per satu (naik + membesar + fade, sedikit memantul); kartu baru bisa dipilih setelah muncul.
- Kucing bergerak idle: bernapas dan bergoyang pelan dengan tumpuan di kaki (fase tiap kucing berbeda).
- Kartu sedikit membesar dan terangkat saat disorot; "pop" singkat saat tombol Pilih ditekan sebelum shift dimulai. Kucing pada kartu yang disorot bergerak lebih semangat.
- Badge kesulitan (Mudah/Menengah/Sulit) berdenyut ringan (sedikit membesar + lebih terang).
- Semua angka (waktu, jeda, besar skala, kekuatan gerak) ada di blok "Pengaturan animasi" di bagian atas `shift_select.gd`.

## Siklus pelayanan (scenes/game.tscn + scripts/game.gd)
1. **Pelanggan masuk**: banner shift -> kucing berjalan (melompat-lompat kecil) ke meja kasir -> gelembung pesanan
   pop-up + Patience Meter di atas kepala kucing -> teks pesanan "diketik" -> rak bahan & piring muncul.
2. **Meracik pesanan**: seret bahan dari Rak Bahan ke piring. Klik bahan di piring untuk mengambilnya lagi,
   atau tombol "Kosongkan piring".
3. **Sajikan!**
   - Benar: kucing senang (purr), memakan isi piring, koin + poin reputasi terbang ke bar atas, kucing pergi, pelanggan berikutnya.
   - Salah: kucing cemberut + bergetar, Patience Meter berkurang 15, pemain boleh memperbaiki isi piring.
   - Kesabaran habis: kucing pergi dengan kesal.

Jenis soal per shift (semuanya dijawab dengan menyusun piring):
- Pagi  : tambah/kurang 1-20 -> taruh hasil akhirnya di satu nampan.
- Siang : perkalian -> "p piring, tiap piring isi k" -> susun p piring masing-masing k.
- Sore  : pembagian rata (bagi ke n piring) dan pecahan (potongan kue 1/2, 1/3, 1/4 dari rak).

Waktu kesabaran otomatis menyesuaikan jumlah bahan yang harus diseret.

## Audio (musik & SFX)
Semua lewat autoload `Audio` (scripts/audio.gd); volume mengikuti slider Settings.
- **Musik latar**: lofi/akustik santai, diputar berulang sejak game dibuka. Otomatis lebih pelan di layar game.
- **Klik tombol**: otomatis untuk semua `Button` / `TextureButton` (beri `set_meta("no_click_sfx", true)` untuk mengecualikan).
- **Meong lembut**: kucing tiba di kasir (`soft`), pesanan benar & layar Ringkasan (`happy`), salah / kesabaran habis (`sad`).
- **Kue masuk oven**: saat bahan dijatuhkan ke piring/nampan.
- **Koin gemerincing**: saat pesanan selesai (hadiah terbang ke bar) dan saat hadiah dihitung di Ringkasan Shift.
Pemakaian di skrip lain: `Audio.sfx("coins")`, `Audio.meow("happy")`.

## Status
- Selesai: Menu Utama (Start, Settings, Credits, Exit), Pilih Shift, Ringkasan Shift (tampilan "Shift Selesai!" sama persis dengan gambar referensi; subjudul, bintang, angka, dan total koin digambar ulang secara dinamis di atas latar; Tutup Shift: kucing terlayani, koin & reputasi didapat, total koin, rating bintang, tombol Belanja Dekorasi / Lanjut Shift Berikutnya / Menu Utama), siklus pelayanan lengkap (animasi + drag-and-drop + Sajikan!).
- Placeholder: Toko Kafe.
- `assets/ui/ref/` : aset layar game. Latar bersih (`bg.png`, `counter_front.png`) berasal dari gambar latar buatan pengguna; sprite UI (papan pesanan, gelembung kesabaran, nampan, rak, tombol, chip, alas) dipotong dari gambar referensi oleh `tools/slice_reference.py <referensi.png> <latar_bersih.png>`.
- `assets/cats/` : 6 sprite kucing dipotong dari lembar sprite oleh `tools/slice_cats.py <lembar_kucing.png>`.
- `assets/ui/game_bg.png` : tidak lagi dipakai layar game (masih ada sebagai cadangan).

Data simpan (koin, bintang) ada di `user://save.cfg`.
