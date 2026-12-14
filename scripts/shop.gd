extends Control
## Toko Kafe: belanja RESEP makanan baru (dirakit bertahap di game) dan DEKORASI (bonus permanen).
## Semua dibeli dengan koin; item yang lebih bagus butuh reputasi (bintang) minimal.

const UI := preload("res://scripts/ui_style.gd")
const ShopData := preload("res://scripts/shop_data.gd")
const LayerIcon := preload("res://scripts/layer_icon.gd")
const StatIcon := preload("res://scripts/stat_icon.gd")

const GREEN_OK := Color("3f8f4a")
const RED_BAD := Color("b5481f")
const MUTED := Color("8a6a4d")

var tab: String = "recipe"   # "recipe" | "decor"
var coin_chip: PanelContainer
var rep_chip: PanelContainer
var list_col: VBoxContainer
var note: Label
var tab_buttons: Dictionary = {}


func _ready() -> void:
    UI.add_background(self, 0.55)

    var center := CenterContainer.new()
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", UI.box(UI.CREAM, UI.BROWN, 40, 5, 20))
    panel.custom_minimum_size = Vector2(980, 0)
    center.add_child(panel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    panel.add_child(col)

    col.add_child(UI.label("Toko Kafe", 42))

    var chips := HBoxContainer.new()
    chips.alignment = BoxContainer.ALIGNMENT_CENTER
    chips.add_theme_constant_override("separation", 16)
    col.add_child(chips)
    coin_chip = UI.stat_chip("coin", GameState.coins, "Koin")
    rep_chip = UI.stat_chip("star", GameState.stars, "Reputasi")
    chips.add_child(coin_chip)
    chips.add_child(rep_chip)

    var tabs := HBoxContainer.new()
    tabs.alignment = BoxContainer.ALIGNMENT_CENTER
    tabs.add_theme_constant_override("separation", 14)
    col.add_child(tabs)
    for entry in [["recipe", "RESEP"], ["decor", "DEKORASI"]]:
        var b := Button.new()
        b.text = entry[1]
        b.custom_minimum_size.x = 200
        b.pressed.connect(_set_tab.bind(entry[0]))
        tabs.add_child(b)
        tab_buttons[entry[0]] = b

    note = UI.label("", 19, MUTED)
    col.add_child(note)

    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(920, 340)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(scroll)

    list_col = VBoxContainer.new()
    list_col.add_theme_constant_override("separation", 10)
    list_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list_col)

    var back := Button.new()
    back.text = "KEMBALI"
    UI.style_button(back, UI.ORANGE, 28, 56)
    back.pressed.connect(func(): GameState.go_to("res://scenes/summary.tscn"))
    col.add_child(back)

    _set_tab("recipe")


func _set_tab(t: String) -> void:
    tab = t
    note.text = ("Beli resep, lalu rakit sendiri bahannya, berurutan dari bawah ke atas!" if t == "recipe"
        else "Dekorasi memberi bonus permanen untuk kafemu.")
    note.add_theme_color_override("font_color", MUTED)
    _refresh()


func _refresh() -> void:
    UI.set_chip_value(coin_chip, GameState.coins, "Koin")
    UI.set_chip_value(rep_chip, GameState.stars, "Reputasi")
    for k in tab_buttons.keys():
        UI.style_button(tab_buttons[k], UI.ORANGE if k == tab else UI.SAND, 24, 48)
    for c in list_col.get_children():
        list_col.remove_child(c)
        c.queue_free()
    var ids: Array = ShopData.RECIPE_ORDER if tab == "recipe" else ShopData.DECOR_ORDER
    for id in ids:
        list_col.add_child(_make_card(tab, id))


