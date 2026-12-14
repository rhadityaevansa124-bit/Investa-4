extends Control
## Layar Pemilihan Shift / Tingkat Kesulitan - tampilan sama persis dengan gambar referensi, kini beranimasi.
##
## Gambar referensi dipotong menjadi layer oleh tools/slice_shift_layers.py (assets/ui/shift/):
##   backdrop.png  latar kafe tanpa kartu | card_*.png kartu | cat_*.png kucing | badge_*.png badge kesulitan
## Tombol Pilih & Kembali tetap sprite yang bisa diklik (tools/slice_shift_select.py).
## Teks kartu ada di gambar; bila data di GameState.SHIFTS diubah, jalankan ulang kedua tool dengan
## gambar referensi yang baru (slice_shift_select.py dulu, lalu slice_shift_layers.py).
##
## Animasi (semua parameter ada di bagian "Pengaturan animasi" di bawah):
##   1. Kartu muncul satu per satu (naik + membesar + fade, sedikit memantul).
##   2. Kucing bergerak idle (bernapas + bergoyang pelan, tumpuan di kaki).
##   3. Kartu sedikit membesar saat disorot/dipilih (hover), dan "pop" saat tombol Pilih ditekan.
##   4. Badge kesulitan berdenyut (pulse) ringan.

const UI := preload("res://scripts/ui_style.gd")
const ART := "res://assets/ui/shift/"

# Tata letak tombol (hasil tools/slice_shift_select.py, viewport 1280 x 696)
const BUTTONS := {
    "btn_pick_pagi": Rect2(123.5, 515.1, 274, 69),
    "btn_pick_siang": Rect2(506.7, 515.1, 273, 69),
    "btn_pick_sore": Rect2(893.7, 515.1, 273, 69),
    "btn_back": Rect2(510.5, 616.8, 260, 67),
}

# Tata letak layer (hasil tools/slice_shift_layers.py, koordinat layar 1280 x 696)
#   card = kotak gambar kartu (termasuk kilau) | body = badan kartu (area sorot mouse)
#   cat / badge = kotak gambar kucing / badge
const LAYERS := {
    "pagi": {
        "card": Rect2(64, 74, 377, 532),
        "body": Rect2(81, 178, 354, 423),
        "cat": Rect2(151, 148, 180, 152),
        "badge": Rect2(188, 346, 144, 49),
    },
    "siang": {
        "card": Rect2(454, 173, 374, 433),
        "body": Rect2(459, 178, 363, 423),
        "cat": Rect2(541, 162, 185, 138),
        "badge": Rect2(558, 346, 164, 49),
    },
    "sore": {
        "card": Rect2(841, 74, 366, 532),
        "body": Rect2(846, 178, 355, 423),
        "cat": Rect2(912, 150, 197, 150),
        "badge": Rect2(955, 346, 141, 49),
    },
}

# ---------------------------------------------------------------- Pengaturan animasi
# 1. Kartu muncul satu per satu
const INTRO_DELAY := 0.25          # detik sebelum kartu pertama muncul
const INTRO_STAGGER := 0.18        # jeda antar kartu
const INTRO_TIME := 0.45           # lama animasi satu kartu
const INTRO_RISE := 40.0           # kartu naik dari bawah sejauh ini (px)
const INTRO_START_SCALE := 0.86    # ukuran awal kartu
# 2. Kucing idle
const CAT_BREATH_PERIOD := 2.8     # detik per tarikan napas
const CAT_BREATH_Y := 0.035        # kucing memanjang ke atas (3,5%)
const CAT_BREATH_X := 0.012        # dan menyempit sedikit (1,2%)
const CAT_SWAY_PERIOD := 4.6       # detik per goyangan kiri-kanan
const CAT_SWAY := 0.032            # sudut goyang (radian, ~1,8 derajat)
const CAT_HOVER_BOOST := 1.7       # gerak kucing lebih semangat saat kartunya disorot
# 3. Kartu dipilih
const HOVER_SCALE := 1.045         # kartu membesar sedikit
const HOVER_LIFT := 6.0            # sekaligus terangkat (px)
const HOVER_TIME := 0.14           # lama transisi hover
const PRESS_BOOST := 1.03          # tambahan "pop" saat Pilih ditekan
# 4. Badge kesulitan pulse
const BADGE_PULSE_PERIOD := 1.7    # detik per denyut
const BADGE_PULSE := 0.065         # membesar 6,5% pada puncak denyut
const BADGE_GLOW := 0.06           # sedikit lebih terang pada puncak denyut


