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

# Tampilan terkunci & pemilih lokasi (diukur dari assets/ui/shift/reference_locked.png)
const LOCKED_DIM := Color(0.56, 0.53, 0.55)   # redup kartu, kucing, badge, dan tombol
const LOCK_PANEL := Rect2(-147, 341, 294, 109)  # x relatif ke tengah kartu, y layar
const LOCK_ICON := Rect2(-27, 265, 69, 84)
const LOCK_SPARKS := [Vector3(-54, 316, 15), Vector3(81, 310, 14)]  # x, y, jari-jari
const PICKER_PILL := Rect2(954, 20, 282, 56)
const MENU_POS := Vector2(958, 82)           # daftar lokasi (reference_menu.png)
const MENU_ROW := Vector2(291, 54)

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
    var sparks: Array[Polygon2D] = []   # kilau di sekitar gembok


var _cards: Array[ShiftCard] = []
var _time := 0.0
var _locked := false
var _menu: Control = null    # daftar lokasi yang sedang terbuka (null = tertutup)
var _next_arrow: Button


func _ready() -> void:
    var bg := TextureRect.new()
    bg.texture = load(ART + "backdrop.png")
    bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    bg.stretch_mode = TextureRect.STRETCH_SCALE
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.modulate = GameState.location_info()["tint"]

    var ids: Array = GameState.SHIFT_ORDER
    for i in ids.size():
        _cards.append(_build_card(ids[i], i))
    _button("btn_back", _on_back, self, Vector2.ZERO)
    _build_location_picker()   # terakhir, supaya daftar lokasi tampil di atas kartu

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

    # shift terkunci: semua layer kartu diredupkan, lalu gembok + keterangan di atasnya
    if not GameState.is_unlocked(sid):
        c.locked = true
        # self_modulate: tidak tertimpa animasi badge (modulate) maupun hover tombol
        for n in [tex, badge, cat, b]:
            n.self_modulate = LOCKED_DIM
        b.mouse_default_cursor_shape = Control.CURSOR_ARROW
        _add_lock_overlay(c, Vector2(body.get_center().x, 0) - origin)

    # jadwal kemunculan: satu per satu
    var delay := INTRO_DELAY + index * INTRO_STAGGER
    c.idle_from = delay + INTRO_TIME * 0.7
    var t := create_tween()
    t.tween_interval(delay)
    t.tween_method(func(v: float): c.intro = v, 0.0, 1.0, INTRO_TIME) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_callback(func(): c.can_pick = true)
    return c


## Gembok emas, kilau, dan panel "TERKUNCI". anchor = (tengah kartu, y layar 0) dalam koordinat root.
func _add_lock_overlay(c: ShiftCard, anchor: Vector2) -> void:
    var glow_tex := GradientTexture2D.new()
    glow_tex.gradient = Gradient.new()
    glow_tex.gradient.set_color(0, Color(1.0, 0.85, 0.4, 0.55))
    glow_tex.gradient.set_color(1, Color(1.0, 0.85, 0.4, 0.0))
    glow_tex.fill = GradientTexture2D.FILL_RADIAL
    glow_tex.fill_from = Vector2(0.5, 0.5)
    glow_tex.fill_to = Vector2(1.0, 0.5)
    var glow := _picture(glow_tex, Rect2(anchor + Vector2(-100, 265), Vector2(200, 110)))
    c.root.add_child(glow)

    var panel := Panel.new()
    var style := UI.box(Color("fdf1dc"), Color("7a4a22"), 14, 2, 0)
    style.shadow_color = Color(0.2, 0.1, 0.0, 0.25)
    panel.add_theme_stylebox_override("panel", style)
    panel.position = anchor + LOCK_PANEL.position
    panel.size = LOCK_PANEL.size
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    c.root.add_child(panel)
    var title := UI.fancy_label("TERKUNCI", 20, Color("6b3d1c"))
    title.position = Vector2(0, 21)
    title.size = Vector2(LOCK_PANEL.size.x, 28)
    panel.add_child(title)
    var hint := UI.fancy_label(GameState.unlock_hint(c.id), 17, Color("4f2c14"))
    hint.add_theme_font_override("font", UI.bold_font(false, 0.3))
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.position = Vector2(8, 52)
    hint.size = Vector2(LOCK_PANEL.size.x - 16, 46)
    panel.add_child(hint)

    c.root.add_child(_picture(load(ART + "lock_big.png"), Rect2(anchor + LOCK_ICON.position, LOCK_ICON.size)))

    for sp in LOCK_SPARKS:
        var star := Polygon2D.new()
        var pts := PackedVector2Array()
        for i in 8:
            var r: float = sp.z if i % 2 == 0 else sp.z * 0.28
            pts.append(Vector2.from_angle(i * PI / 4.0 - PI / 2.0) * r)
        star.polygon = pts
        star.color = Color("fff8d6")
        star.position = anchor + Vector2(sp.x, sp.y)
        c.root.add_child(star)
        c.sparks.append(star)


