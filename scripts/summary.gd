extends Control
## Layar Tutup Shift (End of Day Summary).

const UI := preload("res://scripts/ui_style.gd")


func _ready() -> void:
    UI.add_background(self, 0.55)

    var center := CenterContainer.new()
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", UI.box(UI.CREAM, UI.BROWN, 48, 5, 28))
    panel.custom_minimum_size = Vector2(560, 0)
    center.add_child(panel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 14)
    panel.add_child(col)

    var info: Dictionary = GameState.SHIFTS[GameState.current_shift]
    col.add_child(UI.label("Shift Selesai!", 46))
    col.add_child(UI.label(info["name"], 24))

    var served := GameState.shift_served
    var target := GameState.shift_target
    var note := "Kerja bagus!"
    if served == target:
        note = "Sempurna! Semua kucing puas."
    elif served == 0:
        note = "Tidak apa-apa, coba lagi ya!"
    col.add_child(UI.label(note, 22))

    var stats := VBoxContainer.new()
    stats.add_theme_constant_override("separation", 8)
    col.add_child(stats)
    stats.add_child(UI.label("Kucing terlayani: %d / %d" % [served, target], 26))
    stats.add_child(UI.stat_chip("coin", GameState.shift_coins, "Koin didapat"))
    stats.add_child(UI.stat_chip("star", GameState.shift_stars, "Reputasi didapat"))
    for c in stats.get_children():
        if c is PanelContainer:
            c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

    var next := Button.new()
    next.text = "LANJUT SHIFT BERIKUTNYA"
    UI.style_button(next, UI.ORANGE, 26, 64)
    next.pressed.connect(func(): GameState.go_to("res://scenes/shift_select.tscn"))
    col.add_child(next)

    var shop := Button.new()
    shop.text = "BELANJA DEKORASI"
    UI.style_button(shop, UI.GREEN, 24, 56)
    shop.pressed.connect(func(): GameState.go_to("res://scenes/shop.tscn"))
    col.add_child(shop)

    var menu := Button.new()
    menu.text = "MENU UTAMA"
    UI.style_button(menu, UI.PINK, 20, 48)
    menu.pressed.connect(func(): GameState.go_to("res://scenes/main_menu.tscn"))
    col.add_child(menu)
