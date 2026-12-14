extends Control
## Siklus pelayanan kafe (Core Gameplay Loop):
##  1. Pelanggan masuk  : kucing berjalan ke meja kasir, gelembung pesanan + Patience Meter muncul.
##  2. Meracik pesanan  : seret (drag-and-drop) bahan dari rak ke piring saji.
##  3. Validasi         : tekan "Sajikan!" -> benar: kucing senang, makan, koin + reputasi.
##                        salah: kucing cemberut, kesabaran berkurang, pemain boleh memperbaiki piring.

const UI := preload("res://scripts/ui_style.gd")
const StatIcon := preload("res://scripts/stat_icon.gd")
const ShopData := preload("res://scripts/shop_data.gd")
const IngredientIcon := preload("res://scripts/ingredient_icon.gd")
const LayerIcon := preload("res://scripts/layer_icon.gd")
const QuestionGenerator := preload("res://scripts/question_generator.gd")
const CafePopup := preload("res://scripts/cafe_popup.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
const Explain := preload("res://scripts/explain.gd")
const EXPLAIN_AFTER_MISTAKES := 3   # tampilkan "Begini Caranya!" setelah salah sajikan sebanyak ini

const CAT_KINDS := ["orange", "white", "calico"]
const SHELF_LABEL := {
    "fish": "Biskuit ikan", "macaron": "Macaron", "cupcake": "Cupcake",
    "slice2": "1/2 kue", "slice3": "1/3 kue", "slice4": "1/4 kue",
}
const ITEM_VARIANTS := {"fish": 4, "macaron": 8, "cupcake": 6}

const WRONG_PENALTY := 15.0
const HINT_TEXT := "Seret bahan dari rak ke piring, lalu tekan Sajikan!"
const HINT_RECIPE := "Tumpuk dari BAWAH ke ATAS sesuai urutan resep, lalu Sajikan!"
const VIP_CHANCE := 0.15
const VIP_TINT := Color(1.0, 0.82, 0.38)
const RELAX_COIN_MULT := 0.7
const MISTAKE_COIN_COST := 3
const HINT_COLOR := Color("8a6a4d")
const BAD_COLOR := Color("b5481f")
const GOOD_COLOR := Color("3f8f4a")

# Tata letak (viewport 1280 x 696) - sprite dipotong dari gambar referensi (assets/ui/ref)
const ART := "res://assets/ui/ref/"
const CAT_SIZE := Vector2(360, 260)
const CAT_HOME := Vector2(110, 186)
const CAT_OFFSCREEN_X := -520.0
const COUNTER_Y := 408.0
const PLATES_POS := Vector2(468, 420)
const PLATES_SIZE := Vector2(780, 134)
const TRAY_RECT := Rect2(484.8, 431.4, 510.3, 112.0)
const SHELF_RECT := Rect2(643.4, 553.2, 595.3, 118.0)
const SHELF_POS := Vector2(643.4, 553.2)
const BUBBLE_RECT := Rect2(471.3, 57.9, 692.2, 356.3)
const PATIENCE_RECT := Rect2(160.1, 122.5, 248.8, 84.9)
const SERVE_RECT := Rect2(78.2, 445.0, 369.0, 92.4)
const RESET_RECT := Rect2(90.9, 540.4, 345.7, 65.4)
const QUIT_RECT := Rect2(1125.9, 12.0, 139.0, 60.1)
const TEXT_DARK := Color("7a3f1d")
const CHIP_TEXT := Color("6b3d1e")

var served: int = 0
var done: int = 0
var patience: float = 100.0
var patience_drain: float = 4.0
var cat_kind: String = "orange"
var q: Dictionary = {}
var plates: Array = []          # tiap elemen: {node, root, items, size, cap}
var mood_token: int = 0
var explained: bool = false     # penjelasan sudah ditunjukkan untuk pelanggan ini
var mistakes: int = 0           # salah sajikan pada pelanggan ini
var combo: int = 0              # pesanan benar berturut-turut di percobaan pertama
var perfect: int = 0            # total benar di percobaan pertama pada shift ini
var is_vip: bool = false
var vip_label: Label
var combo_label: Label
var angry_shown: bool = false
var leaving: bool = false
var shakes: Dictionary = {}

var locked: bool = true:
    set(v):
        locked = v
        if serve_btn:
            serve_btn.disabled = v
        if reset_btn:
            reset_btn.disabled = v

var cat_rect: TextureRect
var bubble_root: Control
var question_label: Label
var feedback: Label
var patience_root: Control
var patience_bar: ProgressBar
var patience_fill: StyleBoxFlat
var progress_label: Label
var coin_chip: PanelContainer
var star_chip: PanelContainer
var plates_root: Control
var static_tray: TextureRect
var shelf_panel: Control
var shelf_row: HBoxContainer
var serve_btn: TextureButton
var reset_btn: TextureButton
var fx: Control
var pause_layer: Control


## Irisan kue (pecahan) yang digambar lewat kode: 1/2, 1/3, 1/4 lingkaran.
class SliceIcon extends Control:
    var parts: int = 4

    func _init(p: int = 4) -> void:
        parts = p
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var ang := TAU / float(parts)
        var a0 := -PI / 2.0 - ang / 2.0
        var pts := PackedVector2Array([Vector2.ZERO])
        for i in range(21):
            var a := a0 + ang * float(i) / 20.0
            pts.append(Vector2(cos(a), sin(a)))
        var lo := pts[0]
        var hi := pts[0]
        for p in pts:
            lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
            hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
        var span := hi - lo
        var thick := size.y * 0.10
        var k := minf(size.x / span.x, (size.y - thick) / span.y) * 0.94
        var off := size / 2.0 - (lo + span / 2.0) * k - Vector2(0, thick / 2.0)
        var mapped := PackedVector2Array()
        for p in pts:
            mapped.append(p * k + off)
        var brown := Color("6b4226")
        # sisi spons (di bawah)
        var side := PackedVector2Array()
        for p in mapped:
            side.append(p + Vector2(0, thick))
        draw_colored_polygon(side, Color("e9bd7c"))
        var side_line := side.duplicate()
        side_line.append(side[0])
        draw_polyline(side_line, brown, 3.0)
        # permukaan krim
        draw_colored_polygon(mapped, Color("fff0cf"))
        draw_polyline(mapped.slice(1), Color("f7a8b8"), 6.0)
        var mid := mapped[11]
        draw_circle(mid.lerp(off, 0.28), maxf(size.x * 0.07, 3.0), Color("e8485f"))
        var outline := mapped.duplicate()
        outline.append(mapped[0])
        draw_polyline(outline, brown, 3.0)


## Latar panel jeda; tetap aktif saat permainan berhenti sehingga Esc bisa melanjutkan.
class PauseLayer extends ColorRect:
    var on_escape: Callable

    func _unhandled_input(event: InputEvent) -> void:
        if event.is_action_pressed("ui_cancel"):
            get_viewport().set_input_as_handled()
            on_escape.call()


func _ready() -> void:
    randomize()
    var bg := _tex_rect(str(GameState.location_info()["bg"]), Vector2.ZERO, Vector2(1280, 696))
    add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_ui()
    _run_intro()


# ====================================================================
#  Pembangunan UI
# ====================================================================

func _tex_rect(path: String, pos: Vector2, sz: Vector2) -> TextureRect:
    var tr := TextureRect.new()
    tr.texture = load(path)
    tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tr.stretch_mode = TextureRect.STRETCH_SCALE
    tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tr.position = pos
    tr.size = sz
    return tr


func _place(c: Control, pos: Vector2, sz: Vector2) -> void:
    c.position = pos
    c.size = sz
    c.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Chip statistik: bingkai + ikon sudah ada di latar; node ini hanya memuat teks nilai.
## Struktur "Row/Value" dipakai UI.set_chip_value.
func _make_chip(rect: Rect2, text_x: float, text: String, font_size: int = 22) -> PanelContainer:
    var chip := PanelContainer.new()
    chip.position = rect.position
    chip.size = rect.size
    chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    chip.pivot_offset = rect.size / 2.0
    var sb := StyleBoxEmpty.new()
    sb.content_margin_left = text_x - rect.position.x
    sb.content_margin_bottom = 4.0
    chip.add_theme_stylebox_override("panel", sb)
    var row := HBoxContainer.new()
    row.name = "Row"
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    chip.add_child(row)
    var v := UI.fancy_label(text, font_size, CHIP_TEXT)
    v.name = "Value"
    v.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    v.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(v)
    return chip


## Tombol bergambar (sprite dari referensi) dengan varian hover / ditekan / nonaktif.
func _make_tex_button(base: String, rect: Rect2) -> TextureButton:
    var b := TextureButton.new()
    b.texture_normal = load(ART + base + ".png")
    b.texture_hover = load(ART + base + "_hover.png")
    b.texture_pressed = load(ART + base + "_press.png")
    b.texture_disabled = load(ART + base + "_off.png")
    b.ignore_texture_size = true
    b.stretch_mode = TextureButton.STRETCH_SCALE
    b.position = rect.position
    b.size = rect.size
    b.custom_minimum_size = rect.size
    b.pivot_offset = rect.size / 2.0
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.mouse_entered.connect(func():
        if not b.disabled:
            b.create_tween().tween_property(b, "scale", Vector2(1.04, 1.04), 0.1)
    )
    b.mouse_exited.connect(func():
        b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1)
    )
    return b


