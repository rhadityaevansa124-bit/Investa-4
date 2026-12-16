extends Node
## Autoload "GameState": data pemain, shift aktif, simpan/muat, dan transisi scene.

const ShopData := preload("res://scripts/shop_data.gd")
const SAVE_PATH := "user://save.cfg"

## Shift berikutnya terbuka bila shift sebelumnya diselesaikan dengan >= UNLOCK_STARS bintang.
const UNLOCK_STARS := 2
## Nama topik matematika (dipakai statistik & ringkasan shift).
const TOPIC_NAME := {
    "tambah": "Penjumlahan", "kurang": "Pengurangan", "kali": "Perkalian",
    "bagi": "Pembagian", "pecahan": "Pecahan", "resep": "Meracik Resep",
}
const RECENT_MAX := 8   # jumlah hasil terakhir per topik yang dipakai untuk menyesuaikan kesulitan

const SHIFT_ORDER := ["pagi", "siang", "sore"]
const SHIFTS := {
    "pagi": {
        "name": "Shift Pagi",
        "level": "Mudah",
        "desc": "Penjumlahan & pengurangan dasar (1-20).",
        "target": 5,
        "speed": 1.0,    # pengali kecepatan habisnya kesabaran kucing
    },
    "siang": {
        "name": "Shift Siang",
        "level": "Menengah",
        "desc": "Perkalian sebagai penjumlahan berulang. Contoh: 3 piring x 4 biskuit.",
        "target": 5,
        "speed": 1.15,
    },
    "sore": {
        "name": "Shift Sore",
        "level": "Sulit",
        "desc": "Pembagian rata dan pecahan kue sederhana (1/2, 1/4).",
        "target": 5,
        "speed": 1.3,
    },
}

## Lokasi kafe. Selesaikan Shift Sore dengan >= UNLOCK_STARS bintang untuk membuka lokasi berikutnya.
## Tiap lokasi punya latar sendiri, jumlah kucing tetap sama, tetapi kesabaran kucing habis lebih cepat.
const LOCATIONS := [
    {"id": "kota", "name": "Kafe Kota", "bg": "res://assets/ui/ref/bg.png", "tint": Color(1, 1, 1), "speed": 1.0},
    {"id": "teras", "name": "Teras Kafe", "bg": "res://assets/ui/locations/bg_teras.png", "tint": Color(0.96, 1.0, 0.92), "speed": 1.1},
    {"id": "pantai", "name": "Kafe Pantai", "bg": "res://assets/ui/locations/bg_pantai.png", "tint": Color(1.0, 0.93, 0.86), "speed": 1.2},
    {"id": "salju", "name": "Kafe Salju", "bg": "res://assets/ui/locations/bg_salju.png", "tint": Color(0.9, 0.95, 1.0), "speed": 1.3},
]

# Data permanen
var current_location: int = 0
var unlocked_location: int = 0
var just_unlocked_location: int = -1   # lokasi yang baru terbuka di shift terakhir (-1 = tidak ada)
var just_completed: bool = false       # true bila shift ini menamatkan permainan (lokasi & shift terakhir lulus)
var game_completed: bool = false       # permainan pernah tamat (disimpan)
var coins: int = 250
var stars: int = 0  # poin reputasi
var owned_recipes: Array = []   # id resep yang dibeli (shop_data.gd)
var owned_decor: Array = []     # id dekorasi yang dibeli
var best_rating: Dictionary = {"pagi": 0, "siang": 0, "sore": 0}   # bintang terbaik per shift
var stats: Dictionary = {}      # topik -> {"ok": int, "bad": int, "recent": Array[int]}
var tutorial_seen: bool = false

# Pengaturan
var master_volume: float = 0.8
var fullscreen: bool = false
var relax_mode: bool = false    # tanpa batas waktu (koin lebih sedikit)

# Data shift yang sedang berjalan
var current_shift: String = "pagi"
var shift_target: int = 5
var shift_served: int = 0
var shift_coins: int = 0
var shift_stars: int = 0
var shift_perfect: int = 0      # pesanan benar di percobaan pertama
var shift_rating: int = 0
var shift_results: Dictionary = {}   # topik -> [benar_pertama, salah] khusus shift ini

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
    just_unlocked_location = -1
    just_completed = false
    shift_served = 0
    shift_coins = 0
    shift_stars = 0
    shift_perfect = 0
    shift_rating = 0
    shift_results = {}


