extends Control
## Layar Pemilihan Shift / Tingkat Kesulitan.

const UI := preload("res://scripts/ui_style.gd")

const CAT_TEX := {
    "pagi": "res://assets/cats/cat_orange_happy.png",
    "siang": "res://assets/cats/cat_white_happy.png",
    "sore": "res://assets/cats/cat_calico_happy.png",
}
const LEVEL_COLOR := {
    "pagi": Color("8fd18a"),
    "siang": Color("f6c453"),
    "sore": Color("f08a7a"),
}


func _ready() -> void:
    UI.add_background(self, 0.6)

    var margin := MarginContainer.new()
    margin.add_theme_constant_override("margin_left", 45)
    margin.add_theme_constant_override("margin_right", 45)
    margin.add_theme_constant_override("margin_top", 30)
    margin.add_theme_constant_override("margin_bottom", 30)
    add_child(margin)
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 14)
    margin.add_child(root)

    root.add_child(UI.label("Pilih Shift", 52))
    root.add_child(UI.label("Pilih tingkat tantangan yang kamu mau!", 22))

    var cards := HBoxContainer.new()
    cards.add_theme_constant_override("separation", 20)
    cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root.add_child(cards)
    for id in GameState.SHIFT_ORDER:
        cards.add_child(_make_card(id))

    var back := Button.new()
    back.text = "KEMBALI"
    UI.style_button(back, UI.PINK, 24, 56)
    back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    back.custom_minimum_size.x = 220
    back.pressed.connect(func(): GameState.go_to("res://scenes/main_menu.tscn"))
    root.add_child(back)


func _make_card(id: String) -> Control:
    var info: Dictionary = GameState.SHIFTS[id]

    var card := PanelContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.add_theme_stylebox_override("panel", UI.box(UI.CREAM, UI.BROWN, 36, 5, 18))

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    card.add_child(col)

    var cat := TextureRect.new()
    cat.texture = load(CAT_TEX[id])
    cat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    cat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    cat.custom_minimum_size = Vector2(0, 130)
    col.add_child(cat)

    col.add_child(UI.label(info["name"], 30))

    var level_panel := PanelContainer.new()
    level_panel.add_theme_stylebox_override("panel", UI.box(LEVEL_COLOR[id], UI.BROWN, 14, 3, 4))
    level_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    level_panel.add_child(UI.label(info["level"], 18))
    col.add_child(level_panel)

    var desc := UI.label(info["desc"], 18)
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.custom_minimum_size = Vector2(200, 0)
    desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(desc)

    col.add_child(UI.label("Target: %d kucing" % int(info["target"]), 18))

    var pick := Button.new()
    pick.text = "PILIH"
    UI.style_button(pick, UI.ORANGE, 28, 60)
    pick.pressed.connect(func():
        GameState.start_shift(id)
        GameState.go_to("res://scenes/game.tscn")
    )
    col.add_child(pick)
    return card