func _build_ui() -> void:
    # --- Kucing pelanggan (di belakang meja) ---
    cat_rect = TextureRect.new()
    cat_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    cat_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    cat_rect.custom_minimum_size = CAT_SIZE
    cat_rect.size = CAT_SIZE
    cat_rect.pivot_offset = Vector2(CAT_SIZE.x / 2.0, CAT_SIZE.y)
    cat_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cat_rect.position = Vector2(CAT_OFFSCREEN_X, CAT_HOME.y)
    cat_rect.visible = false
    add_child(cat_rect)

    # --- Meja kasir (bagian depan menutupi kaki kucing) ---
    add_child(_tex_rect(ART + "counter_front.png", Vector2(0, COUNTER_Y), Vector2(1280, 696.0 - COUNTER_Y)))

    # --- Gelembung kesabaran ---
    patience_root = Control.new()
    patience_root.position = PATIENCE_RECT.position
    patience_root.size = PATIENCE_RECT.size
    patience_root.pivot_offset = Vector2(PATIENCE_RECT.size.x / 2.0, PATIENCE_RECT.size.y)
    patience_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    patience_root.visible = false
    add_child(patience_root)
    patience_root.add_child(_tex_rect(ART + "patience_bubble.png", Vector2.ZERO, PATIENCE_RECT.size))
    var plabel := UI.fancy_label("Santai" if GameState.relax_mode else "Kesabaran", 17, TEXT_DARK)
    _place(plabel, Vector2(10, 6), Vector2(PATIENCE_RECT.size.x - 20.0, 28))
    patience_root.add_child(plabel)
    patience_bar = ProgressBar.new()
    patience_bar.show_percentage = false
    patience_bar.min_value = 0.0
    patience_bar.max_value = 100.0
    patience_bar.value = 100.0
    patience_bar.custom_minimum_size = Vector2(197, 20)
    patience_bar.size = Vector2(197, 20)
    patience_bar.position = Vector2(15, 34)
    patience_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    patience_fill = UI.box(Color("7bc67b"), Color("3f8f3a"), 10, 2, 0)
    patience_fill.shadow_size = 0
    var pbg := UI.box(Color("f1e6cf"), Color("b98e5e"), 10, 2, 0)
    pbg.shadow_size = 0
    patience_bar.add_theme_stylebox_override("background", pbg)
    patience_bar.add_theme_stylebox_override("fill", patience_fill)
    patience_root.add_child(patience_bar)

    # --- Papan pesanan (hiasan, judul "Pesanan:", garis, dan lencana ada di gambar) ---
    bubble_root = Control.new()
    bubble_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bubble_root.pivot_offset = Vector2(820, 400)
    bubble_root.visible = false
    add_child(bubble_root)
    bubble_root.add_child(_tex_rect(ART + "order_bubble.png", BUBBLE_RECT.position, BUBBLE_RECT.size))

    question_label = UI.fancy_label("", 26, TEXT_DARK)
    question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _place(question_label, Vector2(556, 204), Vector2(528, 96))
    bubble_root.add_child(question_label)

    feedback = UI.fancy_label(HINT_TEXT, 19, HINT_COLOR, true)
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _place(feedback, Vector2(560, 334), Vector2(520, 34))
    bubble_root.add_child(feedback)

    # --- Piring / nampan ---
    # nampan kosong yang selalu terlihat (seperti di gambar referensi); piring/nampan soal ditaruh di atasnya
    static_tray = _tex_rect(ART + "tray.png", TRAY_RECT.position, TRAY_RECT.size)
    add_child(static_tray)
    plates_root = Control.new()
    plates_root.position = PLATES_POS
    plates_root.size = PLATES_SIZE
    plates_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(plates_root)

    # --- Rak bahan ---
    shelf_panel = Control.new()
    shelf_panel.position = SHELF_RECT.position
    shelf_panel.custom_minimum_size = SHELF_RECT.size
    shelf_panel.size = SHELF_RECT.size
    shelf_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    shelf_panel.modulate.a = 0.0          # rak baru muncul bersama pesanan
    add_child(shelf_panel)
    shelf_panel.add_child(_tex_rect(ART + "shelf.png", Vector2.ZERO, SHELF_RECT.size))
    shelf_row = HBoxContainer.new()
    shelf_row.alignment = BoxContainer.ALIGNMENT_CENTER
    shelf_row.add_theme_constant_override("separation", 44)
    shelf_row.position = Vector2(30, 12)
    shelf_row.size = Vector2(SHELF_RECT.size.x - 60.0, 92)
    shelf_panel.add_child(shelf_row)

    # --- Tombol Sajikan! dan Kosongkan piring (gambar tombol dari referensi) ---
    serve_btn = _make_tex_button("btn_serve", SERVE_RECT)
    serve_btn.disabled = true
    serve_btn.pressed.connect(_on_serve)
    add_child(serve_btn)

    reset_btn = _make_tex_button("btn_reset", RESET_RECT)
    reset_btn.disabled = true
    reset_btn.pressed.connect(_on_reset_plates)
    add_child(reset_btn)

    # --- Chip atas (bingkai + ikon ada di latar, teks diisi game) ---
    add_child(_tex_rect(ART + "chip_coin.png", Vector2(29.3, 14.3), Vector2(184.1, 57.9)))
    add_child(_tex_rect(ART + "chip_star.png", Vector2(223.2, 14.3), Vector2(187.9, 57.9)))
    add_child(_tex_rect(ART + "chip_person.png", Vector2(931.3, 14.3), Vector2(186.4, 57.1)))
    coin_chip = _make_chip(Rect2(30, 15, 182, 56), 96.0, "%d Koin" % GameState.coins)
    add_child(coin_chip)
    star_chip = _make_chip(Rect2(224, 15, 186, 56), 284.0, "%d Reputasi" % GameState.stars)
    add_child(star_chip)
    var prog_chip := _make_chip(Rect2(932, 15, 184, 56), 985.0, "Pelanggan 0/%d" % GameState.shift_target, 18)
    progress_label = prog_chip.get_node("Row/Value")
    add_child(prog_chip)

    # --- Tombol Berhenti ---
    var quit := _make_tex_button("btn_quit", QUIT_RECT)
    quit.pressed.connect(_open_pause.bind(true))
    add_child(quit)
    var qlabel := UI.fancy_label("Berhenti", 18, Color.WHITE, false, Color("c24a68"), 4)
    _place(qlabel, Vector2(46, 2), Vector2(QUIT_RECT.size.x - 56.0, QUIT_RECT.size.y - 6.0))
    quit.add_child(qlabel)

    var pause_btn := Button.new()
    pause_btn.text = "Jeda"
    UI.style_button(pause_btn, UI.ORANGE, 18, 48)
    pause_btn.position = Vector2(QUIT_RECT.position.x + 6.0, QUIT_RECT.end.y + 6.0)
    pause_btn.size = Vector2(QUIT_RECT.size.x - 12.0, 48)
    pause_btn.focus_mode = Control.FOCUS_NONE
    pause_btn.pressed.connect(_open_pause.bind(false))
    add_child(pause_btn)

    # --- Label VIP (di atas kucing) dan KOMBO ---
    vip_label = UI.fancy_label("VIP", 24, Color("fff1a8"), false, UI.BROWN, 8)
    vip_label.position = Vector2(120, 88)
    vip_label.size = Vector2(300, 36)
    vip_label.pivot_offset = Vector2(150, 18)
    vip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    vip_label.visible = false
    add_child(vip_label)
    combo_label = UI.fancy_label("KOMBO", 34, Color("ffd23f"), false, UI.BROWN, 10)
    combo_label.position = Vector2(60, 395)
    combo_label.size = Vector2(380, 50)
    combo_label.pivot_offset = Vector2(190, 25)
    combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    combo_label.visible = false
    add_child(combo_label)

    # --- Lapisan efek (koin terbang, banner, dll) ---
    fx = Control.new()
    fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(fx)
    fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# ====================================================================
