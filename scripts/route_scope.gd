extends Control
## 游戏路线 · 章节地图：该语法板块的知识点地图，一道道小关卡沿道路串联（颜色=掌握等级，可自由选择关卡）。

const UIStyle := preload("res://scripts/ui_style.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const GrammarData := preload("res://scripts/grammar_data.gd")
const RouteData := preload("res://scripts/route_data.gd")
const LearnData := preload("res://scripts/learn_data.gd")
const Selection := preload("res://scripts/selection.gd")
const RoutePin := preload("res://scripts/route_pin.gd")
const LevelProgressBar := preload("res://scripts/level_progress_bar.gd")

var sfx
var region_id := "infantry"
var region: Dictionary = {}
var scope_id := ""
var scope_data: Dictionary = {}
var origin := "game"
var nodes: Array = []
var node_positions: Array = []
var node_pins: Array = []
var node_colors: Array = []
var node_locked: Array = []
var node_title_layout: Array = []
var selected_index := 0
var info_title: Label
var info_detail: Label
var info_progress_bar: Control
var info_progress_label: Label
var start_btn: Button

## 各章节知识点在底图上的手选位置（1200×760 屏幕坐标）：贴合地图本身道路/地标，不额外画线。
const NODE_POS := {
	"noun_article": [Vector2(480, 450), Vector2(670, 380)],
	"pronoun_numeral": [Vector2(330, 330), Vector2(570, 290), Vector2(820, 360)],
	"adj_adv": [Vector2(560, 420), Vector2(850, 360), Vector2(300, 450)],
	"prep_conj": [Vector2(560, 400)],
	"verb_modal": [Vector2(500, 300), Vector2(640, 360), Vector2(740, 450)],
	"tense": [Vector2(700, 270), Vector2(775, 350), Vector2(660, 430), Vector2(530, 480), Vector2(420, 440), Vector2(500, 340), Vector2(465, 215), Vector2(590, 275), Vector2(340, 490)],
	"passive": [Vector2(630, 230), Vector2(500, 330), Vector2(560, 440), Vector2(450, 480)],
	"sentence_kind": [Vector2(690, 280), Vector2(570, 300), Vector2(450, 250), Vector2(540, 420), Vector2(720, 450)],
	"communication": [Vector2(360, 300), Vector2(500, 300), Vector2(650, 240), Vector2(760, 370), Vector2(560, 460)],
	"object_clause": [Vector2(600, 330), Vector2(720, 440)],
	"relative_adverbial_clause": [Vector2(520, 330), Vector2(820, 360), Vector2(760, 475)],
	"nonfinite": [Vector2(480, 210), Vector2(640, 280), Vector2(350, 350), Vector2(780, 430)],
	"special_structure": [Vector2(380, 270), Vector2(580, 320), Vector2(720, 400), Vector2(860, 300)],
}

func _ready() -> void:
	theme = UIStyle.make_theme()
	sfx = SfxScript.new()
	add_child(sfx)
	origin = String(Selection.grammar_route_origin)
	scope_id = String(Selection.grammar_route_scope)
	if scope_id == "" or GrammarData.scope_by_id(scope_id).is_empty():
		region_id = String(Selection.grammar_route_region)
		if RouteData.region_by_id(region_id).is_empty():
			region_id = String(RouteData.regions()[0]["id"])
		var sc: Array = RouteData.scopes_in_region(region_id)
		scope_id = String(sc[0]) if not sc.is_empty() else ""
	region_id = RouteData.region_id_for_scope(scope_id) if scope_id != "" else region_id
	region = RouteData.region_by_id(region_id)
	if region.is_empty():
		region_id = String(RouteData.regions()[0]["id"])
		region = RouteData.region_by_id(region_id)
	scope_data = GrammarData.scope_by_id(scope_id)
	nodes = RouteData.nodes_for_scope(scope_id)
	node_positions = NODE_POS.get(scope_id, _calc_positions(nodes.size()))
	if node_positions.size() != nodes.size():
		node_positions = _calc_positions(nodes.size())
	_compute_title_layout()
	selected_index = RouteData.next_unlocked_index(scope_id)
	if selected_index < 0:
		selected_index = maxi(0, nodes.size() - 1)
	_build_ui()

func _calc_positions(n: int) -> Array:
	var out: Array = []
	if n <= 0:
		return out
	if n == 1:
		return [Vector2(600, 370)]
	if n == 2:
		return [Vector2(430, 400), Vector2(780, 330)]
	var cols := 3
	var rows := int(ceil(float(n) / float(cols)))
	var ys: Array = [320.0, 440.0] if rows <= 2 else [245.0, 375.0, 505.0]
	for i in n:
		var row := i / cols
		var col := i % cols
		var rem := mini(cols, n - row * cols)
		var xs: Array
		if rem <= 1:
			xs = [600.0]
		elif rem == 2:
			xs = [390.0, 810.0]
		else:
			xs = [270.0, 600.0, 930.0]
		var x: float = float(xs[col]) if row % 2 == 0 else float(xs[rem - 1 - col])
		var y: float = float(ys[mini(row, ys.size() - 1)])
		out.append(Vector2(x, y))
	return out

func _build_ui() -> void:
	var accent := Color(String(region.get("accent", "#c9b36a")))
	var bg := TextureRect.new()
	bg.texture = load(RouteData.chapter_bg(scope_id))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(1200, 760)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_add_scrim(Rect2(0, 0, 1200, 150), Color(0.015, 0.035, 0.03, 0.70), true)

	var crumb := Label.new()
	crumb.text = "%s / %s / %s" % ["知识地图" if origin == "learn" else "游戏路线", RouteData.region_title(region), String(scope_data.get("title", scope_id))]
	crumb.position = Vector2(60, 14)
	crumb.add_theme_font_size_override("font_size", 13)
	crumb.add_theme_color_override("font_color", Color("#cfe0d0"))
	crumb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	crumb.add_theme_constant_override("outline_size", 4)
	add_child(crumb)

	var title := Label.new()
	title.text = "%s · 关卡地图" % String(scope_data.get("title", scope_id))
	title.position = Vector2(60, 36)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#f6f4e8"))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	title.add_theme_constant_override("outline_size", 7)
	add_child(title)

	var desc := Label.new()
	desc.text = String(scope_data.get("desc", ""))
	desc.position = Vector2(60, 80)
	desc.size = Vector2(900, 24)
	desc.clip_text = true
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Color("#dfe8da"))
	desc.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	desc.add_theme_constant_override("outline_size", 4)
	add_child(desc)

	var back := Button.new()
	back.text = "返回区域"
	back.position = Vector2(40, 716)
	back.size = Vector2(150, 38)
	back.focus_mode = Control.FOCUS_NONE
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 15, 9)
	UIStyle.add_button_sfx(back, sfx)
	back.pressed.connect(_on_back_pressed)
	add_child(back)

	var unit := GrammarData.unit_by_id(String(scope_data.get("unit", "")))
	var m := RouteData.scope_mastery(scope_id)
	var cleared_n := RouteData.scope_cleared_count(scope_id)
	var info := Label.new()
	info.position = Vector2(60, 112)
	info.add_theme_font_size_override("font_size", 14)
	info.add_theme_color_override("font_color", Color("#f0eedd"))
	info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	info.add_theme_constant_override("outline_size", 5)
	info.text = "兵种：%s（%s · %s） · 知识点 %d 个 · 已通关 %d/%d · 掌握度 %d%%" % [
		String(unit.get("name", "")), String(unit.get("role", "")),
		"选择题" if String(unit.get("qtype", "choice")) == "choice" else "填空题",
		nodes.size(), cleared_n, nodes.size(), int(m.get("score", 0))]
	add_child(info)

	# 图例
	var legend := HBoxContainer.new()
	legend.position = Vector2(800, 112)
	legend.add_theme_constant_override("separation", 12)
	add_child(legend)
	var lt := Label.new()
	lt.text = "掌握等级："
	lt.add_theme_font_size_override("font_size", 12)
	lt.add_theme_color_override("font_color", Color("#cfd8cc"))
	lt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	lt.add_theme_constant_override("outline_size", 4)
	legend.add_child(lt)
	for item in [["未接触", "new"], ["初步了解", "intro"], ["熟悉", "familiar"], ["精通", "mastered"]]:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(11, 11)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", UIStyle.flat(LearnData.level_color(String(item[1])), 6))
		legend.add_child(dot)
		var lb := Label.new()
		lb.text = String(item[0])
		lb.add_theme_font_size_override("font_size", 12)
		lb.add_theme_color_override("font_color", Color("#e8eee4"))
		lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		lb.add_theme_constant_override("outline_size", 4)
		legend.add_child(lb)

	# 关卡节点
	for i in nodes.size():
		_build_node(i)
	_build_info_panel(accent)
	_refresh_selection()
	queue_redraw()

