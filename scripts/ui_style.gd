extends RefCounted
## Helper gaya UI (warna, tombol, panel, label) supaya semua layar konsisten.
## Pemakaian: const UI := preload("res://scripts/ui_style.gd")

const CREAM := Color("fff4df")
const BROWN := Color("6b4226")
const ORANGE := Color("f6a54f")
const GREEN := Color("8fd18a")
const PINK := Color("f7a8b8")
const SAND := Color("f3e3c3")

const BG_TEX := "res://assets/ui/title_bg.png"
const StatIcon := preload("res://scripts/stat_icon.gd")


static func box(bg: Color, border: Color = BROWN, radius: int = 24, border_w: int = 4, margin: int = 14) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(border_w)
    s.set_corner_radius_all(radius)
    s.set_content_margin_all(margin)
    s.shadow_color = Color(0, 0, 0, 0.18)
    s.shadow_size = 6
    s.shadow_offset = Vector2(0, 4)
    return s


static func label(text: String, font_size: int = 22, color: Color = BROWN) -> Label:
    var l := Label.new()
    l.text = text
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    return l


static func style_button(b: Button, base: Color, font_size: int = 28, min_h: int = 64) -> void:
    b.add_theme_stylebox_override("normal", box(base, BROWN, 22, 4, 10))
    b.add_theme_stylebox_override("hover", box(base.lightened(0.15), BROWN, 22, 4, 10))
    b.add_theme_stylebox_override("pressed", box(base.darkened(0.12), BROWN, 22, 4, 10))
    b.add_theme_stylebox_override("disabled", box(base.darkened(0.2), BROWN.lightened(0.5), 22, 4, 10))
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        b.add_theme_color_override(c, BROWN)
    b.add_theme_color_override("font_disabled_color", BROWN.lightened(0.5))
    b.add_theme_font_size_override("font_size", font_size)
    b.custom_minimum_size.y = min_h
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.resized.connect(func():
        b.pivot_offset = b.size / 2.0
    )
    b.mouse_entered.connect(func():
        if not b.disabled:
            b.create_tween().tween_property(b, "scale", Vector2(1.05, 1.05), 0.1)
    )
    b.mouse_exited.connect(func():
        b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1)
    )


## Latar belakang kafe. dim > 0 menambahkan lapisan krem transparan di atasnya.
static func add_background(parent: Control, dim: float = 0.0, tex_path: String = BG_TEX) -> void:
    var tex := TextureRect.new()
    tex.texture = load(tex_path)
    tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(tex)
    tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if dim > 0.0:
        var r := ColorRect.new()
        r.color = Color(1.0, 0.95, 0.85, dim)
        r.mouse_filter = Control.MOUSE_FILTER_IGNORE
        parent.add_child(r)
        r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Chip statistik: ikon + angka + keterangan, mis. "250 Koin". Label angka bernama "Value".
static func stat_chip(kind: String, value: int, suffix: String) -> PanelContainer:
    var chip := PanelContainer.new()
    chip.add_theme_stylebox_override("panel", box(Color.WHITE, BROWN, 18, 3, 6))
    var row := HBoxContainer.new()
    row.name = "Row"
    row.add_theme_constant_override("separation", 8)
    chip.add_child(row)
    var icon = StatIcon.new()
    icon.kind = kind
    row.add_child(icon)
    var v := label("%d %s" % [value, suffix], 22)
    v.name = "Value"
    row.add_child(v)
    return chip


static func set_chip_value(chip: PanelContainer, value: int, suffix: String) -> void:
    var v: Label = chip.get_node("Row/Value")
    v.text = "%d %s" % [value, suffix]
    fit_label_width(v)


## Kecilkan font label (sampai min_size) supaya teks muat di lebar maksimum yang disimpan
## di meta "max_w" (dan ukuran font dasar di meta "base_size"). Dipakai chip atas agar
## teks tidak keluar dari bingkai saat angkanya bertambah panjang.
static func fit_label_width(l: Label, min_size: int = 11) -> void:
    if not l.has_meta("max_w"):
        return
    var max_w: float = l.get_meta("max_w")
    var base: int = l.get_meta("base_size")
    var font: Font = l.get_theme_font("font")
    var size := base
    while size > min_size and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
        size -= 1
    l.add_theme_font_size_override("font_size", size)


