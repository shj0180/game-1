extends Control
## 妖魔序列帧动画：异形 / 恶魔 / 幽灵 / 骷髅。
## 行走 4 帧、攻击 3 帧；帧图由 tools/gen_monster_frames.py 从单张 SVG 生成。

const TEX := {
	"alien": preload("res://data/sprites/alien.svg"),
	"demon": preload("res://data/sprites/demon.svg"),
	"ghost": preload("res://data/sprites/ghost.svg"),
	"skeleton": preload("res://data/sprites/skeleton.svg"),
}
const FRAME_DIR := "res://data/sprites/frames/"
const ANIM_FPS := {"walk": 7.0, "attack": 10.0}
const WALK_FRAMES := 4
const ATTACK_FRAMES := 3

var kind := "alien"
var anim := "walk"
var anim_speed := 1.0
var anim_time := 0.0
var hop := 0.0
var _frames := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	_load_frames()

func _load_frames() -> void:
	_frames = {"walk": [], "attack": []}
	for anim_name in ["walk", "attack"]:
		var count: int = WALK_FRAMES if anim_name == "walk" else ATTACK_FRAMES
		for i in count:
			var path := FRAME_DIR + "%s_%s_%d.svg" % [kind, anim_name, i]
			if ResourceLoader.exists(path):
				_frames[anim_name].append(load(path))
		if _frames[anim_name].is_empty():
			_frames[anim_name].append(TEX.get(kind, TEX["alien"]))

func set_anim(name: String) -> void:
	if name == anim:
		return
	anim = name
	anim_time = 0.0

func _process(delta: float) -> void:
	anim_time += delta * anim_speed * float(ANIM_FPS.get(anim, 7.0))
	queue_redraw()

func _draw() -> void:
	var lift := clampf(hop, 0.0, 20.0)
	var shadow_scale := 1.0 - lift * 0.012
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.93), 0.0, Vector2(shadow_scale, 0.26 * shadow_scale))
	draw_circle(Vector2.ZERO, size.x * 0.42, Color(0, 0, 0, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var list: Array = _frames.get(anim, [])
	if list.is_empty():
		draw_texture_rect(TEX.get(kind, TEX["alien"]), Rect2(Vector2(0, -hop), size), false)
		return
	var tex: Texture2D = list[int(anim_time) % list.size()]
	draw_texture_rect(tex, Rect2(Vector2(0, -hop), size), false)