#  Alur: intro shift -> pelanggan masuk -> pesanan muncul
# ====================================================================

func _run_intro() -> void:
    var info: Dictionary = GameState.SHIFTS[GameState.current_shift]
    progress_label.text = "Pelanggan 0/%d" % GameState.shift_target
    if not GameState.tutorial_seen:
        await _show_tutorial()
        if leaving:
            return
    var sub := "%s  •  Target: %d kucing" % [GameState.location_info()["name"], GameState.shift_target]
    if GameState.patience_speed() > 1.0:
        sub += "  •  Kucing makin tidak sabar!"
    await _show_banner("%s dimulai!" % info["name"], sub)
    if leaving:
        return
    _next_customer()


## Panel "Cara Bermain" - tampil otomatis satu kali pada shift pertama.
func _show_tutorial() -> void:
    var p := CafePopup.new()
    add_child(p)
    p.setup("Cara Bermain", UI.ORANGE, "res://assets/cats/cat_orange_happy.png", 760.0)
    Tutorial.fill(p.content)
    await p.closed
    GameState.tutorial_seen = true
    GameState.save_game()


## Panel penjelasan bergambar (lihat scripts/explain.gd). Menunggu sampai pemain menekan OK.
func _show_explanation(title: String) -> void:
    explained = true
    var p := CafePopup.new()
    add_child(p)
    p.setup(title, UI.GREEN, "res://assets/cats/cat_orange_happy.png", 720.0)
    Explain.fill(p.content, q, _make_item_node, ITEM_VARIANTS)
    await p.closed