## Data satu kartu shift.
class ShiftCard extends RefCounted:
    var id: String
    var root: Control          # induk semua layer kartu (diskalakan saat hover/intro)
    var cat: Sprite2D
    var badge: Sprite2D
    var base_pos: Vector2
    var body_local: Rect2      # area sorot, dalam koordinat lokal root
    var intro := 0.0           # 0 -> 1 (bisa melewati 1 sedikit karena efek pantul)
    var hover := 0.0           # 0 -> 1, dihaluskan
    var press := 0.0           # 0 -> 1 saat Pilih ditekan
    var idle_from := 0.0       # detik mulai kucing/badge bergerak
    var phase := 0.0           # beda fase antar kartu agar tidak serempak
    var can_pick := false      # baru bisa dipilih setelah muncul
    var locked := false        # belum terbuka (butuh bintang di shift sebelumnya)


var _cards: Array[ShiftCard] = []
var _time := 0.0
var _locked := false


func _ready() -> void:
    var bg := TextureRect.new()
    bg.texture = load(ART + "backdrop.png")
    bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    bg.stretch_mode = TextureRect.STRETCH_SCALE
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.modulate = GameState.location_info()["tint"]
    _build_location_picker()

    var ids: Array = GameState.SHIFT_ORDER
    for i in ids.size():
        _cards.append(_build_card(ids[i], i))
    _button("btn_back", _on_back, self, Vector2.ZERO)

    # animasi masuk layar
    modulate.a = 0.0
    create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


func _build_card(sid: String, index: int) -> ShiftCard:
    var L: Dictionary = LAYERS[sid]
    var card_rect: Rect2 = L["card"]
    var body: Rect2 = L["body"]
    var origin := card_rect.position

    var c := ShiftCard.new()
    c.id = sid
    c.base_pos = origin
    c.body_local = Rect2(body.position - origin, body.size)
    c.phase = index * 1.9

    var root := Control.new()
    root.position = origin
    root.size = card_rect.size
    root.pivot_offset = body.get_center() - origin  # membesar dari tengah badan kartu
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.modulate.a = 0.0
    add_child(root)
    c.root = root

    # kartu (kosong: tanpa kucing & badge)
    var tex := TextureRect.new()
    tex.texture = load(ART + "card_" + sid + ".png")
    tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tex.stretch_mode = TextureRect.STRETCH_SCALE
    tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tex.size = card_rect.size
    root.add_child(tex)

    # badge kesulitan: berdenyut dari tengahnya
    var badge_rect: Rect2 = L["badge"]
    var badge := Sprite2D.new()
    badge.texture = load(ART + "badge_" + sid + ".png")
    badge.position = badge_rect.get_center() - origin
    root.add_child(badge)
    c.badge = badge

    # kucing: titik tumpu = tengah-bawah (kaki), jadi napas/goyang tidak melepas kaki dari kartu
    var cat_rect: Rect2 = L["cat"]
    var cat := Sprite2D.new()
    cat.texture = load(ART + "cat_" + sid + ".png")
    var cat_size: Vector2 = cat.texture.get_size()
    cat.centered = false
    cat.offset = Vector2(-cat_size.x / 2.0, -cat_size.y)
    cat.position = Vector2(cat_rect.position.x + cat_size.x / 2.0, cat_rect.position.y + cat_size.y) - origin
    root.add_child(cat)
    c.cat = cat

    # tombol Pilih
    var b := _button("btn_pick_" + sid, _on_pick_pressed.bind(sid), root, origin)
    b.tooltip_text = "%s - %s" % [GameState.SHIFTS[sid]["name"], GameState.SHIFTS[sid]["level"]]

    # shift terkunci: kartu diredupkan + keterangan syarat membukanya
    if not GameState.is_unlocked(sid):
        c.locked = true
        root.modulate = Color(0.55, 0.55, 0.6, 0.0)
        var tag := PanelContainer.new()
        tag.add_theme_stylebox_override("panel", UI.box(Color("fff4df"), UI.BROWN, 18, 3, 8))
        tag.position = body.get_center() - origin + Vector2(-140, -70)
        tag.size = Vector2(280, 150)
        tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var tl := UI.fancy_label("TERKUNCI\n" + GameState.unlock_hint(sid), 17, UI.BROWN)
        tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        tag.add_child(tl)
        root.add_child(tag)
        tag.modulate = Color(1.8, 1.8, 1.7)   # menetralkan redup agar label tetap terang

    # jadwal kemunculan: satu per satu
    var delay := INTRO_DELAY + index * INTRO_STAGGER
    c.idle_from = delay + INTRO_TIME * 0.7
    var t := create_tween()
    t.tween_interval(delay)
    t.tween_method(func(v: float): c.intro = v, 0.0, 1.0, INTRO_TIME) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_callback(func(): c.can_pick = true)
    return c