func _add_scrim(rect: Rect2, col: Color, from_top: bool) -> void:
	var p := ColorRect.new()
	p.position = rect.position
	p.size = rect.size
	p.color = col
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	for i in 6:
		var t := float(i) / 6.0
		var bar := ColorRect.new()
		bar.color = col
		bar.color.a = col.a * (1.0 - t) * 0.55
		if from_top:
			bar.position = Vector2(rect.position.x, rect.position.y + rect.size.y + i * 6.0)
		else:
			bar.position = Vector2(rect.position.x, rect.position.y - (i + 1) * 6.0)
		bar.size = Vector2(rect.size.x, 6.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)

const TITLE_PLACE_WIDTH := 280.0
const TITLE_PLACE_HEIGHT := 26.0
const HEADER_BOTTOM := 150.0
const INFO_PANEL_TOP := 538.0

## 节点标题不固定放下面，而是尝试放到节点左/右侧并微调上下偏移，避开头部文字、底部信息面板、其他节点与其他标题。
func _compute_title_layout() -> void:
	node_title_layout.clear()
	var placed: Array = []
	var offsets := [0.0, -28.0, 28.0, -56.0, 56.0]
	for i in nodes.size():
		var p: Vector2 = node_positions[i]
		var chosen: Dictionary = {}
		var found := false
		for off in offsets:
			for side in ["right", "left"]:
				var r := _title_rect_for(p, String(side), float(off))
				if r.position.x < 8.0 or r.end.x > 1192.0:
					continue
				if r.position.y < HEADER_BOTTOM or r.end.y > INFO_PANEL_TOP - 6.0:
					continue
				if _title_hits_nodes(r, i) or _title_hits_any(r, placed):
					continue
				chosen = {"side": String(side), "offset": float(off)}
				found = true
				break
			if found:
				break
		if not found:
			# 极端拥挤时退让：选一个遮挡最少的位置
			var best_side := "right" if p.x < 700.0 else "left"
			var best_off := 0.0
			var best_score := 1e9
			for off in offsets:
				for side in ["right", "left"]:
					var r2 := _title_rect_for(p, String(side), float(off))
					var score := 0.0
					for j in nodes.size():
						if j == i:
							continue
						var q: Vector2 = node_positions[j]
						score += _rect_overlap_area(r2, Rect2(q.x - 40.0, q.y - 40.0, 80.0, 80.0))
					for pr in placed:
						score += _rect_overlap_area(r2, pr)
					score += maxf(0.0, HEADER_BOTTOM - r2.position.y) * r2.size.x
					score += maxf(0.0, r2.end.y - (INFO_PANEL_TOP - 6.0)) * r2.size.x
					score += maxf(0.0, 8.0 - r2.position.x) * r2.size.y + maxf(0.0, r2.end.x - 1192.0) * r2.size.y
					if score < best_score:
						best_score = score
						best_side = String(side)
						best_off = float(off)
			chosen = {"side": best_side, "offset": best_off}
		node_title_layout.append(chosen)
		placed.append(_title_rect_for(p, String(chosen["side"]), float(chosen["offset"])))

