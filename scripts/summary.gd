extends Control
## Layar Tutup Shift ("Shift Selesai!") - dibuat sama persis dengan gambar referensi.
## Latar + panel + judul + tombol berasal dari gambar referensi (assets/ui/summary/, dipotong oleh
## tools/slice_summary.py). Yang dinamis digambar ulang di atasnya: subjudul, bintang, angka statistik,
## total koin. Kucing: Shift Pagi + senang memakai kucing dari gambar referensi (menyatu di latar),
## selain itu latar tanpa kucing + sprite proyek. Semua koordinat dalam viewport 1280 x 696.

const UI := preload("res://scripts/ui_style.gd")
const ART := "res://assets/ui/summary/"

const TEXT_DARK := Color("7a3f1d")
const SUB_BROWN := Color("8a6a4d")
const CAT_BY_SHIFT := {"pagi": "orange", "siang": "white", "sore": "calico"}

# Tata letak (hasil tools/slice_summary.py)
const STAR_ON_SIZE := Vector2(85, 89)
const STAR_OFF_SIZE := Vector2(90, 89)
const STAR_CENTERS := [Vector2(737.2, 254.0), Vector2(823.8, 254.0), Vector2(913.1, 254.0)]
const BTN_SHOP := Rect2(443.0, 487.0, 350, 79)
const BTN_NEXT := Rect2(800.8, 487.0, 386, 79)
const BTN_MENU := Rect2(660.0, 574.2, 310, 71)
const SUBTITLE_CENTER := Vector2(826.5, 199.2)
const NUM_CENTERS := [Vector2(563.5, 363.0), Vector2(822.7, 363.0), Vector2(1075.1, 363.0)]
const TOTAL_NUM_LEFT := Vector2(879.0, 454.0)