func _process(delta: float) -> void:
    _time += delta
    for c in _cards:
        # --- sorotan / dipilih ---
        var over := false
        if c.can_pick and not _locked and not c.locked:
            over = c.body_local.has_point(c.root.get_local_mouse_position())
        c.hover = move_toward(c.hover, 1.0 if over else 0.0, delta / HOVER_TIME)
        var hs := smoothstep(0.0, 1.0, c.hover)

        # --- transform kartu: muncul (intro) x sorot x tekan ---
        var s := lerpf(INTRO_START_SCALE, 1.0, c.intro) \
            * lerpf(1.0, HOVER_SCALE, hs) * lerpf(1.0, PRESS_BOOST, c.press)
        c.root.scale = Vector2(s, s)
        c.root.position = c.base_pos + Vector2(0.0, (1.0 - c.intro) * INTRO_RISE - hs * HOVER_LIFT)
        c.root.modulate.a = clampf(c.intro * 1.6, 0.0, 1.0)
        c.root.z_index = 1 if (c.hover > 0.01 or c.press > 0.0) else 0

        # --- kucing idle: bernapas + bergoyang pelan, makin semangat saat kartu disorot ---
        var k := clampf((_time - c.idle_from) / 0.8, 0.0, 1.0)  # masuk perlahan setelah kartu muncul
        var amp := k * lerpf(1.0, CAT_HOVER_BOOST, hs)
        var breath := 0.5 + 0.5 * sin(TAU * _time / CAT_BREATH_PERIOD + c.phase)
        c.cat.scale = Vector2(1.0 - CAT_BREATH_X * breath * amp, 1.0 + CAT_BREATH_Y * breath * amp)
        c.cat.skew = CAT_SWAY * sin(TAU * _time / CAT_SWAY_PERIOD + c.phase * 1.3) * amp

        # --- badge kesulitan: pulse ringan (hanya ikut besar/terang, tidak berpindah) ---
        var pulse := 0.5 - 0.5 * cos(TAU * _time / BADGE_PULSE_PERIOD + c.phase)
        c.badge.scale = Vector2.ONE * (1.0 + BADGE_PULSE * pulse * k)
        var glow := 1.0 + BADGE_GLOW * pulse * k
        c.badge.modulate = Color(glow, glow, glow, 1.0)