func _show_banner(title: String, sub: String) -> void:
    var center := CenterContainer.new()
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fx.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", UI.box(UI.CREAM, UI.BROWN, 40, 5, 26))
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.resized.connect(func(): panel.pivot_offset = panel.size / 2.0)
    center.add_child(panel)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    panel.add_child(col)
    col.add_child(UI.label(title, 54))
    col.add_child(UI.label(sub, 26))
    panel.scale = Vector2(0.2, 0.2)
    panel.modulate.a = 0.0
    var t := create_tween().set_parallel(true)
    t.tween_property(panel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(panel, "modulate:a", 1.0, 0.25)
    await t.finished
    await _wait(0.8)
    var t2 := create_tween().set_parallel(true)
    t2.tween_property(panel, "modulate:a", 0.0, 0.3)
    t2.tween_property(panel, "scale", Vector2(1.1, 1.1), 0.3)
    await t2.finished
    center.queue_free()


func _next_customer() -> void:
    if leaving:
        return
    if done >= GameState.shift_target:
        _finish_shift()
        return
    locked = true
    angry_shown = false
    mood_token += 1
    cat_kind = CAT_KINDS.pick_random()
    patience = 100.0
    patience_bar.value = patience
    _update_patience_color()
    progress_label.text = "Pelanggan %d/%d" % [done + 1, GameState.shift_target]
    _clear_plates()
    _fill_shelf([])
    bubble_root.visible = false
    patience_root.visible = false
    mistakes = 0
    explained = false
    is_vip = done >= 1 and randf() < VIP_CHANCE
    q = QuestionGenerator.make(GameState.current_shift, GameState.levels(), GameState.owned_recipes, is_vip)
    patience_drain = 100.0 / clampf(22.0 + 2.2 * float(q["work"]), 28.0, 75.0)
    patience_drain *= GameState.patience_mult() * (1.25 if is_vip else 1.0) * GameState.patience_speed()
    if GameState.relax_mode:
        patience_drain = 0.0
    cat_rect.modulate = VIP_TINT if is_vip else Color.WHITE
    vip_label.visible = false
    _set_cat(true)

    # 1) Kucing berjalan masuk menuju meja kasir
    cat_rect.visible = true
    cat_rect.rotation = 0.0
    cat_rect.scale = Vector2.ONE
    cat_rect.position = Vector2(CAT_OFFSCREEN_X, CAT_HOME.y)
    await _cat_walk_to(CAT_HOME.x, 1.1)
    if leaving:
        return
    Audio.meow("soft")
    await _cat_squash()
    if leaving:
        return

    # 2) Gelembung pesanan + patience meter muncul
    _setup_order()
    if is_vip:
        _show_vip_tag()
    await _show_order()
    if leaving:
        return
    locked = false


func _setup_order() -> void:
    question_label.text = q["text"]
    question_label.visible_ratio = 0.0
    question_label.add_theme_font_size_override("font_size", 21 if q["mode"] == "recipe" else 26)
    _set_feedback(HINT_RECIPE if q["mode"] == "recipe" else HINT_TEXT, HINT_COLOR)
    _build_plates()
    _fill_shelf(q["shelf"])


func _show_order() -> void:
    bubble_root.visible = true
    patience_root.visible = true
    bubble_root.scale = Vector2(0.05, 0.05)
    patience_root.scale = Vector2(0.05, 0.05)
    plates_root.modulate.a = 0.0
    plates_root.position = PLATES_POS + Vector2(0, 30)
    shelf_panel.modulate.a = 0.0
    shelf_panel.position = SHELF_POS + Vector2(0, 40)
    var t := create_tween().set_parallel(true)
    t.tween_property(bubble_root, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(patience_root, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
    t.tween_property(plates_root, "modulate:a", 1.0, 0.35).set_delay(0.2)
    t.tween_property(plates_root, "position:y", PLATES_POS.y, 0.35).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(shelf_panel, "modulate:a", 1.0, 0.35).set_delay(0.3)
    t.tween_property(shelf_panel, "position:y", SHELF_POS.y, 0.35).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    await t.finished
    # teks pesanan "diketik" supaya terasa seperti kucing sedang memesan
    var dur := clampf(float(question_label.text.length()) * 0.014, 0.5, 1.4)
    var t2 := create_tween()
    t2.tween_property(question_label, "visible_ratio", 1.0, dur)
    await t2.finished


func _leave_scene() -> void:
    var t := create_tween().set_parallel(true)
    t.tween_property(bubble_root, "scale", Vector2(0.05, 0.05), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
    t.tween_property(patience_root, "scale", Vector2(0.05, 0.05), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
    t.tween_property(plates_root, "modulate:a", 0.0, 0.25)
    t.tween_property(shelf_panel, "modulate:a", 0.0, 0.25)
    await t.finished
    bubble_root.visible = false
    patience_root.visible = false
    static_tray.visible = true
    await _cat_walk_to(CAT_OFFSCREEN_X, 0.9)


# ====================================================================
#  Animasi kucing
# ====================================================================

func _cat_walk_to(x: float, dur: float) -> void:
    var t := create_tween()
    t.tween_property(cat_rect, "position:x", x, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    var hop := create_tween().set_loops(maxi(1, int(dur / 0.28)))
    hop.tween_property(cat_rect, "position:y", CAT_HOME.y - 16.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    hop.tween_property(cat_rect, "position:y", CAT_HOME.y, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    await t.finished
    if hop.is_valid():
        hop.kill()
    cat_rect.position.y = CAT_HOME.y


func _cat_squash() -> void:
    var t := create_tween()
    t.tween_property(cat_rect, "scale", Vector2(1.08, 0.92), 0.10)
    t.tween_property(cat_rect, "scale", Vector2(0.97, 1.04), 0.10)
    t.tween_property(cat_rect, "scale", Vector2.ONE, 0.10)
    await t.finished


func _cat_purr() -> void:
    cat_rect.rotation = 0.0
    var t := create_tween().set_loops(3)
    t.tween_property(cat_rect, "rotation_degrees", 4.0, 0.1)
    t.tween_property(cat_rect, "rotation_degrees", -4.0, 0.2)
    t.tween_property(cat_rect, "rotation_degrees", 0.0, 0.1)


func _set_cat(happy: bool) -> void:
    var mood := "happy" if happy else "angry"
    cat_rect.texture = load("res://assets/cats/cat_%s_%s.png" % [cat_kind, mood])


func _shake(node: Control, base_x: float, amp: float = 10.0) -> void:
    if shakes.has(node):
        var old: Tween = shakes[node]
        if old and old.is_valid():
            old.kill()
    node.position.x = base_x
    var t := create_tween()
    shakes[node] = t
    for off in [1.0, -1.0, 0.6, -0.6, 0.0]:
        t.tween_property(node, "position:x", base_x + amp * float(off), 0.05)


# ====================================================================
#  Patience meter
# ====================================================================

func _process(_delta: float) -> void:
    _update_drag_highlight()
    if locked:
        return
    patience -= _delta * patience_drain
    patience_bar.value = patience
    _update_patience_color()
    if patience < 30.0 and not angry_shown:
        angry_shown = true
        _set_cat(false)
    if patience <= 0.0:
        _on_timeout()


func _update_patience_color() -> void:
    if patience > 60.0:
        patience_fill.bg_color = Color("7bc67b")
    elif patience > 30.0:
        patience_fill.bg_color = Color("f6c453")
    else:
        patience_fill.bg_color = Color("e8685a")


func _on_timeout() -> void:
    locked = true
    mood_token += 1
    _set_cat(false)
    Audio.meow("sad")
    _set_feedback("Kucing pergi dengan kesal...", BAD_COLOR)
    GameState.record_result(str(q["topic"]), false)
    combo = 0
    done += 1
    _shake(cat_rect, CAT_HOME.x, 14.0)
    await _wait(1.0)
    if leaving:
        return
    # Tunjukkan cara yang benar sebelum kucing berikutnya datang, supaya anak tetap belajar.
    await _show_explanation("Begini Caranya!")
    if leaving:
        return
    await _leave_scene()
    _next_customer()


func _update_drag_highlight() -> void:
    if plates.is_empty():
        return
    var dragging := get_viewport().gui_is_dragging()
    var mp := get_global_mouse_position()
    for p in plates:
        var node: Control = p["node"]
        var hot := dragging and not locked and node.get_global_rect().has_point(mp)
        node.modulate = Color(1.2, 1.12, 0.8) if hot else Color.WHITE


# ====================================================================
#  Piring & rak bahan (drag-and-drop)
# ====================================================================

func _make_item_node(kind: String, variant: int, s: float) -> Control:
    var node: Control
    if kind.begins_with("slice"):
        node = SliceIcon.new(int(kind.substr(5)))
    elif ShopData.is_ingredient(kind):
        node = IngredientIcon.new(kind)
    else:
        var tr := TextureRect.new()
        tr.texture = load("res://assets/food/%s_%d.png" % [kind, variant])
        tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        node = tr
    node.custom_minimum_size = Vector2(s, s)
    node.size = Vector2(s, s)
    node.pivot_offset = Vector2(s, s) / 2.0
    return node


func _shelf_label(kind: String) -> String:
    if SHELF_LABEL.has(kind):
        return SHELF_LABEL[kind]
    return ShopData.ingredient_label(kind)


func _fill_shelf(kinds: Array) -> void:
    for c in shelf_row.get_children():
        shelf_row.remove_child(c)
        c.queue_free()
    if kinds.is_empty():
        return
    var crowded := kinds.size() > 4   # rak resep padat -> dirapatkan supaya muat
    shelf_row.add_theme_constant_override("separation", 12 if crowded else 44)
    for k in kinds:
        var kind: String = k
        var slot := VBoxContainer.new()
        slot.add_theme_constant_override("separation", 0)
        shelf_row.add_child(slot)
        var icon := _make_item_node(kind, 0, 58.0 if kind.begins_with("slice") else 54.0)
        icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        icon.mouse_filter = Control.MOUSE_FILTER_STOP
        icon.mouse_default_cursor_shape = Control.CURSOR_DRAG
        icon.set_drag_forwarding(_shelf_drag.bind(kind), Callable(), Callable())
        icon.mouse_entered.connect(func(): icon.create_tween().tween_property(icon, "scale", Vector2(1.15, 1.15), 0.1))
        icon.mouse_exited.connect(func(): icon.create_tween().tween_property(icon, "scale", Vector2.ONE, 0.1))
        slot.add_child(icon)
        slot.add_child(UI.fancy_label(_shelf_label(kind), 14 if crowded else 19, TEXT_DARK))


func _shelf_drag(_pos: Vector2, kind: String) -> Variant:
    if locked or leaving:
        return null
    var v := randi() % int(ITEM_VARIANTS.get(kind, 1))
    var prev := Control.new()
    var icon := _make_item_node(kind, v, 64.0)
    icon.position = Vector2(-32, -32)
    icon.modulate.a = 0.92
    prev.add_child(icon)
    set_drag_preview(prev)
    return {"kind": kind, "v": v}


func _clear_plates() -> void:
    plates.clear()
    for c in plates_root.get_children():
        plates_root.remove_child(c)
        c.queue_free()


func _build_plates() -> void:
    _clear_plates()
    var n: int = q["plates"]
    static_tray.visible = (n == 1)
    var gap := 12.0
    var pw: float
    var ph: float
    var s: float
    var cap: int
    var tex_name: String
    var is_tray := n == 1
    if n == 1:
        pw = TRAY_RECT.size.x
        ph = TRAY_RECT.size.y
        tex_name = "tray"
        if q["mode"] == "total":
            s = 33.0
            cap = 24
        elif q["mode"] == "recipe":
            s = 44.0
            cap = 10
        else:
            s = 58.0
            cap = 6
    else:
        pw = minf(180.0, (PLATES_SIZE.x - gap * float(n - 1)) / float(n))
        ph = pw * 0.62
        s = clampf(pw * 0.19, 28.0, 46.0)
        cap = 8
        tex_name = "plate_3"
    var total_w := float(n) * pw + float(n - 1) * gap
    var x0 := (PLATES_SIZE.x - total_w) / 2.0
    if is_tray:
        x0 = TRAY_RECT.position.x - PLATES_POS.x
    for i in range(n):
        var plate := TextureRect.new()
        var tex_path := ART + "tray.png" if is_tray else "res://assets/food/%s.png" % tex_name
        plate.texture = load(tex_path)
        plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        plate.stretch_mode = TextureRect.STRETCH_SCALE
        plate.size = Vector2(pw, ph)
        plate.position = Vector2(x0 + float(i) * (pw + gap), (TRAY_RECT.position.y - PLATES_POS.y) if is_tray else (PLATES_SIZE.y - ph) / 2.0 + 4.0)
        plate.pivot_offset = Vector2(pw, ph) / 2.0
        plate.mouse_filter = Control.MOUSE_FILTER_STOP
        plate.set_drag_forwarding(Callable(), _plate_can_drop.bind(i), _plate_drop.bind(i))
        plates_root.add_child(plate)
        var root := Control.new()
        if is_tray:
            root.position = Vector2(pw * 0.10, ph * 0.16)
            root.size = Vector2(pw * 0.80, ph * 0.60)
        else:
            root.position = Vector2(pw * 0.1, ph * 0.12)
            root.size = Vector2(pw * 0.8, ph * 0.7)
        root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        plate.add_child(root)
        plates.append({"node": plate, "root": root, "items": [], "size": s, "cap": cap})


func _slots(n: int, area: Vector2, s: float) -> Array:
    var out: Array = []
    if n <= 0:
        return out
    var stride := s * 0.92
    var cols := mini(maxi(1, int(area.x / stride)), n)
    var rows := ceili(float(n) / float(cols))
    var vstride := stride
    if rows > 1 and float(rows) * stride > area.y:
        vstride = maxf((area.y - s) / float(rows - 1), s * 0.5)
    var idx := 0
    for r in range(rows):
        var in_row := mini(cols, n - idx)
        var row_w := float(in_row - 1) * stride + s
        var rx := (area.x - row_w) / 2.0
        var ry := (area.y - (float(rows - 1) * vstride + s)) / 2.0 + float(r) * vstride
        for c in range(in_row):
            out.append(Vector2(rx + float(c) * stride, ry))
            idx += 1
    return out


func _plate_can_drop(_pos: Vector2, data: Variant, idx: int) -> bool:
    if locked or idx >= plates.size():
        return false
    if not (data is Dictionary) or not data.has("kind"):
        return false
    var items: Array = plates[idx]["items"]
    return items.size() < int(plates[idx]["cap"])


func _plate_drop(_pos: Vector2, data: Variant, idx: int) -> void:
    if _plate_can_drop(_pos, data, idx):
        _add_item(idx, str(data["kind"]), int(data["v"]))


func _add_item(idx: int, kind: String, v: int) -> void:
    var items: Array = plates[idx]["items"]
    items.append({"kind": kind, "v": v})
    Audio.sfx("oven_in", 0.06, -4.0)
    _layout_plate(idx, items.size() - 1)


func _remove_item(idx: int, item_i: int) -> void:
    var items: Array = plates[idx]["items"]
    if item_i < 0 or item_i >= items.size():
        return
    items.remove_at(item_i)
    _layout_plate(idx)


## Mode resep: bahan ditumpuk vertikal dari bawah ke atas (tampak samping), seperti burger simulator.
func _layout_stack(i: int, pop_idx: int) -> void:
    var p: Dictionary = plates[i]
    var root: Control = p["root"]
    var items: Array = p["items"]
    var y := root.size.y + 6.0
    for k in range(items.size()):
        var node := LayerIcon.new(str(items[k]["kind"]))
        y -= node.size.y
        node.position = Vector2((root.size.x - node.size.x) / 2.0, y)
        y += node.size.y * 0.22      # lapisan berikutnya sedikit menimpa lapisan ini
        node.mouse_filter = Control.MOUSE_FILTER_PASS
        node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
        node.gui_input.connect(_on_plate_item_input.bind(i, k))
        root.add_child(node)
        if k == pop_idx:
            var final_y := node.position.y
            node.position.y = final_y - 70.0
            node.modulate.a = 0.0
            var t := node.create_tween().set_parallel(true)
            t.tween_property(node, "position:y", final_y, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
            t.tween_property(node, "modulate:a", 1.0, 0.1)


func _layout_plate(i: int, pop_idx: int = -1) -> void:
    var p: Dictionary = plates[i]
    var root: Control = p["root"]
    for c in root.get_children():
        root.remove_child(c)
        c.queue_free()
    if q["mode"] == "recipe":
        _layout_stack(i, pop_idx)
        return
    var items: Array = p["items"]
    var s: float = p["size"]
    var slots: Array = _slots(items.size(), root.size, s)
    for k in range(items.size()):
        var it: Dictionary = items[k]
        var node := _make_item_node(str(it["kind"]), int(it["v"]), s)
        node.position = slots[k]
        node.mouse_filter = Control.MOUSE_FILTER_PASS
        node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
        node.gui_input.connect(_on_plate_item_input.bind(i, k))
        root.add_child(node)
        if k == pop_idx:
            node.scale = Vector2(0.3, 0.3)
            node.create_tween().tween_property(node, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_plate_item_input(event: InputEvent, plate_i: int, item_i: int) -> void:
    if locked:
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _remove_item(plate_i, item_i)


func _on_reset_plates() -> void:
    if locked:
        return
    for i in range(plates.size()):
        var items: Array = plates[i]["items"]
        items.clear()
        _layout_plate(i)


# ====================================================================
#  Validasi: tombol Sajikan!
# ====================================================================

## Mengembalikan "" bila pesanan benar, selain itu kode kesalahan.
func _check_plates() -> String:
    var total := 0
    for p in plates:
        var items: Array = p["items"]
        total += items.size()
    if total == 0:
        return "empty"
    if q["mode"] == "recipe":
        return "" if _recipe_mismatch() == -2 else "order"
    var want: String = q["kind"]
    for p in plates:
        var items: Array = p["items"]
        for it in items:
            if str(it["kind"]) != want:
                return "kind"
    var target: int = q["target"]
    for p in plates:
        var items: Array = p["items"]
        if items.size() != target:
            return "count"
    return ""


## Bandingkan susunan dengan urutan resep: -2 = persis, -1 = urutan benar tapi jumlah kurang/lebih,
## >= 0 = indeks langkah pertama yang salah.
func _recipe_mismatch() -> int:
    var seq: Array = q["sequence"]
    var items: Array = plates[0]["items"]
    for i in range(mini(seq.size(), items.size())):
        if str(items[i]["kind"]) != str(seq[i]):
            return i
    if items.size() != seq.size():
        return -1
    return -2


func _recipe_hint() -> String:
    var seq: Array = q["sequence"]
    var items: Array = plates[0]["items"]
    var bad := _recipe_mismatch()
    if bad >= 0:
        return "Hmph! Lapisan ke-%d belum benar. Cek lagi urutan resepnya!" % (bad + 1)
    if items.size() < seq.size():
        return "Hmph! Baru %d dari %d bahan. Resepnya belum lengkap!" % [items.size(), seq.size()]
    return "Hmph! Bahannya kelebihan. Resepnya butuh %d bahan." % seq.size()


## Petunjuk salah yang spesifik. Kesalahan pertama: arah saja (kurang / lebih).
## Kesalahan kedua dst: selisih persisnya, supaya anak belajar menghitung, bukan menebak.
func _count_hint() -> String:
    var target: int = q["target"]
    var exact := mistakes >= 2
    if q["mode"] == "groups" or q["mode"] == "share":
        var counts: Array = []
        for p in plates:
            counts.append((p["items"] as Array).size())
        if q["mode"] == "share":
            var first: int = counts[0]
            for i in range(counts.size()):
                if counts[i] != first:
                    return "Hmph! Belum dibagi rata. Piring ke-1 isi %d, piring ke-%d isi %d." % [first, i + 1, counts[i]]
            return "Hmph! Sudah rata, tapi jumlahnya belum pas. Bagi %d bahan untuk %d kucing!" % [int(q["work"]), plates.size()]
        for i in range(counts.size()):
            if counts[i] != target:
                if exact:
                    return "Hmph! Piring ke-%d isinya %d, harusnya %d." % [i + 1, counts[i], target]
                return "Hmph! Ada piring yang jumlahnya belum pas. Cek tiap piring!"
    var n: int = (plates[0]["items"] as Array).size()
    var diff := absi(n - target)
    if n < target:
        return ("Hmph! Masih kurang %d lagi." % diff) if exact else "Hmph! Masih kurang dari yang kupesan."
    return ("Hmph! Kelebihan %d." % diff) if exact else "Hmph! Terlalu banyak! Hitung lagi ya."


func _on_serve() -> void:
    if locked:
        return
    var code := _check_plates()
    if code == "":
        _serve_success()
    elif code == "empty":
        _set_feedback("Piringnya masih kosong!", BAD_COLOR)
        _shake(plates_root, PLATES_POS.x, 8.0)
    else:
        _serve_fail(code)


func _serve_fail(code: String) -> void:
    Audio.meow("sad")
    mistakes += 1
    combo = 0
    if not GameState.relax_mode:
        patience = maxf(0.0, patience - WRONG_PENALTY)
    patience_bar.value = patience
    _update_patience_color()
    _set_cat(false)
    var msg := _count_hint()
    if q["mode"] == "recipe":
        msg = _recipe_hint()
    elif code == "kind":
        msg = "Hmph! Bahan atau ukurannya salah. Baca pesanannya lagi!"
    _set_feedback(msg, BAD_COLOR)
    if mistakes >= EXPLAIN_AFTER_MISTAKES and not explained:
        # Kesabaran berhenti selama penjelasan dibuka; setelah ditutup, pemain memperbaiki piringnya sendiri.
        locked = true
        await _show_explanation("Yuk, Kita Hitung Bersama!")
        if leaving:
            return
        locked = false
        _set_feedback("Sekarang coba lagi, kamu pasti bisa!", TEXT_DARK)
    _shake(cat_rect, CAT_HOME.x, 12.0)
    _shake(bubble_root, 0.0, 8.0)
    var flash := create_tween()
    flash.tween_property(patience_root, "modulate", Color(1.0, 0.55, 0.55), 0.1)
    flash.tween_property(patience_root, "modulate", Color.WHITE, 0.3)
    mood_token += 1
    var tok := mood_token
    await _wait(1.3)
    if tok == mood_token and not locked and not leaving and patience > 35.0:
        _set_cat(true)


func _serve_success() -> void:
    locked = true
    mood_token += 1
    var first_try := mistakes == 0
    var base := maxi(5, 10 + int(patience / 10.0) - MISTAKE_COIN_COST * mistakes)
    var reward := base + int(q.get("bonus", 0)) + GameState.coin_bonus()
    if first_try:
        combo += 1
        perfect += 1
        reward += mini(combo - 1, 5) * 2      # bonus kombo: +2 koin per kemenangan beruntun (maks +10)
    else:
        combo = 0
    if is_vip:
        reward *= 2
    if GameState.relax_mode:
        reward = maxi(1, int(round(float(reward) * RELAX_COIN_MULT)))
    var star_gain := 1 + (GameState.rep_bonus() if first_try else 0)
    GameState.add_reward(reward, star_gain)
    GameState.record_result(str(q["topic"]), first_try)
    served += 1
    done += 1
    if combo >= 2:
        _show_combo(combo)
    _set_cat(true)
    _set_feedback("Purr~ %s. Benar!" % q["solution"], GOOD_COLOR)
    _cat_purr()
    Audio.meow("happy")

    # Kucing memakan kue di piring
    await _eat_items()
    if leaving:
        return

    # Hadiah: koin + poin reputasi terbang ke bar atas
    _reward_effects(reward)
    await _wait(1.3)
    if leaving:
        return
    await _leave_scene()
    _next_customer()


func _eat_items() -> void:
    var mouth := cat_rect.global_position + CAT_SIZE * Vector2(0.5, 0.5)
    var nodes: Array = []
    for p in plates:
        var root: Control = p["root"]
        for c in root.get_children():
            nodes.append(c)
    if nodes.is_empty():
        return
    var t := create_tween().set_parallel(true)
    for i in range(nodes.size()):
        var n: Control = nodes[i]
        var d := minf(float(i) * 0.035, 0.7)
        var dest := mouth - n.size / 2.0
        t.tween_property(n, "global_position", dest, 0.4).set_delay(d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        t.tween_property(n, "scale", Vector2(0.2, 0.2), 0.4).set_delay(d)
        t.tween_property(n, "modulate:a", 0.0, 0.15).set_delay(d + 0.28)
    await t.finished
    # kucing mengunyah sebentar
    var chew := create_tween().set_loops(2)
    chew.tween_property(cat_rect, "scale", Vector2(1.04, 0.96), 0.08)
    chew.tween_property(cat_rect, "scale", Vector2.ONE, 0.08)


func _reward_effects(reward: int) -> void:
    Audio.sfx("coins", 0.0, -3.0)
    var from := cat_rect.global_position + CAT_SIZE * Vector2(0.5, 0.4)
    var coin_to := coin_chip.global_position + coin_chip.size / 2.0
    var star_to := star_chip.global_position + star_chip.size / 2.0
    var n_coins := clampi(int(float(reward) / 4.0), 3, 7)
    for i in range(n_coins):
        _fly_icon("coin", from, coin_to, 0.08 * float(i), func():
            UI.set_chip_value(coin_chip, GameState.coins, "Koin")
            _bump(coin_chip))
    _fly_icon("star", from, star_to, 0.08 * float(n_coins) + 0.1, func():
        UI.set_chip_value(star_chip, GameState.stars, "Reputasi")
        _bump(star_chip))
    # teks +koin melayang
    var plus := UI.label("+%d koin" % reward, 40, Color("ffd23f"))
    plus.add_theme_color_override("font_outline_color", UI.BROWN)
    plus.add_theme_constant_override("outline_size", 10)
    fx.add_child(plus)
    plus.global_position = from + Vector2(-60, -90)
    var t := create_tween().set_parallel(true)
    t.tween_property(plus, "global_position:y", plus.global_position.y - 60.0, 1.0)
    t.tween_property(plus, "modulate:a", 0.0, 0.4).set_delay(0.7)
    t.chain().tween_callback(plus.queue_free)
    # hati kecil (purr)
    for i in range(3):
        var h := StatIcon.new()
        h.kind = "heart"
        h.size = Vector2(30, 30)
        fx.add_child(h)
        h.global_position = from + Vector2(-70.0 + 70.0 * float(i), -20.0)
        var ht := create_tween().set_parallel(true)
        ht.tween_property(h, "global_position:y", h.global_position.y - 80.0, 0.9).set_delay(0.1 * float(i))
        ht.tween_property(h, "modulate:a", 0.0, 0.4).set_delay(0.5 + 0.1 * float(i))
        ht.chain().tween_callback(h.queue_free)


func _fly_icon(kind: String, from: Vector2, to: Vector2, delay: float, on_arrive: Callable) -> void:
    var ic := StatIcon.new()
    ic.kind = kind
    ic.size = Vector2(36, 36)
    ic.pivot_offset = Vector2(18, 18)
    fx.add_child(ic)
    ic.global_position = from - Vector2(18, 18)
    ic.scale = Vector2(0.3, 0.3)
    ic.modulate.a = 0.0
    var t := create_tween()
    t.tween_interval(delay)
    t.tween_property(ic, "modulate:a", 1.0, 0.05)
    t.tween_property(ic, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(ic, "global_position", to - Vector2(18, 18), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    t.tween_callback(func():
        on_arrive.call()
        ic.queue_free())


func _bump(chip: Control) -> void:
    chip.pivot_offset = chip.size / 2.0
    var t := create_tween()
    t.tween_property(chip, "scale", Vector2(1.18, 1.18), 0.08)
    t.tween_property(chip, "scale", Vector2.ONE, 0.12)


# ====================================================================
#  Util
# ====================================================================

func _set_feedback(text: String, color: Color) -> void:
    feedback.text = text
    feedback.add_theme_color_override("font_color", color)


func _wait(sec: float) -> void:
    var t := Timer.new()
    t.one_shot = true
    add_child(t)
    t.start(sec)
    await t.timeout
    t.queue_free()


func _finish_shift() -> void:
    locked = true
    leaving = true
    GameState.finish_shift(served, perfect)
    GameState.go_to("res://scenes/summary.tscn")


## Panel jeda / konfirmasi berhenti. Seluruh permainan (kesabaran, animasi) berhenti selama panel terbuka.
func _open_pause(confirm_quit: bool) -> void:
    if leaving or pause_layer != null:
        return
    get_tree().paused = true
    pause_layer = PauseLayer.new()
    pause_layer.on_escape = _close_pause
    pause_layer.color = Color(0.25, 0.12, 0.05, 0.7)
    pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(pause_layer)
    pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center := CenterContainer.new()
    pause_layer.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", UI.box(UI.CREAM, UI.BROWN, 40, 5, 26))
    center.add_child(panel)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 14)
    panel.add_child(col)
    col.add_child(UI.label("Berhenti main?" if confirm_quit else "Dijeda", 42))
    if confirm_quit:
        col.add_child(UI.label("Koin tetap tersimpan, tapi shift ini diulang dari awal.", 20))
    var resume := Button.new()
    resume.text = "Lanjut Main"
    UI.style_button(resume, UI.GREEN, 26, 56)
    resume.pressed.connect(_close_pause)
    col.add_child(resume)
    var out := Button.new()
    out.text = "Ya, Keluar" if confirm_quit else "Ke Menu Utama"
    UI.style_button(out, UI.PINK, 22, 50)
    # dari panel jeda, keluar tetap dikonfirmasi dulu
    out.pressed.connect(_on_quit if confirm_quit else func():
        _close_pause()
        _open_pause(true))
    col.add_child(out)


func _close_pause() -> void:
    if pause_layer != null:
        remove_child(pause_layer)
        pause_layer.queue_free()
        pause_layer = null
    get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _open_pause(false)


func _exit_tree() -> void:
    get_tree().paused = false


func _on_quit() -> void:
    _close_pause()
    locked = true
    leaving = true
    GameState.save_game()
    GameState.go_to("res://scenes/main_menu.tscn")


# ====================================================================
#  Pelanggan VIP & kombo
# ====================================================================

func _show_vip_tag() -> void:
    vip_label.text = "VIP  x2 koin!"
    vip_label.visible = true
    vip_label.modulate.a = 0.0
    vip_label.scale = Vector2(0.4, 0.4)
    var t := create_tween().set_parallel(true)
    t.tween_property(vip_label, "modulate:a", 1.0, 0.25)
    t.tween_property(vip_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_combo(n: int) -> void:
    combo_label.text = "KOMBO x%d!" % n
    combo_label.visible = true
    combo_label.modulate.a = 1.0
    combo_label.scale = Vector2(0.5, 0.5)
    var t := create_tween()
    t.tween_property(combo_label, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(combo_label, "scale", Vector2.ONE, 0.1)
    t.tween_interval(1.1)
    t.tween_property(combo_label, "modulate:a", 0.0, 0.3)
    t.tween_callback(func(): combo_label.visible = false)
