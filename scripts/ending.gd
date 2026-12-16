extends Control
## Layar ending SEMENTARA: tampil setelah Shift Sore di lokasi terakhir selesai dengan lulus.
## Berisi ucapan selamat, ringkasan perjalanan, kucing-kucing yang melompat, dan konfeti.
## Ganti isi skrip ini (atau scene-nya) kalau ending final sudah siap.

const UI := preload("res://scripts/ui_style.gd")
const CATS := ["orange", "calico", "white"]

var _alive := true


func _ready() -> void:
    UI.add_background(self, 0.0, str(GameState.location_info(GameState.LOCATIONS.size() - 1)["bg"]))
    var shade := ColorRect.new()
    shade.color = Color(0.25, 0.12, 0.05, 0.45)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    _build_confetti()
    var cats := _build_cats()
    var panel := _build_panel()

    # animasi masuk
    panel.modulate.a = 0.0
    panel.scale = Vector2(0.9, 0.9)
    var t := create_tween().set_parallel(true)
    t.tween_property(panel, "modulate:a", 1.0, 0.6)
    t.tween_property(panel, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    for c in cats:
        c.modulate.a = 0.0
        create_tween().tween_property(c, "modulate:a", 1.0, 0.8).set_delay(0.4)

    await get_tree().create_timer(0.4).timeout
    Audio.meow("happy")
    await get_tree().create_timer(0.35).timeout
    Audio.sfx("coins", 0.0, -3.0)


func _exit_tree() -> void:
    _alive = false


func _build_panel() -> PanelContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", UI.box(UI.CREAM, UI.BROWN, 32, 5, 28))
    add_child(panel)
    panel.custom_minimum_size = Vector2(820, 0)
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    panel.position = Vector2(640.0 - 410.0, 28.0)
    panel.size = Vector2(820, 380)
    panel.pivot_offset = Vector2(410, 190)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 12)
    panel.add_child(col)

    col.add_child(UI.fancy_label("TAMAT!", 64, Color("e07a1f"), false, UI.CREAM, 10))
    col.add_child(UI.fancy_label("Selamat, Koki Kucing!", 30, UI.BROWN))
    var msg := UI.label("Kamu sudah menamatkan semua shift di semua kafe. Para kucing kenyang dan senang berkat hitunganmu yang jitu. Terima kasih sudah bermain!", 22)
    msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    msg.custom_minimum_size.x = 740
    col.add_child(msg)

    var stats := HBoxContainer.new()
    stats.alignment = BoxContainer.ALIGNMENT_CENTER
    stats.add_theme_constant_override("separation", 48)
    col.add_child(stats)
    stats.add_child(_stat("Koin", str(GameState.coins)))
    stats.add_child(_stat("Reputasi", str(GameState.stars)))
    stats.add_child(_stat("Lokasi", "%d / %d" % [GameState.LOCATIONS.size(), GameState.LOCATIONS.size()]))

    var note := UI.label("(Ending sementara - akhir cerita lengkap menyusul!)", 16, UI.BROWN.lightened(0.35))
    col.add_child(note)

    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 24)
    col.add_child(row)
    var again := Button.new()
    again.text = "Main Lagi"
    UI.style_button(again, UI.GREEN, 24, 58)
    again.custom_minimum_size.x = 240
    again.focus_mode = Control.FOCUS_NONE
    again.pressed.connect(_on_again)
    row.add_child(again)
    var menu := Button.new()
    menu.text = "Menu Utama"
    UI.style_button(menu, UI.ORANGE, 24, 58)
    menu.custom_minimum_size.x = 240
    menu.focus_mode = Control.FOCUS_NONE
    menu.pressed.connect(_on_menu)
    row.add_child(menu)
    return panel


func _stat(title: String, value: String) -> VBoxContainer:
    var v := VBoxContainer.new()
    v.add_child(UI.fancy_label(value, 36, UI.BROWN))
    v.add_child(UI.label(title, 18, UI.BROWN.lightened(0.25)))
    return v


func _build_cats() -> Array:
    var out := []
    for i in range(CATS.size()):
        var rect := TextureRect.new()
        rect.texture = load("res://assets/cats/cat_%s_happy.png" % CATS[i])
        rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
        rect.size = Vector2(170, 170)
        rect.position = Vector2(300.0 + 340.0 * float(i) - 85.0, 520.0)
        add_child(rect)
        var base_y := rect.position.y
        var hop := create_tween().set_loops()
        hop.tween_interval(0.25 * float(i))
        hop.tween_property(rect, "position:y", base_y - 22.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        hop.tween_property(rect, "position:y", base_y, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
        hop.tween_interval(0.6)
        out.append(rect)
    return out


## Konfeti sederhana: kotak kecil berwarna jatuh berulang.
func _build_confetti() -> void:
    var colors := [Color("f6a54f"), Color("f7a8b8"), Color("8fd18a"), Color("fff1a8"), Color("ffffff")]
    for i in range(36):
        var c := ColorRect.new()
        c.color = colors[i % colors.size()]
        c.size = Vector2(randf_range(8, 14), randf_range(8, 14))
        c.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(c)
        _drop(c, randf_range(0.0, 3.0))


func _drop(c: ColorRect, delay: float) -> void:
    if not _alive:
        return
    c.position = Vector2(randf_range(0, 1280), -30)
    c.rotation = randf_range(0, TAU)
    var dur := randf_range(3.0, 5.5)
    var t := create_tween().set_parallel(true)
    t.tween_property(c, "position:y", 720.0, dur).set_delay(delay)
    t.tween_property(c, "position:x", c.position.x + randf_range(-80, 80), dur).set_delay(delay)
    t.tween_property(c, "rotation", c.rotation + randf_range(-6, 6), dur).set_delay(delay)
    t.finished.connect(func(): _drop(c, 0.0))


func _on_again() -> void:
    # Mulai dari Kafe Kota lagi; progres, koin, dan resep tetap tersimpan.
    GameState.current_location = 0
    GameState.save_game()
    GameState.go_to("res://scenes/shift_select.tscn")


func _on_menu() -> void:
    GameState.go_to("res://scenes/main_menu.tscn")
