extends Control
## Popup bergaya kafe: panel krem, judul pita berwarna, kucing mengintip dari atas, tombol X.
## Pakai: var p = CafePopup.new(); parent.add_child(p); p.setup(...); lalu isi p.content.

signal closed

const UI := preload("res://scripts/ui_style.gd")
const StatIcon := preload("res://scripts/stat_icon.gd")

var content: VBoxContainer
var _holder: Control
var _panel: PanelContainer
var _close_btn: Button
var _closing := false


func setup(title: String, accent: Color, cat_path: String, width: float = 640.0) -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var dim := ColorRect.new()
    dim.color = Color(0.25, 0.12, 0.05, 0.55)
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.gui_input.connect(func(ev: InputEvent):
        var mb := ev as InputEventMouseButton
        if mb != null and mb.pressed:
            close()
    )

    var center := CenterContainer.new()
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    _holder = Control.new()
    _holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    center.add_child(_holder)

    # Kucing mengintip (digambar di belakang panel)
    var cat := TextureRect.new()
    cat.texture = load(cat_path)
    cat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    cat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cat.size = Vector2(140, 140)
    cat.position = Vector2(-4, -86)
    _holder.add_child(cat)

    _panel = PanelContainer.new()
    _panel.add_theme_stylebox_override("panel", UI.box(UI.CREAM, UI.BROWN, 44, 5, 26))
    _panel.custom_minimum_size = Vector2(width, 0)
    _holder.add_child(_panel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 16)
    _panel.add_child(col)

    col.add_child(_make_header(title, accent))

    content = VBoxContainer.new()
    content.add_theme_constant_override("separation", 12)
    col.add_child(content)

    var ok := Button.new()
    ok.text = "OK"
    UI.style_button(ok, accent, 28, 56)
    ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    ok.custom_minimum_size.x = 200
    ok.pressed.connect(close)
    col.add_child(ok)

    _close_btn = Button.new()
    _close_btn.text = "X"
    UI.style_button(_close_btn, UI.PINK, 24, 48)
    _close_btn.custom_minimum_size.x = 48
    _close_btn.pressed.connect(close)
    _holder.add_child(_close_btn)

    # Animasi masuk (tunggu layout selesai dulu)
    _holder.modulate.a = 0.0
    await get_tree().process_frame
    await get_tree().process_frame
    _holder.custom_minimum_size = _panel.size
    _holder.pivot_offset = _panel.size / 2.0
    _close_btn.size = Vector2(48, 48)
    _close_btn.position = Vector2(_panel.size.x - 36, -20)
    _holder.scale = Vector2(0.85, 0.85)
    var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    t.tween_property(_holder, "scale", Vector2.ONE, 0.35)
    t.tween_property(_holder, "modulate:a", 1.0, 0.2)


func _make_header(title: String, accent: Color) -> Control:
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 14)
    row.add_child(_paw())

    var st := UI.box(accent, UI.BROWN, 30, 4, 8)
    st.content_margin_left = 34
    st.content_margin_right = 34
    var pill := PanelContainer.new()
    pill.add_theme_stylebox_override("panel", st)
    var l := UI.label(title, 38, Color.WHITE)
    l.add_theme_color_override("font_outline_color", UI.BROWN)
    l.add_theme_constant_override("outline_size", 10)
    pill.add_child(l)
    row.add_child(pill)

    row.add_child(_paw())
    return row


func _paw() -> Control:
    var p = StatIcon.new()
    p.kind = "paw"
    p.custom_minimum_size = Vector2(36, 36)
    return p


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        close()


func close() -> void:
    if _closing:
        return
    _closing = true
    var t := create_tween().set_parallel(true)
    t.tween_property(_holder, "scale", Vector2(0.92, 0.92), 0.12)
    t.tween_property(self, "modulate:a", 0.0, 0.12)
    await t.finished
    closed.emit()
    queue_free()