func _picture(texture: Texture2D, rect: Rect2) -> TextureRect:
    var t := TextureRect.new()
    t.texture = texture
    t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    t.stretch_mode = TextureRect.STRETCH_SCALE
    t.mouse_filter = Control.MOUSE_FILTER_IGNORE
    t.position = rect.position
    t.size = rect.size
    return t


func _process(delta: float) -> void:
    _time += delta
    for c in _cards:
        # --- sorotan / dipilih ---
        var over := false
        if c.can_pick and not _locked and not c.locked and _menu == null:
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

        # --- kilau gembok berkelip bergantian ---
        for i in c.sparks.size():
            c.sparks[i].scale = Vector2.ONE * (0.85 + 0.25 * sin(_time * 3.0 + c.phase + i * 2.4))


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


## Pemilih lokasi di pojok kanan atas:  <  [gambar  Kafe Kota (1/4)  v]  >
## Panah = pindah satu lokasi; pil tengah = buka daftar semua lokasi.
func _build_location_picker() -> void:
    var loc := GameState.current_location

    var prev := _arrow(-1, Vector2(918, 23))
    prev.name = "PrevLocation"
    prev.disabled = loc <= 0
    var nxt := _arrow(1, Vector2(1244, 23))
    nxt.name = "NextLocation"
    _next_arrow = nxt
    nxt.disabled = loc >= GameState.unlocked_location
    if nxt.disabled and loc < GameState.LOCATIONS.size() - 1:
        nxt.tooltip_text = _location_hint(loc + 1)

    var pill := Button.new()
    pill.name = "LocationPill"
    pill.position = PICKER_PILL.position
    pill.size = PICKER_PILL.size
    pill.focus_mode = Control.FOCUS_NONE
    pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    for state in ["normal", "hover", "pressed"]:
        var sb := _flat(Color("fff6e4") if state == "hover" else Color("fdecd2"), 28)
        sb.border_color = Color("fffaf0")
        sb.set_border_width_all(3)
        sb.border_width_bottom = 4
        sb.shadow_color = Color(1.0, 0.82, 0.45, 0.6)   # cahaya keemasan di sekeliling pil
        sb.shadow_size = 7
        pill.add_theme_stylebox_override(state, sb)
    pill.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    add_child(pill)
    pill.pressed.connect(_toggle_location_menu)

    pill.add_child(_picture(load(ART + "loc_%s.png" % GameState.location_info()["id"]), Rect2(7, 8, 70, 37)))
    var name_label := UI.fancy_label("%s (%d/%d)" % [GameState.location_info()["name"], loc + 1, GameState.LOCATIONS.size()], 18, Color("7a3f12"))
    name_label.position = Vector2(80, 0)
    name_label.size = Vector2(154, PICKER_PILL.size.y)
    pill.add_child(name_label)
    var chevron_bg := Panel.new()
    chevron_bg.add_theme_stylebox_override("panel", _flat(Color(0.55, 0.3, 0.1, 0.09), 16))
    chevron_bg.position = Vector2(PICKER_PILL.size.x - 46, 12)
    chevron_bg.size = Vector2(32, 32)
    chevron_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pill.add_child(chevron_bg)
    chevron_bg.draw.connect(func():
        chevron_bg.draw_polyline(PackedVector2Array([Vector2(9, 13), Vector2(16, 20), Vector2(23, 13)]), Color("93633c"), 4.0, true))


