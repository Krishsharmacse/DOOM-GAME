extends Node
## Local-only music, SFX, and original synthesized voice router.
## Audio levels and the screen-shake toggle are stored in user://settings.cfg.

signal subtitle_requested(text: String, duration: float)

const SETTINGS_PATH := "user://settings.cfg"
const AUDIO_SECTION := "audio"
const OPTIONS_SECTION := "options"
const BUS_BASE_DB := {
	"Master": 0.0,
	"Music": -8.0,
	"SFX": -2.0,
	"Voice": -4.0
}

var music_player: AudioStreamPlayer
var _bus_levels: Dictionary = {"Master": 1.0, "Music": 1.0, "SFX": 1.0, "Voice": 1.0}
var _options: Dictionary = {"screen_shake_enabled": true}
var _save_countdown := -1.0

const VOICE_LINES := {
	"opening": {"path": "res://assets/audio/voice/opening.wav", "text": "Valdoria stands. I will not yield."},
	"patrol": {"path": "res://assets/audio/voice/patrol.wav", "text": "The gates are broken. Let them come."},
	"boss": {"path": "res://assets/audio/voice/boss.wav", "text": "A stone giant. Then stone will break."},
	"special": {"path": "res://assets/audio/voice/special.wav", "text": "By arcane fire!"},
	"victory": {"path": "res://assets/audio/voice/victory.wav", "text": "The city endures. The iron oath holds."},
	"defeat": {"path": "res://assets/audio/voice/defeat.wav", "text": "This is not the end."},
	"foundry_opening": {"path": "res://assets/audio/voice/foundry_opening.wav", "text": "The Iron Foundry. Valdoria's shields were born here. Now I silence its furnaces."},
	"foundry_patrol": {"path": "res://assets/audio/voice/foundry_patrol.wav", "text": "Slag-troopers. The Foundry turns its workers into weapons."},
	"forge_boss": {"path": "res://assets/audio/voice/forge_boss.wav", "text": "A Forge Sentinel. Then its furnace heart will break."},
	"sovereign": {"path": "res://assets/audio/voice/sovereign.wav", "text": "A crimson crown over a black coat. I will tear it down."},
	"foundry_victory": {"path": "res://assets/audio/voice/foundry_victory.wav", "text": "The Foundry is silent. The Rune-Key is ours. The Forbidden Archive awaits."}
}

const SFX_PATHS := {
	"start": "res://assets/audio/sfx/start.wav",
	"wave": "res://assets/audio/sfx/wave.wav",
	"impact": "res://assets/audio/sfx/impact.wav",
	"bolt": "res://assets/audio/sfx/bolt.wav",
	"blast": "res://assets/audio/sfx/blast.wav",
	"mode": "res://assets/audio/sfx/mode.wav",
	"enemy_down": "res://assets/audio/sfx/enemy_down.wav",
	"boss_down": "res://assets/audio/sfx/boss_down.wav",
	"victory": "res://assets/audio/sfx/victory.wav",
	"defeat": "res://assets/audio/sfx/defeat.wav",
	"phase": "res://assets/audio/sfx/phase.wav",
	"supply": "res://assets/audio/sfx/supply.wav"
}

func _ready() -> void:
	_load_settings()
	for bus in BUS_BASE_DB:
		_apply_bus(str(bus))
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	music_player.volume_db = -8.0
	add_child(music_player)
	var theme = load("res://assets/audio/music/valdoria_theme.wav")
	if theme != null:
		music_player.stream = theme
		music_player.finished.connect(_on_music_finished)
		music_player.play()

# ---------------------------------------------------------------------------
# Persistent settings
# ---------------------------------------------------------------------------

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for bus in BUS_BASE_DB:
		var stored = config.get_value(AUDIO_SECTION, str(bus), 1.0)
		if stored is float or stored is int:
			_bus_levels[str(bus)] = clampf(float(stored), 0.0, 1.0)
	var shake = config.get_value(OPTIONS_SECTION, "screen_shake_enabled", true)
	if shake is bool:
		_options["screen_shake_enabled"] = shake

func _save_settings() -> void:
	_save_countdown = -1.0
	var config := ConfigFile.new()
	for bus in BUS_BASE_DB:
		config.set_value(AUDIO_SECTION, str(bus), float(_bus_levels.get(str(bus), 1.0)))
	config.set_value(OPTIONS_SECTION, "screen_shake_enabled", bool(_options.get("screen_shake_enabled", true)))
	config.save(SETTINGS_PATH)

func _queue_save() -> void:
	_save_countdown = 0.35

func _process(delta: float) -> void:
	if _save_countdown >= 0.0:
		_save_countdown -= delta
		if _save_countdown <= 0.0:
			_save_settings()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _save_countdown >= 0.0:
			_save_settings()

func _exit_tree() -> void:
	if _save_countdown >= 0.0:
		_save_settings()

func get_bus_percent(bus: String) -> float:
	return float(_bus_levels.get(bus, 1.0))

func set_bus_percent(bus: String, value: float) -> void:
	if not BUS_BASE_DB.has(bus):
		return
	_bus_levels[bus] = clampf(value, 0.0, 1.0)
	_apply_bus(bus)
	_queue_save()

func _apply_bus(bus: String) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var level := float(_bus_levels.get(bus, 1.0))
	if level <= 0.001:
		AudioServer.set_bus_mute(index, true)
	else:
		AudioServer.set_bus_mute(index, false)
		AudioServer.set_bus_volume_db(index, float(BUS_BASE_DB[bus]) + linear_to_db(level))

func get_setting(key: String, default_value: Variant) -> Variant:
	return _options.get(key, default_value)

func toggle_setting(key: String, default_value: Variant) -> Variant:
	var next_value: Variant = not bool(_options.get(key, default_value))
	_options[key] = next_value
	_queue_save()
	return next_value

# ---------------------------------------------------------------------------
# Playback
# ---------------------------------------------------------------------------

func play_music() -> void:
	if music_player != null and music_player.stream != null and not music_player.playing:
		music_player.play()

func stop_music() -> void:
	if music_player != null:
		music_player.stop()

func play_voice(name: String) -> void:
	if not VOICE_LINES.has(name):
		return
	var entry: Dictionary = VOICE_LINES[name]
	var stream = load(str(entry["path"]))
	if stream == null:
		return
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.bus = "Voice"
	voice.volume_db = -1.0
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()
	subtitle_requested.emit(str(entry["text"]), stream.get_length())

func play_sfx(name: String) -> void:
	if not SFX_PATHS.has(name):
		return
	var stream = load(str(SFX_PATHS[name]))
	if stream == null:
		return
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.bus = "SFX"
	voice.volume_db = -2.0
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func _on_music_finished() -> void:
	if music_player != null:
		music_player.play()
