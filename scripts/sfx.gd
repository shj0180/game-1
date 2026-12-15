extends Node
## 音效播放器：预加载 data/sfx 下的 wav，轮流用多个播放器播音。

const SOUND_FILES := {
	"click": "res://data/sfx/click.wav",
	"correct": "res://data/sfx/correct.wav",
	"wrong": "res://data/sfx/wrong.wav",
	"shot": "res://data/sfx/shot.wav",
	"kill": "res://data/sfx/kill.wav",
	"hurt": "res://data/sfx/hurt.wav",
	"gameover": "res://data/sfx/gameover.wav",
	"select": "res://data/sfx/select.wav",
	"swipe": "res://data/sfx/swipe.wav",
	"spawn": "res://data/sfx/spawn.wav",
	"levelup": "res://data/sfx/levelup.wav",
}

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	for key in SOUND_FILES:
		if ResourceLoader.exists(SOUND_FILES[key]):
			_streams[key] = load(SOUND_FILES[key])
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

func play(sound: String, pitch_jitter: float = 0.0) -> void:
	if not _streams.has(sound) or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.play()
