extends Control
## Layar Menu Utama (Title Screen) memakai ilustrasi title_screen.png.
## Tombol Start / Settings / Credits / Exit sudah tergambar di dalam gambar, jadi di atasnya
## dipasang tombol transparan (hotspot) pada posisi yang sama. Posisi dihitung otomatis
## mengikuti ukuran layar, jadi tetap pas walau window diubah ukurannya.

const UI := preload("res://scripts/ui_style.gd")
const CafePopup := preload("res://scripts/cafe_popup.gd")
const StatIcon := preload("res://scripts/stat_icon.gd")
const Tutorial := preload("res://scripts/tutorial.gd")

const IMG_SIZE := Vector2(1701, 925)

# Area tombol pada gambar (piksel gambar asli)
const HOT_START := Rect2(1250, 275, 392, 142)
const HOT_SETTINGS := Rect2(1275, 437, 355, 113)
const HOT_CREDITS := Rect2(1275, 567, 355, 113)
const HOT_EXIT := Rect2(1275, 698, 355, 114)

var _scale: float = 1.0
var _offset: Vector2 = Vector2.ZERO
var _popup = null


func _ready() -> void:
    var vp := get_viewport_rect().size
    _scale = minf(vp.x / IMG_SIZE.x, vp.y / IMG_SIZE.y)  # gambar tampil utuh, tanpa terpotong
    _offset = (vp - IMG_SIZE * _scale) / 2.0

    var bg := TextureRect.new()
    bg.texture = load("res://assets/ui/title_screen.png")
    bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    bg.stretch_mode = TextureRect.STRETCH_SCALE
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bg.position = _offset
    bg.size = IMG_SIZE * _scale
    add_child(bg)

    _add_hotspot(HOT_START, func(): GameState.go_to("res://scenes/shift_select.tscn"))
    _add_hotspot(HOT_SETTINGS, _open_settings)
    _add_hotspot(HOT_CREDITS, _open_credits)
    _add_hotspot(HOT_EXIT, _on_exit)

    # Fade-in halus saat layar muncul
    modulate.a = 0.0
    create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


func _to_screen(r: Rect2) -> Rect2:
    return Rect2(_offset + r.position * _scale, r.size * _scale)


func _add_hotspot(rect: Rect2, action: Callable) -> void:
    var r := _to_screen(rect)
    var radius := int(r.size.y / 2.0)

    var hover := StyleBoxFlat.new()
    hover.bg_color = Color(1, 1, 1, 0.18)
    hover.set_corner_radius_all(radius)
    var pressed := StyleBoxFlat.new()
    pressed.bg_color = Color(0.35, 0.18, 0.05, 0.16)
    pressed.set_corner_radius_all(radius)

    var b := Button.new()
    b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.position = r.position
    b.size = r.size
    b.pivot_offset = r.size / 2.0
    add_child(b)

    b.mouse_entered.connect(func():
        create_tween().tween_property(b, "scale", Vector2(1.04, 1.04), 0.1)
    )
    b.mouse_exited.connect(func():
        create_tween().tween_property(b, "scale", Vector2.ONE, 0.1)
    )
    b.pressed.connect(action)


func _on_exit() -> void:
    GameState.save_game()
    if OS.has_feature("web"):
        _exit_web()
        return
    get_tree().quit()


## Di browser get_tree().quit() tidak berbuat apa-apa dan browser melarang tab ditutup
## oleh skrip kecuali tab itu dibuka oleh skrip. Jadi: coba window.close(); kalau tab masih
## terbuka, tampilkan ucapan terima kasih lalu alihkan halaman ke situs asal (referrer)
## atau ke halaman kosong, sehingga game benar-benar "keluar".
func _exit_web() -> void:
    if has_node("ExitOverlay"):
        return
    var overlay := ColorRect.new()
    overlay.name = "ExitOverlay"
    overlay.color = Color(0.2, 0.1, 0.04, 0.96)
    overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(overlay)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var center := CenterContainer.new()
    overlay.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 18)
    center.add_child(col)
    col.add_child(UI.fancy_label("Terima kasih sudah bermain!", 44, UI.CREAM, false, Color("6b4226"), 8))
    col.add_child(UI.fancy_label("Progres kamu sudah tersimpan. Sampai jumpa!", 24, UI.CREAM, false, Color("6b4226"), 6))

    JavaScriptBridge.eval("""
        (function () {
            try { window.close(); } catch (e) {}
            setTimeout(function () {
                var ref = document.referrer;
                if (ref && ref !== window.location.href) {
                    window.location.href = ref;
                } else {
                    window.location.replace('about:blank');
                }
            }, 1800);
        })();
    """, true)