func _title_rect_for(p: Vector2, side: String, offset: float) -> Rect2:
	var r := Rect2(p.x + 24.0 + 12.0, p.y - TITLE_PLACE_HEIGHT * 0.5 + offset, TITLE_PLACE_WIDTH, TITLE_PLACE_HEIGHT)
	if side == "left":
		r.position.x = p.x - 24.0 - 12.0 - TITLE_PLACE_WIDTH
	return r

func _title_hits_nodes(r: Rect2, skip: int) -> bool:
	for j in nodes.size():
		if j == skip:
			continue
		var q: Vector2 = node_positions[j]
		if r.intersects(Rect2(q.x - 40.0, q.y - 40.0, 80.0, 80.0)):
			return true
	return false

func _title_hits_any(r: Rect2, rects: Array) -> bool:
	for other in rects:
		if r.intersects(other):
			return true
	return false

func _rect_overlap_area(a: Rect2, b: Rect2) -> float:
	var inter := a.intersection(b)
	return inter.size.x * inter.size.y if inter.has_area() else 0.0

func _title_cfg(i: int) -> Dictionary:
	if i < 0 or i >= node_title_layout.size():
		return {"title_side": "below", "title_offset": 0.0}
	var lay: Dictionary = node_title_layout[i]
	return {"title_side": String(lay.get("side", "below")), "title_offset": float(lay.get("offset", 0.0))}