## Tekstur lingkaran (untuk gagang slider).
static func circle_texture(d: int, fill: Color, border: Color, border_w: float = 3.0) -> ImageTexture:
    var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
    var c := Vector2(d, d) / 2.0 - Vector2(0.5, 0.5)
    var r := d / 2.0 - 0.5
    for y in range(d):
        for x in range(d):
            var dist := Vector2(x, y).distance_to(c)
            var col := Color(0, 0, 0, 0)
            if dist <= r - border_w:
                col = fill
            elif dist <= r + 0.5:
                col = border
                col.a = clampf(r + 0.5 - dist, 0.0, 1.0)
            img.set_pixel(x, y, col)
    return ImageTexture.create_from_image(img)


# ====================================================================
#  Helper gaya layar game (tampilan "kafe kucing" bergaya ilustrasi)
# ====================================================================

const ART := "res://assets/ui/game/"


## Font tebal (dan miring bila italic) dari font bawaan proyek.
static func bold_font(italic: bool = false, embolden: float = 0.55) -> FontVariation:
    var f := FontVariation.new()
    f.base_font = ThemeDB.fallback_font
    f.variation_embolden = embolden
    if italic:
        f.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.22, 1.0), Vector2.ZERO)
    return f


## Label tebal dengan opsi miring dan garis tepi.
static func fancy_label(text: String, font_size: int = 24, color: Color = BROWN, italic: bool = false, outline: Color = Color(0, 0, 0, 0), outline_size: int = 0) -> Label:
    var l := Label.new()
    l.text = text
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.add_theme_font_override("font", bold_font(italic, 0.3 if italic else 0.55))
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    if outline_size > 0:
        l.add_theme_color_override("font_outline_color", outline)
        l.add_theme_constant_override("outline_size", outline_size)
    return l


## StyleBoxTexture 9-patch. margins = (kiri, atas, kanan, bawah) gambar; content = margin isi.
static func tex_box(path: String, margins: Vector4, content: Vector4 = Vector4.ZERO) -> StyleBoxTexture:
    var sb := StyleBoxTexture.new()
    sb.texture = load(path)
    sb.texture_margin_left = margins.x
    sb.texture_margin_top = margins.y
    sb.texture_margin_right = margins.z
    sb.texture_margin_bottom = margins.w
    sb.content_margin_left = content.x
    sb.content_margin_top = content.y
    sb.content_margin_right = content.z
    sb.content_margin_bottom = content.w
    return sb


## Tombol bergambar. prefix: "btn_green", "btn_pink_big", dst. (varian _hover, _press, _off).
static func art_button(b: Button, prefix: String, font_size: int, margins: Vector4, content: Vector4, font_color: Color = Color.WHITE, outline: Color = Color(0.2, 0.45, 0.14), outline_size: int = 6) -> void:
    var suffix := {"normal": "", "hover": "_hover", "pressed": "_press", "disabled": "_off"}
    for state in suffix:
        b.add_theme_stylebox_override(state, tex_box(ART + prefix + suffix[state] + ".png", margins, content))
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.add_theme_font_override("font", bold_font())
    b.add_theme_font_size_override("font_size", font_size)
    for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        b.add_theme_color_override(c, font_color)
    b.add_theme_color_override("font_disabled_color", Color(font_color.r, font_color.g, font_color.b, 0.75))
    b.add_theme_color_override("font_outline_color", outline)
    b.add_theme_constant_override("outline_size", outline_size)
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.resized.connect(func():
        b.pivot_offset = b.size / 2.0
    )
    b.mouse_entered.connect(func():
        if not b.disabled:
            b.create_tween().tween_property(b, "scale", Vector2(1.04, 1.04), 0.1)
    )
    b.mouse_exited.connect(func():
        b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1)
    )


## Menaruh ikon (StatIcon) sebagai anak tombol, di sisi kiri dan rata tengah secara vertikal.
static func button_icon(b: Button, kind: String, size: float, x: float, color: Color = Color.WHITE) -> void:
    var ic = StatIcon.new()
    ic.kind = kind
    ic.color = color
    ic.custom_minimum_size = Vector2(size, size)
    ic.size = Vector2(size, size)
    ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
    b.add_child(ic)
    ic.position = Vector2(x, 0)
    var place := func():
        ic.position.y = (b.size.y - 8.0 - size) / 2.0
    b.resized.connect(place)
    place.call()
