extends Node
## Autoload "Audio": musik latar + efek suara (SFX) untuk seluruh game.
##
## Pemakaian dari skrip mana pun:
##   Audio.sfx("click")        # efek suara bebas (lihat daftar SFX di bawah)
##   Audio.meow("soft")        # "soft" | "happy" | "sad"
##
## - Musik latar (cozy lofi/akustik) diputar berulang otomatis sejak game dibuka.
## - Setiap tombol (Button / TextureButton) otomatis berbunyi "klik" saat ditekan.
## - Volume musik diturunkan sendiri di layar game supaya tidak menutupi SFX.
## - Volume keseluruhan mengikuti slider Settings (bus Master lewat GameState).

const MUSIC_PATH := "res://assets/audio/bgm_cozy.ogg"
const MUSIC_DB_MENU := -8.0
const MUSIC_DB_GAME := -14.0

const SFX := {
    "click": "res://assets/audio/click.ogg",
    "meow_soft": "res://assets/audio/meow_soft.ogg",    # kucing datang / menyapa
    "meow_happy": "res://assets/audio/meow_happy.ogg",  # pesanan benar
    "meow_sad": "res://assets/audio/meow_sad.ogg",      # salah / kesabaran habis
    "oven_in": "res://assets/audio/oven_in.ogg",        # kue masuk (oven) ke piring
    "coins": "res://assets/audio/coins.ogg",            # koin gemerincing
    "fanfare": "res://assets/audio/fanfare_tamat.ogg",  # fanfare meriah saat ending (4,2 dtk)
}

const POOL_SIZE := 8

var _music: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _music_tween: Tween


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    for key in SFX:
        _streams[key] = load(SFX[key])

    _music = AudioStreamPlayer.new()
    var bgm = load(MUSIC_PATH)
    if bgm is AudioStreamOggVorbis:
        bgm.loop = true
    _music.stream = bgm
    _music.volume_db = MUSIC_DB_MENU
    add_child(_music)
    _music.play()

    for i in range(POOL_SIZE):
        var p := AudioStreamPlayer.new()
        add_child(p)
        _pool.append(p)

    get_tree().node_added.connect(_on_node_added)


## Putar efek suara. pitch_jitter = variasi nada acak supaya tidak monoton.
func sfx(sfx_name: String, pitch_jitter: float = 0.04, volume_db: float = 0.0) -> void:
    var s: AudioStream = _streams.get(sfx_name)
    if s == null:
        return
    var p := _free_player()
    p.stream = s
    p.volume_db = volume_db
    p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
    p.play()


func meow(kind: String = "soft") -> void:
    sfx("meow_" + kind, 0.07, -2.0)


func set_music_db(db: float, fade: float = 0.6) -> void:
    if _music_tween and _music_tween.is_valid():
        _music_tween.kill()
    _music_tween = create_tween()
    _music_tween.tween_property(_music, "volume_db", db, fade)


func _free_player() -> AudioStreamPlayer:
    for p in _pool:
        if not p.playing:
            return p
    return _pool[0]


func _on_node_added(node: Node) -> void:
    if node is BaseButton:
        if not node.has_meta("no_click_sfx"):
            (node as BaseButton).pressed.connect(_on_button_pressed)
    elif node.get_parent() == get_tree().root and node.scene_file_path.begins_with("res://scenes/"):
        var in_game: bool = node.scene_file_path.ends_with("game.tscn")
        set_music_db(MUSIC_DB_GAME if in_game else MUSIC_DB_MENU)


func _on_button_pressed() -> void:
    sfx("click", 0.03, -3.0)