## Pratinjau tumpukan resep (tampak samping), memakai jumlah minimum tiap bahan.
func _stack_preview(id: String) -> Control:
    var box := Control.new()
    box.custom_minimum_size = Vector2(96, 78)
    var kinds: Array = []
    for st in ShopData.RECIPES[id]["steps"]:
        for n in range(int(st[1])):
            kinds.append(st[0])
    var sc := 0.58
    var y := 76.0
    for k in kinds:
        var node := LayerIcon.new(str(k))
        node.scale = Vector2(sc, sc)
        var h := node.size.y * sc
        y -= h
        node.position = Vector2((96.0 - node.size.x * sc) / 2.0, y)
        y += h * 0.22
        box.add_child(node)
    return box


func _make_card(kind: String, id: String) -> Control:
    var is_recipe := kind == "recipe"
    var item: Dictionary = ShopData.RECIPES[id] if is_recipe else ShopData.DECOR[id]
    var owned := GameState.has_recipe(id) if is_recipe else GameState.has_decor(id)
    var price: int = item["price"]
    var need_rep: int = item["rep"]

    var card := PanelContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.add_theme_stylebox_override("panel", UI.box(Color("e3f5df") if owned else Color.WHITE, UI.BROWN, 22, 3, 14))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 16)
    card.add_child(row)

    if is_recipe:
        row.add_child(_stack_preview(id))
    else:
        var ic = StatIcon.new()
        ic.kind = {"patience": "heart", "coins": "coin", "rep": "star"}[item["kind"]]
        ic.custom_minimum_size = Vector2(56, 56)
        ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        row.add_child(ic)

    var info := VBoxContainer.new()
    info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    info.alignment = BoxContainer.ALIGNMENT_CENTER
    info.add_theme_constant_override("separation", 2)
    row.add_child(info)
    var name_l := UI.label(item["name"], 27)
    name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    info.add_child(name_l)
    var desc: String
    if is_recipe:
        desc = ShopData.steps_text(id)
    else:
        desc = item["desc"]
    var desc_l := UI.label(desc, 16, MUTED)
    desc_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    info.add_child(desc_l)
    if is_recipe:
        var bonus_l := UI.label("Bonus +%d koin tiap pesanan resep ini" % int(item["bonus"]), 15, GREEN_OK)
        bonus_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        info.add_child(bonus_l)

    var right := VBoxContainer.new()
    right.alignment = BoxContainer.ALIGNMENT_CENTER
    right.add_theme_constant_override("separation", 3)
    row.add_child(right)
    var btn := Button.new()
    btn.custom_minimum_size.x = 220
    if owned:
        btn.text = "DIMILIKI"
        btn.disabled = true
        UI.style_button(btn, UI.GREEN, 23, 50)
    elif GameState.stars < need_rep:
        btn.text = "Butuh %d reputasi" % need_rep
        btn.disabled = true
        UI.style_button(btn, UI.SAND, 21, 50)
    else:
        btn.text = "BELI  %d Koin" % price
        UI.style_button(btn, UI.ORANGE, 23, 50)
        btn.disabled = GameState.coins < price
        btn.pressed.connect(_on_buy.bind(kind, id))
    right.add_child(btn)
    if not owned and need_rep > 0 and GameState.stars >= need_rep:
        right.add_child(UI.label("Reputasi %d terpenuhi" % need_rep, 14, GREEN_OK))
    return card


func _on_buy(kind: String, id: String) -> void:
    var item: Dictionary = ShopData.RECIPES[id] if kind == "recipe" else ShopData.DECOR[id]
    var code := GameState.buy_item(kind, id)
    match code:
        "":
            Audio.sfx("coins", 0.0, -3.0)
            note.text = ("%s dibeli! Pelanggan akan mulai memesannya." if kind == "recipe" else "%s terpasang di kafemu!") % item["name"]
            note.add_theme_color_override("font_color", GREEN_OK)
        "coins":
            note.text = "Koinmu belum cukup."
            note.add_theme_color_override("font_color", RED_BAD)
        "rep":
            note.text = "Reputasimu belum cukup."
            note.add_theme_color_override("font_color", RED_BAD)
    _refresh()
