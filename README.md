# Cat Cafe Baker (Godot 4.7+)

Game edukasi matematika: layani kucing di kafe sambil berhitung.

## Cara membuka
1. Buka Godot 4.7 atau lebih baru -> Import -> pilih `project.godot`.
2. Tunggu proses import aset selesai, lalu tekan F5 (Run).

## Alur layar
Menu Utama -> Pilih Shift (tampilan sama persis dengan gambar referensi) -> Game (melayani kucing) -> Ringkasan Shift -> (Toko Kafe / Shift berikutnya / Menu)

## Struktur
- `scenes/` : main_menu, shift_select, game, summary, shop
- `scripts/game_state.gd` : autoload (koin, reputasi, shift, resep & dekorasi, statistik & kesulitan adaptif, simpan data, transisi fade)
- `scripts/question_generator.gd` : pembuat soal (logika murni, teruji) | `shop_data.gd` : data resep & dekorasi | `layer_icon.gd`, `ingredient_icon.gd` : gambar bahan lewat kode | `tutorial.gd` : panel Cara Bermain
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

Jenis soal per shift (semuanya dijawab dengan menyusun piring; pembuatnya ada di `scripts/question_generator.gd`):
- Pagi  : tambah, kurang, dan "tambah lalu kurang" (mis. "pesan 8, tambah 5, 4 dimakan").
- Siang : perkalian ("p piring, tiap piring isi k") dan "dua kali lipat dari n".
- Sore  : pembagian rata, pecahan potongan kue (1/2, 1/3, 1/4, 2/3, 3/4), dan "setengah dari n".
- Resep : bila pemain sudah membeli resep, ~50% pesanan berupa makanan resep (lihat bawah).

Waktu kesabaran otomatis menyesuaikan jumlah bahan yang harus diseret.

## Belajar & kesulitan adaptif (game_state.gd)
- **Kesulitan adaptif per topik** (tambah, kurang, kali, bagi, pecahan, resep): level 0-2 dihitung dari 8 hasil terakhir.
  Mulai di level 0 (angka kecil); akurasi >= 60% naik ke 1, >= 85% ke 2; bila sering salah turun lagi.
- **Petunjuk salah bertahap**: salah pertama hanya memberi arah ("masih kurang"), salah kedua memberi selisih persis
  ("kurang 3 lagi" / "piring ke-2 isinya 2, harusnya 4"). Anak belajar menghitung, bukan menebak.
- **Rating bintang berdasarkan akurasi**: 3 bintang = semua kucing terlayani dan >= 80% benar di percobaan pertama;
  2 bintang = >= 50% benar pertama; 1 bintang = ada yang terlayani. Ringkasan menampilkan akurasi dan topik yang perlu dilatih.
- **Shift terkunci**: Siang butuh 2 bintang di Pagi, Sore butuh 2 bintang di Siang (`GameState.UNLOCK_STARS`).
- **Jeda** (tombol Esc) menghentikan permainan; **Berhenti** meminta konfirmasi.
- **Cara Bermain** tampil otomatis di shift pertama dan bisa dibuka lagi dari Pengaturan.
- **Mode Santai** (Pengaturan): tanpa batas waktu, koin x0,7.

## Bumbu permainan
- **Kombo**: benar di percobaan pertama berturut-turut memberi +2 koin per kombo (maks +10). Salah / kucing pergi memutus kombo.
- **Pelanggan VIP** (15%, kucing berwarna emas): koin 2x, tetapi kesabarannya habis lebih cepat dan lebih sering memesan resep.
- Salah sajikan mengurangi koin pesanan itu (-3 per salah, minimal 5 sebelum bonus).

## Toko Kafe: Resep & Dekorasi (scripts/shop.gd, shop_data.gd)
Koin dipakai membeli **resep** dan **dekorasi**. Sebagian butuh reputasi (bintang) minimal, jadi reputasi ikut berguna.
- **Resep** (Sandwich Telur 60, Burger Keju 120, Hot Dog 180, Pancake 240, Pizza Mini 320): makanan TIDAK langsung jadi.
  Pemain merakitnya bahan demi bahan; bahan **ditumpuk vertikal dari bawah ke atas** (tampak samping, `layer_icon.gd`)
  dan urutannya harus persis seperti resep. Jumlah tiap bahan diacak per pesanan, jadi harus membaca dan menghitung.
  Pesanan resep memberi bonus koin sesuai resep.