func _flat(color: Color, radius: int) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = color
    sb.set_corner_radius_all(radius)
    return sb


func _arrow(step: int, pos: Vector2) -> Button:
    var a := Button.new()
    a.flat = true
    a.focus_mode = Control.FOCUS_NONE
    a.position = pos
    a.size = Vector2(28, 50)
    for state in ["normal", "hover", "pressed", "disabled", "focus"]:
        a.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    a.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    add_child(a)
    a.pressed.connect(_change_location.bind(step))
    a.draw.connect(func():
        var col := Color(1, 0.98, 0.92, 0.4 if a.disabled else 1.0)
        var tip := 14.0 + 4.0 * step
        var pts := PackedVector2Array([Vector2(28.0 - tip, 18), Vector2(tip, 25), Vector2(28.0 - tip, 32)])
        if not a.disabled:
            a.draw_polyline(pts, Color(0.48, 0.28, 0.12, 0.3), 5.5, true)
        a.draw_polyline(pts, col, 3.5, true))
    return a


func _location_hint(loc: int) -> String:
    return "Raih %d bintang di Shift Sore, %s" % [GameState.UNLOCK_STARS, GameState.LOCATIONS[loc - 1]["name"]]


## Daftar semua lokasi bergambar di bawah pil. Yang dipilih berbingkai emas + centang;
## yang terkunci diredupkan, bergembok, dan menampilkan syaratnya.
func _toggle_location_menu() -> void:
    if _menu != null:
        _close_location_menu()
        return
    if _locked:
        return
    _menu = Control.new()
    _menu.name = "LocationMenu"
    _menu.size = Vector2(1280, 696)
    _menu.mouse_filter = Control.MOUSE_FILTER_STOP   # klik di luar daftar = tutup
    _menu.z_index = 10
    _menu.gui_input.connect(func(ev: InputEvent):
        if ev is InputEventMouseButton and ev.pressed:
            _close_location_menu())
    add_child(_menu)

    var holder := Control.new()
    holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _menu.add_child(holder)

    var panel := PanelContainer.new()
    var sb := UI.box(Color("fdecd2"), Color("e3ac72"), 20, 2, 8)
    panel.add_theme_stylebox_override("panel", sb)
    panel.position = MENU_POS
    holder.add_child(panel)
    var list := VBoxContainer.new()
    list.name = "List"
    list.add_theme_constant_override("separation", 4)
    panel.add_child(list)
    for i in GameState.LOCATIONS.size():
        list.add_child(_location_row(i))

    # segitiga penunjuk ke ikon gembok di pil (digambar di atas tepi panel)
    var pointer := Polygon2D.new()
    var x := PICKER_PILL.position.x + 40.0
    pointer.polygon = PackedVector2Array([Vector2(x, MENU_POS.y - 13), Vector2(x + 15, MENU_POS.y + 2.5), Vector2(x - 15, MENU_POS.y + 2.5)])
    pointer.color = Color("fdecd2")
    holder.add_child(pointer)

    # goresan kilau di kanan pil menggantikan panah ">" selama daftar terbuka
    _next_arrow.visible = false
    for seg in [[Vector2(1244, 31), Vector2(1252, 18)], [Vector2(1249, 44), Vector2(1266, 37)], [Vector2(1248, 57), Vector2(1265, 61)]]:
        for layer in [[12.0, Color("fffdf2")], [7.0, Color("ffcb3d")]]:
            var line := Line2D.new()
            line.points = PackedVector2Array(seg)
            line.width = layer[0]
            line.default_color = layer[1]
            line.begin_cap_mode = Line2D.LINE_CAP_ROUND
            line.end_cap_mode = Line2D.LINE_CAP_ROUND
            line.antialiased = true
            holder.add_child(line)

    holder.modulate.a = 0.0
    var t := holder.create_tween().set_parallel(true)
    t.tween_property(holder, "modulate:a", 1.0, 0.14)
    t.tween_property(holder, "position:y", 0.0, 0.14).from(-10.0)


