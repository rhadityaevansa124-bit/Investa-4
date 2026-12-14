extends RefCounted
## Isi panel "Cara Bermain" (dipakai otomatis sekali di shift pertama, dan dari Pengaturan).

const UI := preload("res://scripts/ui_style.gd")

const STEPS := [
    "Kucing datang dan memesan makanan. Baca pesanannya dengan teliti!",
    "Seret bahan dari rak ke piring sesuai hitungannya. Klik bahan di piring untuk mengambilnya lagi.",
    "Tekan Sajikan! Kalau salah, kucing cemberut dan kesabarannya berkurang. Tenang, kamu boleh memperbaikinya.",
    "Benar di percobaan pertama = bonus KOMBO! Pelanggan VIP memberi koin dua kali lipat.",
    "Belanja resep & dekorasi di Toko dengan koin. Resep dirakit bertingkat dari bawah ke atas, urutannya harus persis.",
]


static func fill(col: VBoxContainer) -> void:
    for i in range(STEPS.size()):
        var card := PanelContainer.new()
        card.add_theme_stylebox_override("panel", UI.box(Color("fffaf0"), UI.BROWN, 20, 3, 10))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 14)
        card.add_child(row)
        var badge := PanelContainer.new()
        badge.add_theme_stylebox_override("panel", UI.box(UI.ORANGE, UI.BROWN, 22, 3, 4))
        badge.custom_minimum_size = Vector2(44, 44)
        badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        badge.add_child(UI.label(str(i + 1), 26))
        row.add_child(badge)
        var t := UI.label(STEPS[i], 20)
        t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        t.custom_minimum_size = Vector2(520, 0)
        t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(t)
        col.add_child(card)