# ---------- Popup: Pengaturan & Credits ----------

const CREDITS := [
    ["Konsep & Game Design", "Tim Cat Cafe Baker"],
    ["Ilustrasi & Aset", "Tim Cat Cafe Baker"],
    ["Pemrograman", "Tim Cat Cafe Baker"],
    ["Dibuat dengan", "Godot Engine 4"],
]


func _show_popup(title: String, accent: Color, cat_path: String, width: float) -> Node:
    if _popup != null:
        return null
    var p = CafePopup.new()
    add_child(p)
    p.closed.connect(func(): _popup = null)
    p.setup(title, accent, cat_path, width)
    _popup = p
    return p


func _open_settings() -> void:
    var p = _show_popup("Pengaturan", UI.ORANGE, "res://assets/cats/cat_orange_happy.png", 620.0)
    if p != null:
        _build_settings(p.content)


func _open_tutorial() -> void:
    var p = _show_popup("Cara Bermain", UI.ORANGE, "res://assets/cats/cat_orange_happy.png", 760.0)
    if p != null:
        Tutorial.fill(p.content)


func _open_credits() -> void:
    var p = _show_popup("Credits", UI.PINK, "res://assets/cats/cat_calico_happy.png", 620.0)
    if p != null:
        _build_credits(p.content)


func _make_icon(kind: String, px: float = 40.0) -> Control:
    var ic = StatIcon.new()
    ic.kind = kind
    ic.custom_minimum_size = Vector2(px, px)
    return ic


## Baris pengaturan: kartu putih dengan ikon di kiri. Mengembalikan [kartu, isi_hbox].
func _row_panel(icon_kind: String) -> Array:
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel", UI.box(Color("fffaf0"), UI.BROWN, 24, 3, 8))
    var hb := HBoxContainer.new()
    hb.add_theme_constant_override("separation", 14)
    card.add_child(hb)
    hb.add_child(_make_icon(icon_kind))
    return [card, hb]


func _style_slider(s: HSlider) -> void:
    var track := UI.box(UI.SAND, UI.BROWN, 10, 3, 0)
    track.content_margin_top = 8
    track.content_margin_bottom = 8
    track.shadow_size = 0
    var fill := UI.box(UI.ORANGE, UI.BROWN, 10, 3, 0)
    fill.content_margin_top = 8
    fill.content_margin_bottom = 8
    fill.shadow_size = 0
    s.add_theme_stylebox_override("slider", track)
    s.add_theme_stylebox_override("grabber_area", fill)
    s.add_theme_stylebox_override("grabber_area_highlight", fill)
    var g := UI.circle_texture(34, Color.WHITE, UI.BROWN, 4.0)
    var gh := UI.circle_texture(34, UI.CREAM, UI.BROWN, 4.0)
    s.add_theme_icon_override("grabber", g)
    s.add_theme_icon_override("grabber_highlight", gh)
    s.add_theme_icon_override("grabber_disabled", g)
    s.custom_minimum_size = Vector2(0, 36)


func _left_label(text: String, size: int) -> Label:
    var l := UI.label(text, size)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    return l