func _build_node(i: int) -> void:
	var node: Dictionary = nodes[i]
	var pin: Control = RoutePin.new()
	var cfg := {
		"index": i, "number": i + 1, "compact": true, "show_title": true,
		"title": String(node.get("title", "")),
		"level_color": LearnData.level_color("new"),
		"states": RouteData.node_question_states(scope_id, String(node["id"])),
	}
	cfg.merge(_title_cfg(i), true)
	pin.configure(cfg)
	add_child(pin)
	var pos: Vector2 = node_positions[i]
	pin.position = pos - pin.center_point()
	pin.clicked.connect(_on_node_pressed)
	pin.mouse_entered.connect(pin.set_hovered.bind(true))
	pin.mouse_exited.connect(pin.set_hovered.bind(false))
	node_pins.append(pin)

func _build_info_panel(accent: Color) -> void:
	var panel := Panel.new()
	panel.position = Vector2(60, 538)
	panel.size = Vector2(1080, 160)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(Color(0.035, 0.07, 0.058, 0.93), 14, Color(0.78, 0.68, 0.42, 0.45), 1))
	add_child(panel)
	info_title = Label.new()
	info_title.position = Vector2(24, 8)
	info_title.size = Vector2(760, 28)
	info_title.clip_text = true
	info_title.add_theme_font_size_override("font_size", 20)
	info_title.add_theme_color_override("font_color", accent.lightened(0.25))
	panel.add_child(info_title)
	info_detail = Label.new()
	info_detail.position = Vector2(24, 38)
	info_detail.size = Vector2(800, 84)
	info_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_detail.add_theme_font_size_override("font_size", 14)
	info_detail.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	panel.add_child(info_detail)
	info_progress_bar = LevelProgressBar.new()
	info_progress_bar.position = Vector2(24, 128)
	info_progress_bar.size = Vector2(800, 10)
	panel.add_child(info_progress_bar)
	info_progress_label = Label.new()
	info_progress_label.position = Vector2(846, 118)
	info_progress_label.size = Vector2(210, 22)
	info_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_progress_label.add_theme_font_size_override("font_size", 12)
	info_progress_label.add_theme_color_override("font_color", UIStyle.COL_MUTED)
	panel.add_child(info_progress_label)
	start_btn = Button.new()
	start_btn.position = Vector2(856, 48)
	start_btn.size = Vector2(198, 54)
	start_btn.focus_mode = Control.FOCUS_NONE
	start_btn.pressed.connect(_on_start_pressed)
	UIStyle.add_button_sfx(start_btn, sfx)
	panel.add_child(start_btn)

func _refresh_selection() -> void:
	node_colors.clear()
	node_locked.clear()
	for i in nodes.size():
		var node: Dictionary = nodes[i]
		var m := RouteData.node_mastery(scope_id, String(node["id"]))
		var level := String(m.get("level", "new"))
		var col := LearnData.level_color(level)
		var locked := not RouteData.node_unlocked(scope_id, i)
		var cleared := LearnData.level_cleared(RouteData.node_key(scope_id, String(node["id"])))
		node_colors.append(col)
		node_locked.append(locked)
		var pin: Control = node_pins[i]
		pin.set_meta("level_color", col)
		pin.set_meta("locked", locked)
		pin.set_meta("states", RouteData.node_question_states(scope_id, String(node["id"])))
		pin.set_meta("title", String(node.get("title", "")))
		pin.set_meta("cleared", cleared)
		pin.set_meta("level", level)
		pin.set_meta("score", int(m.get("score", 0)))
		_apply_pin(i)
	_update_info()