- **Dekorasi**: Bantal Empuk (kucing lebih sabar), Lampu Hangat (+3 koin/pelanggan), Tanaman Hias (+1 reputasi bila benar di percobaan pertama).
- **Menambah resep**: tambah entri di `RECIPES` pada `shop_data.gd` (total bahan maks 10 = kapasitas nampan). Bahan baru:
  `INGREDIENTS` + gambar ikon rak di `ingredient_icon.gd` dan tampak samping di `layer_icon.gd`. Tes `test_all.gd` memeriksa batas ini.
- Catatan: teks pada tombol "Belanja Dekorasi" di layar Ringkasan tergambar di `assets/ui/summary/btn_shop.png`; ganti gambarnya bila ingin "Toko".

## Tes otomatis
`godot --headless --path . res://tests/test_all.tscn` (kode keluar 0 bila semua lulus). Mencakup generator soal (ribuan sampel),
toko, rating, kunci shift, kesulitan adaptif, simpan/muat, tumpukan resep, petunjuk, koin/kombo/VIP/santai, dan semua layar.

## Repo
Folder hasil export web `investa/` (+-38 MB) sudah masuk `.gitignore`. Bila terlanjur ter-commit:
`git rm -r --cached investa && git commit -m "Hapus export web dari repo"`.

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
- Selesai: Toko Kafe (resep & dekorasi), perakitan resep bertumpuk, kombo, pelanggan VIP, mode santai, tutorial, kesulitan adaptif, kunci shift, tes otomatis.
- `assets/ui/ref/` : aset layar game. Latar bersih (`bg.png`, `counter_front.png`) berasal dari gambar latar buatan pengguna; sprite UI (papan pesanan, gelembung kesabaran, nampan, rak, tombol, chip, alas) dipotong dari gambar referensi oleh `tools/slice_reference.py <referensi.png> <latar_bersih.png>`.
- `assets/cats/` : 6 sprite kucing dipotong dari lembar sprite oleh `tools/slice_cats.py <lembar_kucing.png>`.
- `assets/ui/game_bg.png` : tidak lagi dipakai layar game (masih ada sebagai cadangan).

Data simpan (koin, bintang) ada di `user://save.cfg`.

## Lokasi (level berikutnya)
Setelah Shift Pagi -> Siang -> Sore selesai dengan >= 2 bintang di Shift Sore, lokasi baru terbuka:
Kafe Kota -> Teras Kafe -> Kafe Pantai -> Kafe Salju. Tiap lokasi punya latar sendiri (`assets/ui/locations/`, dulu dibuat oleh
`tools/make_location_bg.py`), jumlah kucing tetap 5 per shift, tetapi kesabaran kucing habis lebih cepat (shift: x1 / x1,15 / x1,3; lokasi: x1 / x1,1 / x1,2 / x1,3).
Ganti lokasi lewat pemilih di pojok kanan atas layar Pilih Shift: panah untuk pindah satu lokasi, atau klik pil di tengah untuk
membuka daftar semua lokasi. Lokasi yang dipilih berbingkai emas + centang; lokasi terkunci redup dan bergembok.
Gambar mini lokasi (`loc_*.png`) dipotong dari `assets/ui/shift/reference_menu.png` oleh `tools/slice_location_menu.py`;
gembok (`lock_big.png`) dipotong dari `reference_locked.png` oleh `tools/slice_lock.py`.
Data lokasi ada di `GameState.LOCATIONS`.

## Penjelasan "Begini Caranya!"
Saat kucing pergi karena kesabaran habis, atau setelah 3x salah sajikan untuk satu pelanggan, muncul panel bergambar
(`scripts/explain.gd`) yang menunjukkan cara menghitung pesanan itu: bahan diberi nomor satu per satu, isi tiap piring,
potongan kue yang diambil, atau urutan resep. Kesabaran berhenti selama panel terbuka. Ubah ambangnya lewat
`EXPLAIN_AFTER_MISTAKES` di `scripts/game.gd`.