func _build_settings(col: VBoxContainer) -> void:
    # baris pengaturan dibungkus ScrollContainer supaya muat di layar kecil
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(560, 372)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(scroll)
    var inner := VBoxContainer.new()
    inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inner.add_theme_constant_override("separation", 8)
    scroll.add_child(inner)
    col = inner

    # --- Volume ---
    var r1 := _row_panel("speaker")
    var mid := VBoxContainer.new()
    mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    mid.add_theme_constant_override("separation", 2)
    mid.add_child(_left_label("Volume", 24))
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.05
    slider.value = GameState.master_volume
    _style_slider(slider)
    mid.add_child(slider)
    r1[1].add_child(mid)
    var pct := UI.label("%d%%" % int(round(GameState.master_volume * 100.0)), 24)
    pct.custom_minimum_size.x = 70
    r1[1].add_child(pct)
    slider.value_changed.connect(func(v: float):
        GameState.set_volume(v)
        pct.text = "%d%%" % int(round(v * 100.0))
    )
    col.add_child(r1[0])

    # --- Layar penuh ---
    var r2 := _row_panel("screen")
    var name2 := _left_label("Layar Penuh", 24)
    name2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    name2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    r2[1].add_child(name2)
    var tgl := Button.new()
    tgl.toggle_mode = true
    UI.style_button(tgl, UI.SAND, 22, 48)
    tgl.add_theme_stylebox_override("pressed", UI.box(UI.GREEN, UI.BROWN, 22, 4, 10))
    tgl.add_theme_stylebox_override("hover_pressed", UI.box(UI.GREEN.lightened(0.15), UI.BROWN, 22, 4, 10))
    tgl.custom_minimum_size.x = 120
    tgl.button_pressed = GameState.fullscreen
    tgl.text = "AKTIF" if GameState.fullscreen else "MATI"
    tgl.toggled.connect(func(on: bool):
        tgl.text = "AKTIF" if on else "MATI"
        GameState.set_fullscreen(on)
    )
    r2[1].add_child(tgl)
    col.add_child(r2[0])

    # --- Mode Santai ---
    var r4 := _row_panel("paw")
    var mid4 := VBoxContainer.new()
    mid4.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    mid4.add_theme_constant_override("separation", 0)
    mid4.add_child(_left_label("Mode Santai", 24))
    var sub4 := _left_label("Tanpa batas waktu, koin 30% lebih sedikit", 16)
    sub4.modulate = Color(1, 1, 1, 0.75)
    mid4.add_child(sub4)
    r4[1].add_child(mid4)
    var tgl4 := Button.new()
    tgl4.toggle_mode = true
    UI.style_button(tgl4, UI.SAND, 22, 48)
    tgl4.add_theme_stylebox_override("pressed", UI.box(UI.GREEN, UI.BROWN, 22, 4, 10))
    tgl4.add_theme_stylebox_override("hover_pressed", UI.box(UI.GREEN.lightened(0.15), UI.BROWN, 22, 4, 10))
    tgl4.custom_minimum_size.x = 120
    tgl4.button_pressed = GameState.relax_mode
    tgl4.text = "AKTIF" if GameState.relax_mode else "MATI"
    tgl4.toggled.connect(func(on: bool):
        tgl4.text = "AKTIF" if on else "MATI"
        GameState.set_relax(on)
    )
    r4[1].add_child(tgl4)
    col.add_child(r4[0])

    # --- Cara Bermain ---
    var r5 := _row_panel("speaker")
    var name5 := _left_label("Cara Bermain", 24)
    name5.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    name5.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    r5[1].add_child(name5)
    var how := Button.new()
    how.text = "LIHAT"
    UI.style_button(how, UI.ORANGE, 22, 48)
    how.custom_minimum_size.x = 120
    how.pressed.connect(func():
        var cur = _popup
        if cur != null:
            cur.closed.connect(_open_tutorial, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
            cur.close()
    )
    r5[1].add_child(how)
    col.add_child(r5[0])

    # --- Reset data ---
    var r3 := _row_panel("heart")
    var mid3 := VBoxContainer.new()
    mid3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    mid3.add_theme_constant_override("separation", 0)
    mid3.add_child(_left_label("Data Permainan", 24))
    var sub := _left_label("Koin, resep, dekorasi & bintang kembali ke awal", 16)
    sub.modulate = Color(1, 1, 1, 0.75)
    mid3.add_child(sub)
    r3[1].add_child(mid3)
    var reset := Button.new()
    reset.text = "RESET"
    UI.style_button(reset, UI.PINK, 22, 48)
    reset.custom_minimum_size.x = 120
    var state := {"armed": false}
    reset.pressed.connect(func():
        if not state["armed"]:
            state["armed"] = true
            reset.text = "YAKIN?"
            get_tree().create_timer(2.5).timeout.connect(func():
                state["armed"] = false
                if is_instance_valid(reset):
                    reset.text = "RESET"
            )
        else:
            state["armed"] = false
            GameState.reset_progress()
            reset.text = "SELESAI"
    )
    r3[1].add_child(reset)
    col.add_child(r3[0])


func _build_credits(col: VBoxContainer) -> void:
    var frame := PanelContainer.new()
    frame.add_theme_stylebox_override("panel", UI.box(Color("fffaf0"), UI.BROWN, 24, 3, 8))
    col.add_child(frame)

    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(540, 250)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    frame.add_child(scroll)

    var inner := VBoxContainer.new()
    inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inner.add_theme_constant_override("separation", 12)
    scroll.add_child(inner)

    inner.add_child(_spacer(20))

    var title := UI.label("Cat Cafe Baker", 40, Color("f09a3e"))
    title.add_theme_color_override("font_outline_color", UI.BROWN)
    title.add_theme_constant_override("outline_size", 10)
    inner.add_child(title)
    inner.add_child(UI.label("Game edukasi matematika untuk anak", 20))
    inner.add_child(_paw_row())

    for entry in CREDITS:
        var st := UI.box(UI.PINK, UI.BROWN, 16, 3, 4)
        st.content_margin_left = 18
        st.content_margin_right = 18
        st.shadow_size = 0
        var pill := PanelContainer.new()
        pill.add_theme_stylebox_override("panel", st)
        pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        pill.add_child(UI.label(entry[0], 18))
        inner.add_child(pill)
        inner.add_child(UI.label(entry[1], 26))
        inner.add_child(_spacer(6))

    inner.add_child(_paw_row())
    var heart := _make_icon("heart", 34)
    heart.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    inner.add_child(heart)
    inner.add_child(UI.label("Terima kasih sudah bermain!", 24))
    inner.add_child(_spacer(20))

    # Kucing-kucing di bawah
    var cats := HBoxContainer.new()
    cats.alignment = BoxContainer.ALIGNMENT_CENTER
    cats.add_theme_constant_override("separation", 16)
    col.add_child(cats)
    var delay := 0.0
    for kind in ["orange", "white", "calico"]:
        var t := TextureRect.new()
        t.texture = load("res://assets/cats/cat_%s_happy.png" % kind)
        t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        t.custom_minimum_size = Vector2(100, 76)
        cats.add_child(t)
        _bob(t, delay)
        delay += 0.25

    # Auto-scroll credits
    await get_tree().process_frame
    await get_tree().process_frame
    if not is_instance_valid(scroll):
        return
    var max_scroll := int(inner.size.y - scroll.size.y)
    if max_scroll > 0:
        var tw := scroll.create_tween().set_loops()
        tw.tween_interval(1.2)
        tw.tween_property(scroll, "scroll_vertical", max_scroll, float(max_scroll) / 40.0)
        tw.tween_interval(1.5)
        tw.tween_callback(func(): scroll.scroll_vertical = 0)


func _spacer(h: float) -> Control:
    var c := Control.new()
    c.custom_minimum_size = Vector2(0, h)
    return c


func _paw_row() -> Control:
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 14)
    for i in range(3):
        row.add_child(_make_icon("paw", 26))
    return row


func _bob(rect: Control, delay: float) -> void:
    await get_tree().process_frame
    if not is_instance_valid(rect):
        return
    rect.pivot_offset = Vector2(rect.size.x / 2.0, rect.size.y)
    var t := rect.create_tween().set_loops()
    t.tween_interval(delay)
    t.tween_property(rect, "rotation_degrees", 4.0, 0.5).set_trans(Tween.TRANS_SINE)
    t.tween_property(rect, "rotation_degrees", -4.0, 1.0).set_trans(Tween.TRANS_SINE)
    t.tween_property(rect, "rotation_degrees", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
