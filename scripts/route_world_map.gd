extends Control
## 世界总地图：使用用户提供的世界地图图片，点击任意区域进入对应区域的章节地图。

const UIStyle := preload("res://scripts/ui_style.gd")
const RouteData := preload("res://scripts/route_data.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const RouteOutlineLayer := preload("res://scripts/route_outline_layer.gd")

const MAP_SIZE := Vector2(1160, 560)
const USER_MAP_TEX := preload("res://data/sprites/route/world_map_user.jpg")
const IMG_W := 1517.0
const IMG_H := 1074.0
const RIBBON_SIZE := Vector2(250, 38)

# 5 个游戏区域映射到图片上的 5 块大陆（归一化 rect：x, y, w, h）
const HOTSPOTS := {
	"archer": Rect2(0.105, 0.375, 0.19, 0.42),    # 卡利姆多 → 弓手密林
	"infantry": Rect2(0.755, 0.36, 0.19, 0.39),   # 东部王国 → 步兵平原
	"warlock": Rect2(0.365, 0.055, 0.27, 0.26),   # 北裂境 → 术士高塔
	"cleric": Rect2(0.36, 0.735, 0.24, 0.26),     # 潘达利亚 → 牧师圣殿
	"curse": Rect2(0.495, 0.33, 0.15, 0.20),      # 破碎群岛 → 咒术师荒原
}
const RIBBON_POS := {
	"archer": Vector2(243, 220),
	"infantry": Vector2(757, 296),
	"warlock": Vector2(480, 78),
	"cleric": Vector2(464, 446),
	"curse": Vector2(535, 244),
}

# 各区域大陆地形轮廓（归一化到世界地图图片：x/1200, y/849），用于悬停高亮描边
const OUTLINES := {
	"archer": [Vector2(0.2149, 0.4004),Vector2(0.1727, 0.4218),Vector2(0.1635, 0.4488),Vector2(0.1536, 0.4497),Vector2(0.1457, 0.5056),Vector2(0.1220, 0.5140),Vector2(0.1312, 0.5410),Vector2(0.1312, 0.5670),Vector2(0.1193, 0.5959),Vector2(0.1206, 0.6369),Vector2(0.1312, 0.6443),Vector2(0.1246, 0.7412),Vector2(0.1318, 0.7607),Vector2(0.1622, 0.7691),Vector2(0.1655, 0.7803),Vector2(0.1734, 0.7775),Vector2(0.1747, 0.7654),Vector2(0.1892, 0.7654),Vector2(0.1978, 0.7514),Vector2(0.2129, 0.7542),Vector2(0.2195, 0.7263),Vector2(0.2274, 0.7169),Vector2(0.2268, 0.7095),Vector2(0.2156, 0.7086),Vector2(0.2156, 0.6927),Vector2(0.2228, 0.6844),Vector2(0.2221, 0.6471),Vector2(0.2149, 0.6443),Vector2(0.2083, 0.5987),Vector2(0.2274, 0.5773),Vector2(0.2261, 0.5326),Vector2(0.2406, 0.5223),Vector2(0.2360, 0.4972),Vector2(0.2419, 0.4814),Vector2(0.2360, 0.4749),Vector2(0.2367, 0.4181)],
	"infantry": [Vector2(0.9196, 0.3575),Vector2(0.8998, 0.3678),Vector2(0.8985, 0.3855),Vector2(0.8919, 0.3883),Vector2(0.8919, 0.4255),Vector2(0.8154, 0.4646),Vector2(0.8266, 0.4842),Vector2(0.8260, 0.5196),Vector2(0.8167, 0.5261),Vector2(0.8253, 0.5484),Vector2(0.8365, 0.5484),Vector2(0.8438, 0.5242),Vector2(0.8609, 0.5242),Vector2(0.8695, 0.5382),Vector2(0.8609, 0.5810),Vector2(0.8260, 0.5875),Vector2(0.8352, 0.6145),Vector2(0.8365, 0.6769),Vector2(0.8260, 0.6872),Vector2(0.8247, 0.7030),Vector2(0.8477, 0.7235),Vector2(0.8444, 0.7709),Vector2(0.8510, 0.7709),Vector2(0.8596, 0.7486),Vector2(0.9005, 0.7309),Vector2(0.9077, 0.6853),Vector2(0.8958, 0.6415),Vector2(0.9130, 0.6406),Vector2(0.9150, 0.6080),Vector2(0.9354, 0.5866),Vector2(0.9321, 0.5559),Vector2(0.9064, 0.5438),Vector2(0.9123, 0.4953),Vector2(0.9308, 0.4823),Vector2(0.9347, 0.4479),Vector2(0.9314, 0.3818)],
	"warlock": [Vector2(0.3942, 0.2142),Vector2(0.3988, 0.2272),Vector2(0.4094, 0.2318),Vector2(0.4133, 0.2505),Vector2(0.4245, 0.2523),Vector2(0.4344, 0.2374),Vector2(0.4548, 0.2291),Vector2(0.4713, 0.2300),Vector2(0.4799, 0.2393),Vector2(0.5320, 0.2374),Vector2(0.5386, 0.2421),Vector2(0.5438, 0.2654),Vector2(0.5537, 0.2775),Vector2(0.5537, 0.2886),Vector2(0.5689, 0.2980),Vector2(0.5748, 0.2896),Vector2(0.5840, 0.2896),Vector2(0.5887, 0.2700),Vector2(0.5847, 0.2374),Vector2(0.5728, 0.2151),Vector2(0.5702, 0.1872),Vector2(0.5656, 0.1825),Vector2(0.5715, 0.1546),Vector2(0.5656, 0.1462),Vector2(0.5564, 0.1462),Vector2(0.5392, 0.1173),Vector2(0.5293, 0.1173),Vector2(0.5287, 0.1043),Vector2(0.5221, 0.0968),Vector2(0.5109, 0.0987),Vector2(0.5036, 0.1192),Vector2(0.4713, 0.1210),Vector2(0.4641, 0.1164),Vector2(0.4502, 0.1266),Vector2(0.4456, 0.1453),Vector2(0.4212, 0.1695),Vector2(0.4166, 0.2039),Vector2(0.3995, 0.2048)],
	"cleric": [Vector2(0.4252, 0.8054),Vector2(0.4272, 0.8371),Vector2(0.4225, 0.8417),Vector2(0.4225, 0.8538),Vector2(0.4272, 0.8575),Vector2(0.4272, 0.8706),Vector2(0.4219, 0.8724),Vector2(0.4219, 0.8836),Vector2(0.4252, 0.8873),Vector2(0.4318, 0.8855),Vector2(0.4351, 0.8752),Vector2(0.4568, 0.8780),Vector2(0.4713, 0.8939),Vector2(0.4726, 0.9041),Vector2(0.4766, 0.9041),Vector2(0.4786, 0.8994),Vector2(0.4858, 0.8976),Vector2(0.4858, 0.8836),Vector2(0.4970, 0.8734),Vector2(0.5115, 0.8724),Vector2(0.5129, 0.8650),Vector2(0.5366, 0.8650),Vector2(0.5445, 0.8585),Vector2(0.5445, 0.8520),Vector2(0.5372, 0.8417),Vector2(0.5366, 0.7989),Vector2(0.5313, 0.7989),Vector2(0.5168, 0.7784),Vector2(0.4957, 0.7775),Vector2(0.4891, 0.7533),Vector2(0.4845, 0.7495),Vector2(0.4654, 0.7486),Vector2(0.4483, 0.7533),Vector2(0.4384, 0.7672),Vector2(0.4357, 0.7961),Vector2(0.4278, 0.7980)],
	"curse": [Vector2(0.5221, 0.3566),Vector2(0.5201, 0.3762),Vector2(0.5564, 0.3790),Vector2(0.5564, 0.3920),Vector2(0.5471, 0.3948),Vector2(0.5458, 0.4674),Vector2(0.5366, 0.4711),Vector2(0.5366, 0.4842),Vector2(0.5504, 0.4907),Vector2(0.5517, 0.5130),Vector2(0.5643, 0.5130),Vector2(0.5801, 0.5345),Vector2(0.5873, 0.5354),Vector2(0.5920, 0.5289),Vector2(0.5953, 0.5074),Vector2(0.6051, 0.5047),Vector2(0.6084, 0.4972),Vector2(0.6183, 0.4972),Vector2(0.6183, 0.4916),Vector2(0.6111, 0.4879),Vector2(0.6084, 0.4786),Vector2(0.6084, 0.4479),Vector2(0.6322, 0.4376),Vector2(0.6295, 0.4106),Vector2(0.6223, 0.4088),Vector2(0.6216, 0.3994),Vector2(0.6045, 0.3966),Vector2(0.6071, 0.3659),Vector2(0.6032, 0.3650),Vector2(0.6025, 0.3547),Vector2(0.5893, 0.3547),Vector2(0.5887, 0.3622),Vector2(0.5788, 0.3622),Vector2(0.5768, 0.3529)],
}

var _cb: Callable
var _ribbon_buttons := {}
var _outline_layer: Control
var _built := false

func _ready() -> void:
	size = MAP_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS

func setup(cb: Callable) -> void:
	_cb = cb
	if not _built:
		_build()
	refresh()

func _img_rect() -> Rect2:
	var scale := minf(MAP_SIZE.x / IMG_W, MAP_SIZE.y / IMG_H)
	var w := IMG_W * scale
	var h := IMG_H * scale
	return Rect2((MAP_SIZE.x - w) * 0.5, (MAP_SIZE.y - h) * 0.5, w, h)

func _build() -> void:
	_built = true
	var frame := Panel.new()
	frame.position = Vector2.ZERO
	frame.size = MAP_SIZE
	frame.add_theme_stylebox_override("panel", UIStyle.flat(Color("#0b1410"), 14, Color("#6b5a3a"), 2))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	var img := TextureRect.new()
	img.texture = USER_MAP_TEX
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.position = Vector2.ZERO
	img.size = MAP_SIZE
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(img)

	var ir := _img_rect()
	_outline_layer = RouteOutlineLayer.new()
	add_child(_outline_layer)
	for r in RouteData.regions():
		var rid := String(r["id"])
		var accent := Color(String(r.get("accent", "#9be564")))
		_outline_layer.accent_colors[rid] = accent
		var shapes: Array = []
		if OUTLINES.has(rid):
			var pts: Array = []
			for uv in OUTLINES[rid]:
				pts.append(Vector2(ir.position.x + uv.x * ir.size.x, ir.position.y + uv.y * ir.size.y))
			shapes.append(PackedVector2Array(pts))
		_outline_layer.polygons[rid] = shapes
	for r in RouteData.regions():
		var rid := String(r["id"])
		if not HOTSPOTS.has(rid):
			continue
		var hr: Rect2 = HOTSPOTS[rid]
		var area := Rect2(ir.position.x + hr.position.x * ir.size.x, ir.position.y + hr.position.y * ir.size.y, hr.size.x * ir.size.x, hr.size.y * ir.size.y)
		var btn := Button.new()
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.position = area.position
		btn.size = area.size
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.tooltip_text = RouteData.region_tooltip(r)
		btn.pressed.connect(_on_zone_pressed.bind(rid))
		btn.mouse_entered.connect(_set_hover.bind(rid))
		btn.mouse_exited.connect(_set_hover.bind(""))
		add_child(btn)

	for r in RouteData.regions():
		var rid := String(r["id"])
		var rb := Button.new()
		rb.position = RIBBON_POS.get(rid, Vector2(20, 20))
		rb.size = RIBBON_SIZE
		rb.focus_mode = Control.FOCUS_NONE
		rb.clip_text = true
		rb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UIStyle.style_button(rb, Color(0.05, 0.07, 0.06, 0.9), Color(0.12, 0.17, 0.13, 0.95), Color(0.03, 0.04, 0.04, 0.95), Color(0.96, 0.94, 0.86), 12, 8)
		rb.pressed.connect(_on_zone_pressed.bind(rid))
		rb.mouse_entered.connect(_set_hover.bind(rid))
		rb.mouse_exited.connect(_set_hover.bind(""))
		add_child(rb)
		_ribbon_buttons[rid] = rb
	_update_texts()

func _set_hover(rid: String) -> void:
	if _outline_layer != null:
		_outline_layer.set_hover(rid)

func refresh() -> void:
	_update_texts()

func _update_texts() -> void:
	for r in RouteData.regions():
		var rid := String(r["id"])
		if not _ribbon_buttons.has(rid):
			continue
		var rb: Button = _ribbon_buttons[rid]
		var m := RouteData.region_mastery(rid)
		var scopes := RouteData.scopes_in_region(rid)
		rb.text = "%s · %d章 · 掌握 %d%%" % [RouteData.region_title(r), scopes.size(), int(m.get("score", 0))]
		rb.tooltip_text = RouteData.region_tooltip(r)

func _on_zone_pressed(rid: String) -> void:
	if _cb.is_valid():
		_cb.call(rid)