func add_reward(coin_amount: int, star_amount: int) -> void:
    coins += coin_amount
    stars += star_amount
    shift_coins += coin_amount
    shift_stars += star_amount


func finish_shift(served: int, perfect: int = 0) -> void:
    shift_served = served
    shift_perfect = perfect
    shift_rating = compute_rating(served, perfect, shift_target)
    var k := rkey(current_shift)
    best_rating[k] = maxi(int(best_rating.get(k, 0)), shift_rating)
    if current_shift == SHIFT_ORDER[-1] and shift_rating >= UNLOCK_STARS \
            and current_location == unlocked_location and unlocked_location < LOCATIONS.size() - 1:
        unlocked_location += 1
        just_unlocked_location = unlocked_location
    # Shift terakhir di lokasi terakhir lulus -> permainan tamat (menampilkan layar ending).
    if current_shift == SHIFT_ORDER[-1] and shift_rating >= UNLOCK_STARS \
            and current_location == LOCATIONS.size() - 1:
        just_completed = true
        game_completed = true
    save_game()


## Bintang dinilai dari AKURASI (benar di percobaan pertama), bukan sekadar jumlah kucing.
## 3 bintang: >= 80% pesanan benar di percobaan pertama | 2: >= 50% | 1: ada kucing terlayani.
static func compute_rating(served: int, perfect: int, target: int) -> int:
    var t := maxi(target, 1)
    if perfect * 10 >= t * 8 and served >= t:
        return 3
    if perfect * 2 >= t:
        return 2
    if served > 0:
        return 1
    return 0


## Pengali kecepatan kesabaran kucing: makin jauh shift & lokasinya, makin cepat kucing tidak sabar.
func patience_speed() -> float:
    return float(SHIFTS[current_shift].get("speed", 1.0)) * float(location_info()["speed"])


func location_info(loc: int = -1) -> Dictionary:
    return LOCATIONS[clampi(current_location if loc < 0 else loc, 0, LOCATIONS.size() - 1)]


## Kunci rating per lokasi. Lokasi pertama memakai kunci lama ("pagi") agar simpanan lama tetap berlaku.
func rkey(id: String, loc: int = -1) -> String:
    var l := current_location if loc < 0 else loc
    return id if l == 0 else "%s@%d" % [id, l]


func is_unlocked(id: String) -> bool:
    var i: int = SHIFT_ORDER.find(id)
    if i <= 0:
        return current_location <= unlocked_location
    return int(best_rating.get(rkey(SHIFT_ORDER[i - 1]), 0)) >= UNLOCK_STARS


func unlock_hint(id: String) -> String:
    var i: int = SHIFT_ORDER.find(id)
    if i <= 0:
        return ""
    return "Raih %d bintang di %s" % [UNLOCK_STARS, SHIFTS[SHIFT_ORDER[i - 1]]["name"]]


# ---------------------------------------------------------------- statistik & kesulitan adaptif

## Catat hasil satu pesanan. ok = benar di percobaan pertama.
func record_result(topic: String, ok: bool) -> void:
    var st: Dictionary = stats.get(topic, {"ok": 0, "bad": 0, "recent": []})
    st["ok" if ok else "bad"] = int(st["ok" if ok else "bad"]) + 1
    var rec: Array = st["recent"]
    rec.append(1 if ok else 0)
    while rec.size() > RECENT_MAX:
        rec.pop_front()
    st["recent"] = rec
    stats[topic] = st
    var sr: Array = shift_results.get(topic, [0, 0])
    sr[0 if ok else 1] = int(sr[0 if ok else 1]) + 1
    shift_results[topic] = sr


## Tingkat kesulitan 0 (mudah) .. 2 (sulit) per topik, dari hasil terakhir anak.
## Awalnya 0; setelah >= 4 hasil: akurasi >= 85% naik ke 2, >= 60% ke 1, selain itu tetap 0.
func level_for(topic: String) -> int:
    var st: Dictionary = stats.get(topic, {})
    var rec: Array = st.get("recent", [])
    if rec.size() < 4:
        return 0
    var good := 0
    for r in rec:
        good += int(r)
    var acc := float(good) / float(rec.size())
    if acc >= 0.85:
        return 2
    if acc >= 0.6:
        return 1
    return 0


func levels() -> Dictionary:
    var out := {}
    for t in TOPIC_NAME.keys():
        out[t] = level_for(t)
    return out


