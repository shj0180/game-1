extends Control
## 妖魔贴图：异形 / 恶魔 / 幽灵 / 骷髅，带脚下阴影。

const TEX := {
	"alien": preload("res://data/sprites/alien.svg"),
	"demon": preload("res://data/sprites/demon.svg"),
	"ghost": preload("res://data/sprites/ghost.svg"),
	"skeleton": preload("res://data/sprites/skeleton.svg"),
}

var kind := "alien"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var tex: Texture2D = TEX.get(kind, TEX["alien"])
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.93), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, size.x * 0.42, Color(0, 0, 0, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