func _ready() -> void:
    var served := GameState.shift_served
    var target := maxi(GameState.shift_target, 1)
    var info: Dictionary = GameState.SHIFTS[GameState.current_shift]
    var happy := served * 2 >= target

    # --- latar + panel (gambar referensi tanpa bagian dinamis) ---
    var baked_cat: bool = GameState.current_shift == "pagi" and happy
    var bg := _tex(ART + ("base_cat.png" if baked_cat else "base.png"), Rect2(0, 0, 1280, 696))
    add_child(bg)

    var content := Control.new()
    content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(content)
    content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    if not baked_cat:
        _build_cat(content, happy)

    # --- subjudul ---
    var perfect := GameState.shift_perfect
    var rating := GameState.shift_rating
    var note := "Kerja bagus!"
    if rating >= 3:
        note = "Sempurna! Hitunganmu hebat."
    elif served == 0:
        note = "Tidak apa-apa, coba lagi ya!"
    elif served >= target:
        note = "Semua kucing terlayani!"
    if GameState.just_unlocked_location >= 0:
        note = "Lokasi baru: %s!" % GameState.location_info(GameState.just_unlocked_location)["name"]
    if GameState.just_completed:
        note = "Semua kafe sudah dikuasai!"
    _centered(content, "%s  •  %s" % [info["name"], note], 26, SUB_BROWN, SUBTITLE_CENTER, Vector2(560, 40))

    # --- bintang rating ---
    for i in range(3):
        var on: bool = i < rating
        var sz: Vector2 = STAR_ON_SIZE if on else STAR_OFF_SIZE
        var st := _tex(ART + ("star_on.png" if on else "star_off.png"), Rect2(STAR_CENTERS[i] - sz / 2.0, sz))
        st.pivot_offset = sz / 2.0
        st.scale = Vector2.ZERO
        content.add_child(st)
        var pop := create_tween()
        pop.tween_interval(0.45 + 0.22 * float(i))
        pop.tween_property(st, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

    # --- akurasi (kiri bintang) & topik yang perlu dilatih (kanan bintang) ---
    var acc := int(round(100.0 * float(perfect) / float(target)))
    _centered(content, "Akurasi", 18, SUB_BROWN, Vector2(570, 232), Vector2(200, 26))
    _centered(content, "%d%%" % acc, 40, TEXT_DARK, Vector2(570, 268), Vector2(200, 50))
    var weak := GameState.weakest_topic_this_shift()
    var tip := "Pertahankan!"
    var tip_title := "Latihan"
    if weak != "":
        tip = GameState.TOPIC_NAME[weak]
        tip_title = "Perlu latihan"
    _centered(content, tip_title, 18, SUB_BROWN, Vector2(1062, 232), Vector2(190, 26))
    _centered(content, tip, 24, TEXT_DARK, Vector2(1062, 266), Vector2(190, 40))

    # --- angka statistik (naik perlahan dari 0) ---
    var l1 := _centered(content, "0", 44, TEXT_DARK, NUM_CENTERS[0], Vector2(220, 60))
    var l2 := _centered(content, "0", 44, TEXT_DARK, NUM_CENTERS[1], Vector2(220, 60))
    var l3 := _centered(content, "0", 44, TEXT_DARK, NUM_CENTERS[2], Vector2(220, 60))
    _count(l1, served, "%d / " + str(target), 0.3)
    _count(l2, GameState.shift_coins, "+%d", 0.45)
    _count(l3, GameState.shift_stars, "+%d", 0.6)

    # --- total koin ---
    var total := UI.fancy_label(str(GameState.coins), 27, TEXT_DARK)
    total.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    total.position = TOTAL_NUM_LEFT - Vector2(0, 20)
    total.size = Vector2(120, 40)
    total.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.add_child(total)

    # --- tombol (sprite dari gambar referensi, ada efek hover / tekan) ---
    var idx: int = GameState.SHIFT_ORDER.find(GameState.current_shift)
    var next_id: String = GameState.SHIFT_ORDER[(idx + 1) % GameState.SHIFT_ORDER.size()]
    var next_name: String = GameState.SHIFTS[next_id]["name"]
    var next_loc := GameState.current_location
    if idx == GameState.SHIFT_ORDER.size() - 1:
        # Shift terakhir selesai -> pindah ke lokasi berikutnya bila sudah terbuka, selain itu ulangi.
        if GameState.current_location < GameState.unlocked_location:
            next_loc = GameState.current_location + 1
            next_name = "%s di %s" % [next_name, GameState.location_info(next_loc)["name"]]
        else:
            next_id = GameState.current_shift
            next_name = "%s (raih %d bintang untuk membuka lokasi baru)" % [GameState.SHIFTS[next_id]["name"], GameState.UNLOCK_STARS]
    _button(content, "btn_shop", BTN_SHOP, _on_shop)
    var nb := _button(content, "btn_next", BTN_NEXT, _on_next.bind(next_id, next_loc))
    if GameState.just_completed:
        nb.tooltip_text = "Lanjut ke ending"
    elif next_loc != GameState.current_location or next_id == GameState.current_shift:
        nb.tooltip_text = "Berikutnya: %s" % next_name
    elif GameState.is_unlocked(next_id):
        nb.tooltip_text = "Berikutnya: %s" % next_name
    else:
        nb.tooltip_text = "%s masih terkunci (%s). Tombol ini mengulang shift ini." % [next_name, GameState.unlock_hint(next_id)]
    _button(content, "btn_menu", BTN_MENU, _on_menu)

    # --- animasi masuk ---
    content.modulate.a = 0.0
    create_tween().tween_property(content, "modulate:a", 1.0, 0.3)

    # --- suara: kucing menyapa, koin gemerincing saat hadiah dihitung ---
    await get_tree().create_timer(0.3).timeout
    Audio.meow("happy" if happy else "sad")
    if GameState.shift_coins > 0:
        await get_tree().create_timer(0.2).timeout
        Audio.sfx("coins", 0.0, -3.0)


func _tex(path: String, rect: Rect2) -> TextureRect:
    var tr := TextureRect.new()
    tr.texture = load(path)
    tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tr.stretch_mode = TextureRect.STRETCH_SCALE
    tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tr.position = rect.position
    tr.size = rect.size
    return tr


func _centered(parent: Control, text: String, font_size: int, color: Color, center: Vector2, sz: Vector2) -> Label:
    var l := UI.fancy_label(text, font_size, color)
    l.position = center - sz / 2.0
    l.size = sz
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(l)
    return l


## Kucing sprite proyek (shift siang/sore, atau kucing cemberut) di posisi kucing pada gambar referensi.
func _build_cat(parent: Control, happy: bool) -> void:
    var kind: String = CAT_BY_SHIFT.get(GameState.current_shift, "orange")
    var rect := Rect2(46, 226, 300, 320)
    var cat := _tex("res://assets/cats/cat_%s_%s.png" % [kind, "happy" if happy else "angry"], rect)
    cat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    cat.pivot_offset = Vector2(rect.size.x / 2.0, rect.size.y)
    parent.add_child(cat)
    var base_y := cat.position.y
    var hop := create_tween().set_loops()
    hop.tween_property(cat, "position:y", base_y - 9.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    hop.tween_property(cat, "position:y", base_y, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _button(parent: Control, art: String, rect: Rect2, cb: Callable) -> TextureButton:
    var b := TextureButton.new()
    b.texture_normal = load(ART + art + ".png")
    b.ignore_texture_size = true
    b.stretch_mode = TextureButton.STRETCH_SCALE
    b.position = rect.position
    b.size = rect.size
    b.custom_minimum_size = rect.size
    b.pivot_offset = rect.size / 2.0
    b.focus_mode = Control.FOCUS_NONE
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    parent.add_child(b)
    b.pressed.connect(cb)
    b.mouse_entered.connect(func():
        var t := b.create_tween().set_parallel(true)
        t.tween_property(b, "scale", Vector2(1.04, 1.04), 0.1)
        t.tween_property(b, "modulate", Color(1.07, 1.07, 1.07), 0.1))
    b.mouse_exited.connect(func():
        var t := b.create_tween().set_parallel(true)
        t.tween_property(b, "scale", Vector2.ONE, 0.1)
        t.tween_property(b, "modulate", Color.WHITE, 0.1))
    b.button_down.connect(func(): b.modulate = Color(0.88, 0.88, 0.88))
    b.button_up.connect(func(): b.modulate = Color(1.07, 1.07, 1.07))
    return b


## Angka naik perlahan dari 0 sampai nilai akhir. fmt berisi satu "%d" (mis. "+%d" atau "%d / 5").
func _count(label: Label, to: int, fmt: String, delay: float) -> void:
    label.text = fmt % 0
    var t := create_tween()
    t.tween_interval(delay)
    t.tween_method(_set_count.bind(label, fmt), 0.0, float(to), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_count(v: float, label: Label, fmt: String) -> void:
    label.text = fmt % int(round(v))


func _on_shop() -> void:
    GameState.go_to("res://scenes/shop.tscn")


func _on_next(next_id: String, next_loc: int) -> void:
    if GameState.just_completed:
        GameState.just_completed = false
        GameState.go_to("res://scenes/ending.tscn")
        return
    GameState.current_location = next_loc
    if not GameState.is_unlocked(next_id):
        next_id = GameState.current_shift   # belum terbuka -> ulangi shift ini
    GameState.start_shift(next_id)
    GameState.go_to("res://scenes/game.tscn")


func _on_menu() -> void:
    GameState.go_to("res://scenes/main_menu.tscn")