## Topik yang paling sering salah pada shift ini ("" bila tidak ada kesalahan).
func weakest_topic_this_shift() -> String:
    var worst := ""
    var worst_bad := 0
    for t in shift_results.keys():
        var bad := int(shift_results[t][1])
        if bad > worst_bad:
            worst_bad = bad
            worst = t
    return worst


# ---------------------------------------------------------------- toko: resep & dekorasi

func has_recipe(id: String) -> bool:
    return owned_recipes.has(id)


func has_decor(id: String) -> bool:
    return owned_decor.has(id)


## Beli item toko. kind = "recipe" | "decor". Mengembalikan "" bila sukses,
## selain itu kode alasan: "owned" | "rep" | "coins" | "unknown".
func buy_item(kind: String, id: String) -> String:
    var table: Dictionary = ShopData.RECIPES if kind == "recipe" else ShopData.DECOR
    if not table.has(id):
        return "unknown"
    var owned: Array = owned_recipes if kind == "recipe" else owned_decor
    if owned.has(id):
        return "owned"
    var item: Dictionary = table[id]
    if stars < int(item["rep"]):
        return "rep"
    if not spend_coins(int(item["price"])):
        return "coins"
    owned.append(id)
    save_game()
    return ""


## Pengali kecepatan habisnya kesabaran (dekorasi Bantal Empuk).
func patience_mult() -> float:
    var m := 1.0
    for id in owned_decor:
        var d: Dictionary = ShopData.DECOR[id]
        if d["kind"] == "patience":
            m *= float(d["value"])
    return m


func coin_bonus() -> int:
    var n := 0
    for id in owned_decor:
        var d: Dictionary = ShopData.DECOR[id]
        if d["kind"] == "coins":
            n += int(d["value"])
    return n


func rep_bonus() -> int:
    var n := 0
    for id in owned_decor:
        var d: Dictionary = ShopData.DECOR[id]
        if d["kind"] == "rep":
            n += int(d["value"])
    return n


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
    cfg.set_value("player", "recipes", owned_recipes)
    cfg.set_value("player", "decor", owned_decor)
    cfg.set_value("player", "best_rating", best_rating)
    cfg.set_value("player", "unlocked_location", unlocked_location)
    cfg.set_value("player", "current_location", current_location)
    cfg.set_value("player", "stats", stats)
    cfg.set_value("player", "tutorial_seen", tutorial_seen)
    cfg.set_value("player", "game_completed", game_completed)
    cfg.set_value("settings", "volume", master_volume)
    cfg.set_value("settings", "fullscreen", fullscreen)
    cfg.set_value("settings", "relax", relax_mode)
    cfg.save(SAVE_PATH)


func load_game() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) == OK:
        coins = int(cfg.get_value("player", "coins", coins))
        stars = int(cfg.get_value("player", "stars", stars))
        owned_recipes.clear()
        for r in cfg.get_value("player", "recipes", []):
            if ShopData.RECIPES.has(str(r)):
                owned_recipes.append(str(r))
        owned_decor.clear()
        for d in cfg.get_value("player", "decor", []):
            if ShopData.DECOR.has(str(d)):
                owned_decor.append(str(d))
        var br: Dictionary = cfg.get_value("player", "best_rating", {})
        for k in br.keys():
            best_rating[str(k)] = clampi(int(br[k]), 0, 3)
        unlocked_location = clampi(int(cfg.get_value("player", "unlocked_location", 0)), 0, LOCATIONS.size() - 1)
        current_location = clampi(int(cfg.get_value("player", "current_location", 0)), 0, unlocked_location)
        var loaded_stats: Dictionary = cfg.get_value("player", "stats", {})
        stats = {}
        for t in loaded_stats.keys():
            if TOPIC_NAME.has(t):
                stats[t] = loaded_stats[t]
        tutorial_seen = bool(cfg.get_value("player", "tutorial_seen", false))
        game_completed = bool(cfg.get_value("player", "game_completed", false))
        relax_mode = bool(cfg.get_value("settings", "relax", false))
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


func set_relax(on: bool) -> void:
    relax_mode = on
    save_game()


func reset_progress() -> void:
    coins = 250
    stars = 0
    owned_recipes.clear()
    owned_decor.clear()
    best_rating = {"pagi": 0, "siang": 0, "sore": 0}
    unlocked_location = 0
    current_location = 0
    stats = {}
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
