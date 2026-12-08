extends Node
## Autoload "GameState": data pemain, shift aktif, simpan/muat, dan transisi scene.

const SAVE_PATH := "user://save.cfg"

const SHIFT_ORDER := ["pagi", "siang", "sore"]
const SHIFTS := {
    "pagi": {
        "name": "Shift Pagi",
        "level": "Mudah",
        "desc": "Penjumlahan & pengurangan dasar (1-20).",
        "target": 5,
    },
    "siang": {
        "name": "Shift Siang",
        "level": "Menengah",
        "desc": "Perkalian sebagai penjumlahan berulang. Contoh: 3 piring x 4 biskuit.",
        "target": 6,
    },
    "sore": {
        "name": "Shift Sore",
        "level": "Sulit",
        "desc": "Pembagian rata dan pecahan kue sederhana (1/2, 1/4).",
        "target": 8,
    },
}

# Data permanen
var coins: int = 250
var stars: int = 0  # poin reputasi

# Pengaturan
var master_volume: float = 0.8
var fullscreen: bool = false

# Data shift yang sedang berjalan
var current_shift: String = "pagi"
var shift_target: int = 5
var shift_served: int = 0
var shift_coins: int = 0
var shift_stars: int = 0

var _fade: ColorRect
var _changing := false


func _ready() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 100
    add_child(layer)
    _fade = ColorRect.new()
    _fade.color = Color(1.0, 0.9569, 0.8745, 0.0)
    _fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(_fade)
    load_game()


func start_shift(id: String) -> void:
    current_shift = id
    shift_target = int(SHIFTS[id]["target"])
    shift_served = 0
    shift_coins = 0
    shift_stars = 0


func add_reward(coin_amount: int, star_amount: int) -> void:
    coins += coin_amount
    stars += star_amount
    shift_coins += coin_amount
    shift_stars += star_amount


func finish_shift(served: int) -> void:
    shift_served = served
    save_game()


func spend_coins(amount: int) -> bool:
    if coins < amount:
        return false
    coins -= amount
    save_game()
    return true


func save_game() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("player", "coins", coins)
    cfg.set_value("player", "stars", stars)
    cfg.set_value("settings", "volume", master_volume)
    cfg.set_value("settings", "fullscreen", fullscreen)
    cfg.save(SAVE_PATH)


func load_game() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) == OK:
        coins = int(cfg.get_value("player", "coins", coins))
        stars = int(cfg.get_value("player", "stars", stars))
        master_volume = float(cfg.get_value("settings", "volume", master_volume))
        fullscreen = bool(cfg.get_value("settings", "fullscreen", fullscreen))
    apply_settings()


func apply_settings() -> void:
    _apply_volume()
    if fullscreen:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _apply_volume() -> void:
    AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
    AudioServer.set_bus_mute(0, master_volume <= 0.001)


func set_volume(v: float) -> void:
    master_volume = clampf(v, 0.0, 1.0)
    _apply_volume()
    save_game()


func set_fullscreen(on: bool) -> void:
    fullscreen = on
    if on:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    else:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
    save_game()


func reset_progress() -> void:
    coins = 250
    stars = 0
    save_game()


## Pindah scene dengan efek fade.
func go_to(path: String) -> void:
    if _changing:
        return
    _changing = true
    _fade.mouse_filter = Control.MOUSE_FILTER_STOP
    var t1 := create_tween()
    t1.tween_property(_fade, "color:a", 1.0, 0.25)
    await t1.finished
    get_tree().change_scene_to_file(path)
    await get_tree().process_frame
    await get_tree().process_frame
    var t2 := create_tween()
    t2.tween_property(_fade, "color:a", 0.0, 0.25)
    await t2.finished
    _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _changing = false
