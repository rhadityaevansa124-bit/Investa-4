# Cat Cafe Baker (Godot 4.3+)

Game edukasi matematika: layani kucing di kafe sambil berhitung.

## Cara membuka
1. Buka Godot 4.3 atau lebih baru -> Import -> pilih `project.godot`.
2. Tunggu proses import aset selesai, lalu tekan F5 (Run).

## Alur layar
Menu Utama -> Pilih Shift -> Game (melayani kucing) -> Ringkasan Shift -> (Toko Kafe / Shift berikutnya / Menu)

## Struktur
- `scenes/` : main_menu, shift_select, game, summary, shop
- `scripts/game_state.gd` : autoload (koin, reputasi, shift, simpan data, transisi fade)
- `scripts/ui_style.gd` : helper gaya UI
- `assets/ui/title_screen.png` : gambar Menu Utama (tombol tergambar, ditimpa hotspot transparan)
- `assets/ui/title_bg.png` : latar layar lain (dipotong dari ilustrasi kafe)
- `assets/cats/` : 6 sprite kucing (senang/cemberut: orange, white, calico)
- `assets/food/` : ikan (fish), macaron, cupcake, kue (cake), piring (plate)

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

## Status
- Selesai: Menu Utama (Start, Settings, Credits, Exit), Pilih Shift, Ringkasan Shift, siklus pelayanan lengkap (animasi + drag-and-drop + Sajikan!).
- Placeholder: Toko Kafe.
- `assets/ui/ref/` : aset layar game yang dipotong langsung dari gambar referensi (latar bersih, papan pesanan, gelembung kesabaran, nampan, rak, tombol). Dibuat oleh `tools/slice_reference.py <gambar_referensi.png>` (Python + OpenCV + Pillow); teks dinamis digambar oleh game.
- `assets/ui/game_bg.png` : tidak lagi dipakai layar game (masih ada sebagai cadangan).

Data simpan (koin, bintang) ada di `user://save.cfg`.
