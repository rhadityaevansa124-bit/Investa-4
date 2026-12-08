extends Control
## Toko Kafe (placeholder): nanti berisi dekorasi dan resep baru.

const UI := preload("res://scripts/ui_style.gd")


func _ready() -> void:
    UI.add_background(self, 0.55)

    var center := CenterContainer.new()
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", UI.box(UI.CREAM, UI.BROWN, 48, 5, 28))
    panel.custom_minimum_size = Vector2(520, 0)
    center.add_child(panel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 16)
    panel.add_child(col)

    col.add_child(UI.label("Toko Kafe", 48))

    var coins := UI.stat_chip("coin", GameState.coins, "Koin")
    coins.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    col.add_child(coins)

    var msg := UI.label("Dekorasi dan resep baru akan segera hadir!", 24)
    msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    msg.custom_minimum_size = Vector2(440, 0)
    col.add_child(msg)

    var back := Button.new()
    back.text = "KEMBALI"
    UI.style_button(back, UI.ORANGE, 28, 60)
    back.pressed.connect(func(): GameState.go_to("res://scenes/main_menu.tscn"))
    col.add_child(back)
