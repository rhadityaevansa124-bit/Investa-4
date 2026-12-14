extends RefCounted
## Data Toko: RESEP makanan (dirakit bertahap) dan DEKORASI (bonus permanen).
## Semua dibeli dengan koin. Sebagian butuh reputasi (bintang) minimal -> reputasi berguna.
##
## Resep: tiap langkah [id_bahan, jumlah_min, jumlah_maks]. Jumlah diacak per pesanan,
## jadi pemain harus membaca & menghitung. BATAS: jumlah semua angka maks <= 10 (kapasitas nampan).
## Menambah resep: tambah entri di RECIPES. Bahan baru: INGREDIENTS + gambar di
## ingredient_icon.gd (ikon rak) dan layer_icon.gd (tampak samping di tumpukan).

const INGREDIENTS := {
    "bun_bottom": "Roti bawah",
    "bun_top": "Roti atas",
    "patty": "Patty",
    "cheese": "Keju",
    "lettuce": "Selada",
    "tomato": "Tomat",
    "bread": "Roti tawar",
    "egg": "Telur",
    "sausage": "Sosis",
    "sauce": "Saus",
    "pancake": "Pancake",
    "butter": "Mentega",
    "syrup": "Sirup",
    "dough": "Adonan",
    "pepperoni": "Pepperoni",
}

const RECIPE_ORDER := ["sandwich", "burger", "hotdog", "pancake", "pizza"]

const RECIPES := {
    "sandwich": {
        "name": "Sandwich Telur", "price": 60, "rep": 0, "bonus": 8,
        "steps": [["bread", 1, 1], ["lettuce", 1, 1], ["egg", 1, 2], ["tomato", 1, 1], ["bread", 1, 1]],
    },
    "burger": {
        "name": "Burger Keju", "price": 120, "rep": 3, "bonus": 14,
        "steps": [["bun_bottom", 1, 1], ["patty", 1, 2], ["cheese", 1, 2], ["lettuce", 1, 1], ["bun_top", 1, 1]],
    },
    "hotdog": {
        "name": "Hot Dog Spesial", "price": 180, "rep": 8, "bonus": 18,
        "steps": [["bun_bottom", 1, 1], ["sausage", 1, 2], ["sauce", 1, 2], ["lettuce", 1, 1], ["bun_top", 1, 1]],
    },
    "pancake": {
        "name": "Pancake Tumpuk", "price": 240, "rep": 14, "bonus": 22,
        "steps": [["pancake", 2, 4], ["butter", 1, 1], ["syrup", 1, 2]],
    },
    "pizza": {
        "name": "Pizza Mini", "price": 320, "rep": 22, "bonus": 28,
        "steps": [["dough", 1, 1], ["sauce", 1, 1], ["cheese", 1, 2], ["pepperoni", 2, 4], ["tomato", 1, 2]],
    },
}

const DECOR_ORDER := ["bantal", "lampu", "tanaman"]

## kind: "patience" (kucing lebih sabar), "coins" (koin tambahan tiap pelanggan),
##       "rep" (reputasi tambahan untuk pesanan benar di percobaan pertama)
const DECOR := {
    "bantal": {"name": "Bantal Empuk", "price": 80, "rep": 0, "kind": "patience", "value": 0.8,
        "desc": "Kucing lebih santai: kesabaran habis 20% lebih lambat."},
    "lampu": {"name": "Lampu Hangat", "price": 140, "rep": 5, "kind": "coins", "value": 3,
        "desc": "Suasana nyaman: +3 koin setiap pelanggan terlayani."},
    "tanaman": {"name": "Tanaman Hias", "price": 200, "rep": 10, "kind": "rep", "value": 1,
        "desc": "Kafe asri: +1 reputasi bila pesanan benar di percobaan pertama."},
}


static func ingredient_label(id: String) -> String:
    return INGREDIENTS.get(id, id)


static func is_ingredient(id: String) -> bool:
    return INGREDIENTS.has(id)


static func unique_ingredients(recipe_id: String) -> Array:
    var out: Array = []
    for st in RECIPES[recipe_id]["steps"]:
        if not out.has(st[0]):
            out.append(st[0])
    return out


static func steps_text(recipe_id: String) -> String:
    var parts: Array = []
    for st in RECIPES[recipe_id]["steps"]:
        parts.append(ingredient_label(st[0]))
    return " > ".join(parts)


## Jumlah bahan maksimum sebuah resep (harus <= 10).
static func max_items(recipe_id: String) -> int:
    var n := 0
    for st in RECIPES[recipe_id]["steps"]:
        n += int(st[2])
    return n