func _apply_pin(i: int) -> void:
	if i < 0 or i >= node_pins.size():
		return
	var old: Control = node_pins[i]
	var col: Color = node_colors[i]
	var locked: bool = node_locked[i]
	var pin: Control = RoutePin.new()
	var cfg := {
		"index": i, "number": old.get_meta("n", i + 1), "compact": true, "show_title": true,
		"title": String(old.get_meta("title", "")),
		"level_color": col, "states": old.get_meta("states", []),
		"locked": locked, "selected": i == selected_index,
	}
	cfg.merge(_title_cfg(i), true)
	pin.configure(cfg)
	# 复用信号和位置
	pin.position = old.position
	pin.name = old.name
	var idx := node_pins.find(old)
	pin.clicked.connect(_on_node_pressed)
	pin.mouse_entered.connect(pin.set_hovered.bind(true))
	pin.mouse_exited.connect(pin.set_hovered.bind(false))
	remove_child(old)
	old.queue_free()
	add_child(pin)
	pin.position = node_positions[idx] - pin.center_point()
	node_pins[idx] = pin

func _on_node_hover(i: int, inside: bool) -> void:
	if i >= 0 and i < node_pins.size():
		(node_pins[i] as Control).set_hovered(inside)

func _on_node_pressed(i: int) -> void:
	selected_index = i
	sfx.play("click")
	_refresh_pins_selected()

func _refresh_pins_selected() -> void:
	for i in nodes.size():
		(node_pins[i] as Control).set_selected(i == selected_index)
	_update_info()

func _update_info() -> void:
	if selected_index < 0 or selected_index >= nodes.size():
		return
	var node: Dictionary = nodes[selected_index]
	var key := RouteData.node_key(scope_id, String(node["id"]))
	var m := RouteData.node_mastery(scope_id, String(node["id"]))
	var level := String(m.get("level", "new"))
	var cleared := LearnData.level_cleared(key)
	var prog := RouteData.node_progress(scope_id, String(node["id"]))
	if info_progress_bar != null:
		info_progress_bar.configure(prog.get("states", []))
	if info_progress_label != null:
		info_progress_label.text = "已掌握 %d/%d 题" % [int(prog.get("green", 0)), int(prog.get("total", 0))]
	var unit := GrammarData.unit_by_id(String(scope_data.get("unit", "")))
	var unit_name := String(unit.get("name", ""))
	var qtype_text := "选择题" if String(unit.get("qtype", "choice")) == "choice" else "填空题"
	var attempts := int(m.get("attempts", 0))
	var correct := int(m.get("correct", 0))
	var acc_pct := int(round(float(m.get("accuracy", 0.0)) * 100.0))
	info_title.text = "%s · 第 %d 关" % [String(node["title"]), selected_index + 1]
	var lines: Array = []
	lines.append("共 %d 关 · 兵种 %s（%s · %s） · 本关题目 %d 道" % [nodes.size(), unit_name, String(unit.get("role", "")), qtype_text, int(node.get("count", 0))])
	if attempts > 0:
		lines.append("掌握：%s · 掌握度 %d%% · 答对 %d/%d · 正确率 %d%% · 错题 %d（到期 %d）" % [String(m.get("level_label", "未接触")), int(m.get("score", 0)), correct, attempts, acc_pct, int(m.get("wrong_count", 0)), int(m.get("due_count", 0))])
	else:
		lines.append("掌握：未接触 · 还没有在这个知识点答过题")
	if cleared:
		lines.append("状态：已通关 · 本关全部 %d 道题均已达到答对≥6次且正确率≥90%%" % int(prog.get("total", 0)))
	else:
		lines.append("状态：可挑战 · 全部题目变绿才通关（答对≥6次且正确率≥90%变绿，未达标黄色，未做为空）")
	info_detail.text = "\n".join(lines)
	start_btn.disabled = false
	start_btn.text = "再刷一次" if cleared else "开始本关"
	UIStyle.style_button(start_btn, UIStyle.COL_ACCENT, Color("#b4f27d"), Color("#7cc24c"), Color("#10231b"), 20, 10)

func _on_start_pressed() -> void:
	if selected_index < 0 or selected_index >= nodes.size():
		return
	if not RouteData.node_unlocked(scope_id, selected_index):
		return
	var node: Dictionary = nodes[selected_index]
	Selection.grammar_route_origin = origin
	Selection.grammar_route_region = region_id
	Selection.grammar_route_scope = scope_id
	Selection.grammar_route_level = String(node["id"])
	Selection.grammar_scopes = [scope_id]
	Selection.grammar_select_page = 1
	get_tree().change_scene_to_file("res://scenes/grammar_battle.tscn")

func _on_back_pressed() -> void:
	Selection.grammar_route_scope = scope_id
	Selection.grammar_route_level = ""
	get_tree().change_scene_to_file("res://scenes/route_region.tscn")
