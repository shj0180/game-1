extends Node2D
## 语法保卫战场单位绘制：贴图 + 脚底阴影 + 血条 + 悬浮/起伏动画。

var texture: Texture2D = null
var body_size := Vector2(60, 76)
var is_ally := true
var hp := 1.0
var max_hp := 1.0
var flying := false
var show_bar := true
var _t := 0.0
var _seed := 0.0

func _ready() -> void:
	_seed = randf() * TAU
	z_as_relative = true
	set_process(true)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var w := body_size.x
	var h := body_size.y
	var lift := 0.0
	if flying:
		lift = 8.0 + sin(_t * 4.0 + _seed) * 4.0
	# 脚底阴影
	var shadow_w := w * (0.40 if not flying else 0.30)
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.30))
	draw_circle(Vector2.ZERO, shadow_w, Color(0, 0, 0, 0.38))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if texture != null:
		var rect := Rect2(Vector2(-w * 0.5, -h + lift), Vector2(w, h))
		draw_texture_rect(texture, rect, false)
	if show_bar and max_hp > 0.0:
		var bw := w * 0.66
		var bh := 5.0
		var bx := -bw * 0.5
		var by := -h - 9.0
		draw_rect(Rect2(bx - 1, by - 1, bw + 2, bh + 2), Color(0, 0, 0, 0.55))
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		var col := Color("#9be564") if is_ally else Color("#e5614f")
		draw_rect(Rect2(bx, by, bw, bh), Color(0.14, 0.18, 0.16, 0.9))
		draw_rect(Rect2(bx, by, bw * ratio, bh), col)