func _button(art: String, cb: Callable, parent: Node, origin: Vector2) -> TextureButton:
    var rect: Rect2 = BUTTONS[art]
    var b := TextureButton.new()
    b.texture_normal = load(ART + art + ".png")
    b.ignore_texture_size = true
    b.stretch_mode = TextureButton.STRETCH_SCALE
    b.position = rect.position - origin
    b.size = rect.size
    b.custom_minimum_size = rect.size
    b.pivot_offset = rect.size / 2.0
    b.focus_mode = Control.FOCUS_NONE
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    parent.add_child(b)
    b.pressed.connect(cb)
    b.mouse_entered.connect(func():
        var t := b.create_tween().set_parallel(true)
        t.tween_property(b, "scale", Vector2(1.05, 1.05), 0.1)
        t.tween_property(b, "modulate", Color(1.07, 1.07, 1.07), 0.1))
    b.mouse_exited.connect(func():
        var t := b.create_tween().set_parallel(true)
        t.tween_property(b, "scale", Vector2.ONE, 0.1)
        t.tween_property(b, "modulate", Color.WHITE, 0.1))
    b.button_down.connect(func(): b.modulate = Color(0.88, 0.88, 0.88))
    b.button_up.connect(func(): b.modulate = Color(1.07, 1.07, 1.07))
    return b


func _on_pick_pressed(sid: String) -> void:
    if _locked:
        return
    for c in _cards:
        if c.id != sid:
            continue
        if not c.can_pick:
            return
        if c.locked:
            Audio.meow("sad")
            var shake := create_tween()
            for dx in [10.0, -10.0, 6.0, 0.0]:
                shake.tween_property(c.root, "position:x", c.base_pos.x + dx, 0.05)
            return
        _locked = true
        # kartu "pop" sebentar, lalu mulai shift
        var t := create_tween()
        t.tween_method(func(v: float): c.press = v, 0.0, 1.0, 0.12) \
            .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        await t.finished
        _pick(sid)
        return


## Pemilih lokasi di pojok kanan atas: "<  Teras Kafe  >" (panah hanya aktif ke lokasi yang terbuka).
func _build_location_picker() -> void:
    var box := HBoxContainer.new()
    box.position = Vector2(18, 14)
    box.add_theme_constant_override("separation", 6)
    add_child(box)
    var loc := GameState.current_location
    var prev := Button.new()
    prev.text = "  <  "
    prev.disabled = loc <= 0
    prev.pressed.connect(_change_location.bind(-1))
    box.add_child(prev)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", UI.box(Color("fff4df"), Color("b98e5e"), 14, 3, 8))
    var l := UI.fancy_label("%s  (%d/%d)" % [GameState.location_info()["name"], loc + 1, GameState.LOCATIONS.size()], 22, Color("7a3f1d"))
    l.custom_minimum_size = Vector2(260, 40)
    panel.add_child(l)
    box.add_child(panel)
    var nxt := Button.new()
    nxt.text = "  >  "
    nxt.disabled = loc >= GameState.unlocked_location
    nxt.tooltip_text = "" if not nxt.disabled else "Raih %d bintang di Shift Sore untuk membuka lokasi berikutnya" % GameState.UNLOCK_STARS
    nxt.pressed.connect(_change_location.bind(1))
    box.add_child(nxt)
    # rata kanan atas, supaya tidak menutupi logo/judul di kiri
    box.position = Vector2(1280.0 - 18.0 - box.get_combined_minimum_size().x, 14)


func _change_location(step: int) -> void:
    GameState.current_location = clampi(GameState.current_location + step, 0, GameState.unlocked_location)
    GameState.save_game()
    GameState.go_to("res://scenes/shift_select.tscn")


func _pick(id: String) -> void:
    GameState.start_shift(id)
    GameState.go_to("res://scenes/game.tscn")


func _on_back() -> void:
    GameState.go_to("res://scenes/main_menu.tscn")