func _location_row(i: int) -> Button:
    var info: Dictionary = GameState.LOCATIONS[i]
    var open := i <= GameState.unlocked_location
    var current := i == GameState.current_location
    var row := Button.new()
    row.custom_minimum_size = MENU_ROW
    row.disabled = not open
    row.focus_mode = Control.FOCUS_NONE
    for state in ["normal", "hover", "pressed", "disabled"]:
        var color := Color("fff5e6")
        if state == "hover":
            color = Color("fffcf4")
        elif state == "pressed":
            color = Color("ffe4b0")
        elif state == "disabled":
            color = Color("ecdcc2")
        row.add_theme_stylebox_override(state, _flat(color, 12))
    row.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    if open:
        row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    row.pressed.connect(_go_to_location.bind(i))

    if current:   # bingkai emas menyala
        for state in ["normal", "hover", "pressed"]:
            var gold := _flat(Color("ffefb8") if state == "hover" else Color("ffe8a3"), 14)
            gold.border_color = Color("ffd445")
            gold.set_border_width_all(3)
            gold.shadow_color = Color(1.0, 0.86, 0.35, 0.65)
            gold.shadow_size = 6
            row.add_theme_stylebox_override(state, gold)

    var art := _picture(load(ART + "loc_%s.png" % info["id"]), Rect2(6, 3, 96, 48))
    row.add_child(art)
    if not open:
        art.self_modulate = LOCKED_DIM
        row.add_child(_picture(load(ART + "lock_big.png"), Rect2(42, 12, 24, 30)))
    elif current:
        var check := Control.new()
        check.name = "Check"
        check.position = Vector2(MENU_ROW.x - 27, MENU_ROW.y / 2.0)
        check.mouse_filter = Control.MOUSE_FILTER_IGNORE
        check.draw.connect(func():
            check.draw_circle(Vector2.ZERO, 14.0, Color("ffbf2b"), true, -1.0, true)
            check.draw_polyline(PackedVector2Array([Vector2(-7, 0), Vector2(-2, 5), Vector2(7, -5)]), Color.WHITE, 3.5, true))
        row.add_child(check)

    var title := UI.fancy_label(info["name"], 19 if open else 17, Color("6e3710") if open else Color("80654d"))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    title.position = Vector2(112, 0 if open else 2)
    title.size = Vector2(MENU_ROW.x - 112, MENU_ROW.y if open else 22.0)
    row.add_child(title)
    if not open:
        var hint := UI.label("Raih %d bintang di Shift Sore\n(%s)" % [GameState.UNLOCK_STARS, GameState.LOCATIONS[i - 1]["name"]], 11, Color("75593f"))
        hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        hint.add_theme_constant_override("line_spacing", -2)
        hint.position = Vector2(112, 22)
        row.add_child(hint)
    return row


func _close_location_menu() -> void:
    if _menu != null:
        _menu.queue_free()
        _menu = null
        _next_arrow.visible = true


func _unhandled_input(event: InputEvent) -> void:
    if _menu != null and event.is_action_pressed("ui_cancel"):
        _close_location_menu()
        get_viewport().set_input_as_handled()


func _change_location(step: int) -> void:
    _go_to_location(GameState.current_location + step)


func _go_to_location(index: int) -> void:
    var target := clampi(index, 0, GameState.unlocked_location)
    if _locked or target == GameState.current_location:
        _close_location_menu()
        return
    _locked = true   # cegah klik ganda selama fade
    _close_location_menu()
    GameState.current_location = target
    GameState.save_game()
    GameState.go_to("res://scenes/shift_select.tscn")


func _pick(id: String) -> void:
    GameState.start_shift(id)
    GameState.go_to("res://scenes/game.tscn")


func _on_back() -> void:
    GameState.go_to("res://scenes/main_menu.tscn")
