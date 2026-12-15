extends RefCounted
## 发音：优先用词条指定的音频文件 / data/audio/<word>.(wav|mp3|ogg)；
## 都没有时退化到系统 TTS（macOS 自带语音，Godot 的 DisplayServer.tts_*）。

const AUDIO_EXTS := ["wav", "mp3", "ogg"]

static func audio_file(word: String, data: Dictionary) -> String:
	var p := String(data.get("audio", "")).strip_edges()
	if p != "" and ResourceLoader.exists(p):
		return p
	for ext in AUDIO_EXTS:
		var cand := "res://data/audio/%s.%s" % [word.to_lower(), ext]
		if ResourceLoader.exists(cand):
			return cand
	return ""

static func has_audio_support(word: String, data: Dictionary) -> bool:
	return audio_file(word, data) != "" or tts_available()

static func tts_available() -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return false
	return DisplayServer.tts_get_voices().size() > 0

static func pick_english_voice() -> String:
	var voices := DisplayServer.tts_get_voices()
	for v in voices:
		if String(v.get("language", "")).to_lower().begins_with("en"):
			return String(v.get("name", ""))
	return ""

## 播放：有文件放文件，否则系统 TTS 朗读单词
static func play(player: AudioStreamPlayer, word: String, data: Dictionary) -> void:
	var path := audio_file(word, data)
	if path != "":
		var stream := load(path) as AudioStream
		if stream != null:
			player.stream = stream
			player.play()
			return
	if tts_available():
		DisplayServer.tts_speak(word, pick_english_voice(), 80, 1.0, 0.9)
