extends Control
## 游戏路线地图上的关卡/章节节点：圆形徽章 + 逐题进度条 + 选中光环 + 锁定态。

signal clicked(index: int)

const UIStyle := preload("res://scripts/ui_style.gd")
const LevelProgressBar := preload("res://scripts/level_progress_bar.gd")

var index := 0
var number := 1
var title := ""
var states: Array = []
var locked := false
var selected := false
var hovered := false
var compact := true
var level_color := Color("#6f8a78")
var show_title := false
var title_side := "below"
var title_offset := 0.0
var radius := 26.0
var _pulse := 0.0

func configure(cfg: Dictionary) -> void:
	index = int(cfg.get("index", 0))
	number = int(cfg.get("number", index + 1))
	title = String(cfg.get("title", ""))
	states = Array(cfg.get("states", [])).duplicate()
	locked = bool(cfg.get("locked", false))
	selected = bool(cfg.get("selected", false))
	compact = bool(cfg.get("compact", true))
	level_color = cfg.get("level_color", Color("#6f8a78"))
	radius = float(cfg.get("radius", 26.0))
	show_title = bool(cfg.get("show_title", not compact))
	title_side = String(cfg.get("title_side", "below"))
	title_offset = float(cfg.get("title_offset", 0.0))
	if compact:
		radius = float(cfg.get("radius", 24.0))
		size = Vector2(96, 104)
	else:
		radius = float(cfg.get("radius", 32.0))
		size = Vector2(280, 122)
	theme = UIStyle.make_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_build_labels()
	set_process(selected)

func center_point() -> Vector2:
	return Vector2(size.x * 0.5, radius + 8.0)

## 标题/描述标签的局部矩形；放在节点左侧或右侧时可用来避开其他元素。
func title_rect() -> Rect2:
	if not show_title or title == "":
		return Rect2()
	var c := center_point()
	var y0 := c.y - 13.0 + title_offset
	if title_side == "right":
		return Rect2(c.x + radius + 12.0, y0, 280.0, 26.0)
	if title_side == "left":
		return Rect2(c.x - radius - 12.0 - 280.0, y0, 280.0, 26.0)
	return Rect2(c.x - 140.0, c.y + radius + (22.0 if compact else 16.0) + title_offset, 280.0, 26.0)

func _build_labels() -> void:
	for c in get_children():
		c.queue_free()
	var c := center_point()
	var num := Label.new()
	num.text = "锁" if locked else str(number)
	num.position = c - Vector2(radius, radius)
	num.size = Vector2(radius * 2.0, radius * 2.0)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num.add_theme_font_size_override("font_size", 20 if compact else 26)
	num.add_theme_color_override("font_color", Color("#93a79b") if locked else Color("#ffffff"))
	num.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.65))
	num.add_theme_constant_override("outline_size", 6)
	add_child(num)
	if show_title and title != "":
		var tl := Label.new()
		tl.text = title
		var r := title_rect()
		tl.position = r.position
		tl.size = r.size
		if title_side == "right":
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		elif title_side == "left":
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		else:
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.clip_text = true
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tl.add_theme_font_size_override("font_size", 17)
		tl.add_theme_color_override("font_color", Color("#f4f6ec") if not locked else Color("#a3b3a8"))
		tl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		tl.add_theme_constant_override("outline_size", 8)
		add_child(tl)

func set_selected(v: bool) -> void:
	selected = v
	set_process(selected)
	queue_redraw()

func set_hovered(v: bool) -> void:
	hovered = v
	queue_redraw()

func _process(delta: float) -> void:
	if selected:
		_pulse += delta
		queue_redraw()

func _draw() -> void:
	var c := center_point()
	var col := level_color
	if locked:
		col = Color("#5c6d62")
	_draw_ellipse(c + Vector2(0, radius - 2.0), radius * 1.15, radius * 0.38, Color(0, 0, 0, 0.36))
	if selected and not locked:
		var pr := radius + 13.0 + sin(_pulse * 4.0) * 2.4
		draw_arc(c, pr + 6.0, 0.0, TAU, 48, Color(col.r, col.g, col.b, 0.30), 7.0, true)
		draw_arc(c, pr, 0.0, TAU, 48, Color(1.0, 0.93, 0.62, 0.95), 3.2, true)
		for i in 4:
			var a := PI * 0.25 + i * PI * 0.5 + _pulse * 0.9
			draw_line(c + Vector2(cos(a), sin(a)) * (pr + 5.0), c + Vector2(cos(a), sin(a)) * (pr + 16.0), Color(1.0, 0.9, 0.55, 0.85), 3.0, true)
	elif hovered:
		draw_arc(c, radius + 6.0, 0.0, TAU, 44, Color(1, 1, 1, 0.6), 3.0, true)
	# 外圈与内盘
	var rim := col.lightened(0.28) if not locked else Color("#7b8c81")
	draw_circle(c, radius + 5.0, Color(0.05, 0.08, 0.06, 0.92))
	draw_circle(c, radius + 3.0, rim)
	draw_circle(c, radius, col.darkened(0.55) if not locked else Color("#333e38"))
	draw_circle(c + Vector2(-radius * 0.28, -radius * 0.3), radius * 0.52, Color(1, 1, 1, 0.08))
	if not compact:
		# 章节旗帜小杆
		var top := c + Vector2(radius * 0.78, -radius * 1.6)
		draw_line(top, top + Vector2(0, radius * 0.8), Color("#3a2e1e"), 3.0, true)
		var flag := PackedVector2Array([top + Vector2(0, 2), top + Vector2(20, 8), top + Vector2(0, 15)])
		draw_colored_polygon(flag, Color("#d94b4b") if not locked else Color("#6d7a70"))
	_draw_progress(c)

func _draw_progress(c: Vector2) -> void:
	var n := states.size()
	if n <= 0:
		return
	var w := 68.0 if compact else 180.0
	var h := 6.0 if compact else 8.0
	var x0 := c.x - w * 0.5
	var y0 := c.y + radius + (6.0 if compact else 4.0)
	draw_rect(Rect2(x0 - 1.0, y0 - 1.0, w + 2.0, h + 2.0), Color(0.02, 0.04, 0.03, 0.85))
	var seg := w / float(n)
	var gap := 0.0
	if seg > 3.0:
		gap = minf(1.0, seg * 0.2)
	for i in n:
		var col: Color = LevelProgressBar.STATE_COLORS.get(String(states[i]), LevelProgressBar.STATE_COLORS["empty"])
		if locked:
			col = col.lerp(Color("#3a4a41"), 0.65)
		draw_rect(Rect2(x0 + float(i) * seg + gap * 0.5, y0, maxf(0.4, seg - gap), h), col)

func _draw_ellipse(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		clicked.emit(index)
