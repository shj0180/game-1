extends Node3D

const UIStyle := preload("res://scripts/ui_style.gd")
const LowPoly3D := preload("res://scripts/lowpoly3d_factory.gd")
## 3D 战场原型（2.5D Billboard）：
## 真 3D 地面 + 45° 俯视相机 + 实时阴影 + 夜景雾效，
## 占位单位暂用现有 SVG 贴图做成 Sprite3D，后续可直接替换为 FBX/GLB 模型。

const GROUND_TEX := "res://data/sprites/grammar/ground_3d.png"
const ALLY_BASE_TEX := "res://data/sprites/grammar/base_ally_iso.svg"
const ENEMY_BASE_TEX := "res://data/sprites/grammar/base_enemy_iso.svg"
const ALLY_DEFS := [
	{"kind": "swordsman", "x": -10.6, "z": 1.0},
	{"kind": "archer", "x": -8.2, "z": -0.9},
	{"kind": "cleric", "x": -5.8, "z": 1.2},
	{"kind": "warlock", "x": -3.6, "z": -1.2},
	{"kind": "curse", "x": -1.4, "z": 0.2},
]
const ENEMY_DEFS := [
	{"kind": "grunt", "x": 10.8, "z": 1.0},
	{"kind": "ghoul", "x": 8.4, "z": -0.9},
	{"kind": "troll", "x": 6.0, "z": 1.2},
	{"kind": "gargoyle", "x": 3.8, "z": -1.1},
	{"kind": "ogre", "x": 1.9, "z": 0.3},
]
const PROP_TREES := [
	Vector3(-15.5, 0, -4.6), Vector3(-12.0, 0, 5.0), Vector3(-8.5, 0, -5.4), Vector3(-5.0, 0, 5.8),
	Vector3(-1.5, 0, -5.2), Vector3(2.0, 0, 5.6), Vector3(5.5, 0, -5.4), Vector3(9.0, 0, 5.4),
	Vector3(12.5, 0, -4.8), Vector3(15.5, 0, 4.8), Vector3(-16.0, 0, 2.6),
	Vector3(15.0, 0, 3.2), Vector3(-10.0, 0, -3.6), Vector3(10.5, 0, -3.6),
]
const PROP_ROCKS := [
	Vector3(-12.4, 0, -3.6), Vector3(-7.5, 0, 3.8), Vector3(-2.8, 0, -3.8), Vector3(2.6, 0, 3.8),
	Vector3(7.6, 0, -3.7), Vector3(12.2, 0, 3.7), Vector3(14.6, 0, -3.2), Vector3(-14.6, 0, 3.4),
]

var cam: Camera3D
var cam_yaw := deg_to_rad(-15.0)
var cam_elev := deg_to_rad(45.0)
var cam_dist := 29.0
var _dragging := false
var _time := 0.0
var _units: Array = []
var _projectiles: Array = []
var _dust: Array = []
var _sfx: Node

func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_props()
	_build_bases()
	_build_units()
	_build_camera()
	_build_ui()
	_update_camera()

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070d18")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.44, 0.52, 0.72)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.20, 0.32)
	env.fog_density = 0.010
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-50, -32, 0)
	moon.light_color = Color(0.82, 0.86, 1.0)
	moon.light_energy = 1.8
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 70.0
	add_child(moon)

	for x in [-12.6, 12.6]:
		var fire := OmniLight3D.new()
		fire.position = Vector3(x, 2.2, 2.6)
		fire.light_color = Color(1.0, 0.62, 0.28)
		fire.light_energy = 2.4
		fire.omni_range = 12.0
		add_child(fire)

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(36, 18)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(GROUND_TEX)
	mat.albedo_color = Color(1.3, 1.3, 1.35)
	mat.roughness = 1.0
	mat.specular = 0.08
	plane.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position = Vector3(0, 0, 0)
	add_child(mi)

func _build_props() -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color("#3b2c1e")
	trunk_mat.roughness = 1.0
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color("#1d3a26")
	leaf_mat.roughness = 1.0
	var leaf_mat2 := StandardMaterial3D.new()
	leaf_mat2.albedo_color = Color("#274a2f")
	leaf_mat2.roughness = 1.0
	for p in PROP_TREES:
		var sc := 0.85 + fposmod(p.x * 0.37, 0.5)
		var tree := Node3D.new()
		tree.position = p
		tree.scale = Vector3(sc, sc, sc)
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.10
		tm.bottom_radius = 0.18
		tm.height = 1.1
		tm.radial_segments = 6
		tm.rings = 1
		trunk.mesh = tm
		trunk.material_override = trunk_mat
		trunk.position = Vector3(0, 0.55, 0)
		tree.add_child(trunk)
		var f1 := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.85
		cm.height = 2.0
		cm.radial_segments = 7
		cm.rings = 1
		f1.mesh = cm
		f1.material_override = leaf_mat
		f1.position = Vector3(0, 1.7, 0)
		tree.add_child(f1)
		var f2 := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.0
		cm2.bottom_radius = 0.62
		cm2.height = 1.5
		cm2.radial_segments = 7
		cm2.rings = 1
		f2.mesh = cm2
		f2.material_override = leaf_mat2
		f2.position = Vector3(0, 2.75, 0)
		tree.add_child(f2)
		add_child(tree)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#4a505a")
	rock_mat.roughness = 0.95
	for p in PROP_ROCKS:
		var rock := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.55
		sp.height = 0.7
		sp.radial_segments = 7
		sp.rings = 4
		rock.mesh = sp
		rock.material_override = rock_mat
		rock.position = p + Vector3(0, 0.22, 0)
		rock.scale = Vector3(1.0 + fposmod(p.z, 0.4), 0.55, 0.8 + fposmod(p.x, 0.3))
		rock.rotation_degrees.y = p.x * 17.0
		add_child(rock)

func _build_bases() -> void:
	var ally := LowPoly3D.make_base("ally")
	ally.scale = Vector3(0.82, 0.82, 0.82)
	ally.position = Vector3(-12.4, 0.0, 0.0)
	ally.name = "AllyBase"
	add_child(ally)
	var enemy := LowPoly3D.make_base("enemy")
	enemy.scale = Vector3(0.82, 0.82, 0.82)
	enemy.position = Vector3(12.4, 0.0, 0.0)
	enemy.rotation_degrees.y = 180.0
	enemy.name = "EnemyBase"
	add_child(enemy)

const GLB_WALK_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform float phase = 0.0;
uniform float stride = 0.55;
uniform float hip_y = 0.95;
uniform vec3 tint : source_color = vec3(1.0);
void vertex() {
	float side = sign(VERTEX.z);
	float w = clamp((hip_y - VERTEX.y) / 0.28, 0.0, 1.0);
	float mask = step(abs(VERTEX.z), 0.50) * step(VERTEX.y, hip_y);
	float ang = sin(phase + (side > 0.0 ? 0.0 : 3.14159265)) * stride * w * mask;
	float c = cos(ang);
	float s = sin(ang);
	vec2 p = VERTEX.xy - vec2(0.0, hip_y);
	VERTEX.xy = vec2(c * p.x - s * p.y, s * p.x + c * p.y) + vec2(0.0, hip_y);
}
void fragment() {
	ALBEDO = COLOR.rgb * tint;
	METALLIC = 0.45;
	ROUGHNESS = 0.45;
}
"""

var _glb_shader: Shader

const FOOTMAN_ANIM_LOOPS := ["Idle", "Walk"]
const FOOTMAN_ANIM_BUTTONS := [["待机", "Idle"], ["行走", "Walk"], ["攻击", "Attack"], ["受击", "Hit"], ["倒地", "Death"]]

func _make_glb_unit(path: String, tint: Color) -> Node3D:
	var m: Node3D = load(path).instantiate()
	var ap: AnimationPlayer = null
	for n in m.find_children("*", "AnimationPlayer", true, false):
		ap = n
	if ap != null and ap.has_animation("Walk"):
		for an in ap.get_animation_list():
			var a: Animation = ap.get_animation(an)
			a.loop_mode = Animation.LOOP_LINEAR if FOOTMAN_ANIM_LOOPS.has(String(an)) else Animation.LOOP_NONE
		ap.play("Walk")
		ap.seek(0.0, true)
		m.set_meta("anim_player", ap)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.metallic = 0.35
		mat.roughness = 0.5
		mat.vertex_color_use_as_albedo = true
		_apply_material_recursive(m, mat)
		return m
	if _glb_shader == null:
		_glb_shader = Shader.new()
		_glb_shader.code = GLB_WALK_SHADER
	var smat := ShaderMaterial.new()
	smat.shader = _glb_shader
	smat.set_shader_parameter("tint", tint)
	smat.set_shader_parameter("phase", 0.0)
	_apply_material_recursive(m, smat)
	m.set_meta("walk_mat", smat)
	return m

func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for ch in node.get_children():
		_apply_material_recursive(ch, mat)

func _build_units() -> void:
	for d in ALLY_DEFS:
		var kind := String(d["kind"])
		var model: Node3D
		var sc := 0.72
		if kind == "swordsman" and ResourceLoader.exists("res://data/models/footmen_rigged.glb"):
			model = _make_glb_unit("res://data/models/footmen_rigged.glb", Color(1, 1, 1))
			sc = 0.9
		elif kind == "swordsman" and ResourceLoader.exists("res://data/models/footmen_lowpoly.glb"):
			model = _make_glb_unit("res://data/models/footmen_lowpoly.glb", Color(1, 1, 1))
			sc = 0.9
		else:
			model = LowPoly3D.make_unit(kind)
		model.name = "Ally_" + kind
		model.scale = Vector3(sc, sc, sc)
		add_child(model)
		var u: Dictionary = {
			"node": model, "x": float(d["x"]), "z": float(d["z"]), "base_y": 0.0,
			"dir": 1.0, "speed": 1.5 + fposmod(float(d["x"]) * 0.31, 0.5),
			"x0": -11.2, "x1": 0.0, "phase": fposmod(float(d["x"]) * 1.7, 6.0),
			"face_y": 0.0, "step": fposmod(float(d["x"]) * 0.9, 6.0), "last_step": -1,
			"walk_mat": model.get_meta("walk_mat") if model.has_meta("walk_mat") else null,
			"anim_player": model.get_meta("anim_player") if model.has_meta("anim_player") else null,
			"anim_state": "Walk", "loop_anim": "Walk",
		}
		_units.append(u)
		if u["anim_player"] != null:
			(u["anim_player"] as AnimationPlayer).animation_finished.connect(_on_footman_anim_finished.bind(u))
	for d in ENEMY_DEFS:
		var model: Node3D = LowPoly3D.make_unit(String(d["kind"]))
		model.name = "Enemy_" + String(d["kind"])
		var sc := 0.72
		if String(d["kind"]) == "ogre":
			sc = 0.78
		if String(d["kind"]) == "gargoyle":
			sc = 0.66
		model.scale = Vector3(sc, sc, sc)
		model.rotation_degrees.y = 180.0
		add_child(model)
		_units.append({
			"node": model, "x": float(d["x"]), "z": float(d["z"]), "base_y": 0.0,
			"dir": -1.0, "speed": 1.2 + fposmod(float(d["x"]) * 0.27, 0.5),
			"x0": 11.2, "x1": 0.0, "phase": fposmod(float(d["x"]) * 1.3, 6.0),
			"face_y": 180.0, "step": fposmod(float(d["x"]) * 0.7, 6.0), "last_step": -1,
		})
	# 箭矢/法术投射物
	var arrow_mesh := BoxMesh.new()
	arrow_mesh.size = Vector3(0.75, 0.09, 0.09)
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.albedo_color = Color("#ffd257")
	arrow_mat.emission_enabled = true
	arrow_mat.emission = Color("#ffb347")
	arrow_mat.emission_energy_multiplier = 1.6
	for i in 3:
		var arrow := MeshInstance3D.new()
		arrow.mesh = arrow_mesh
		arrow.material_override = arrow_mat
		arrow.position = Vector3(-9.0 + i * 1.5, 1.35, -0.4 + i * 0.5)
		add_child(arrow)
		_projectiles.append({"node": arrow, "x": -9.0 + i * 1.5, "z": -0.4 + i * 0.5, "speed": 9.0 + i})

func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 36.0
	cam.near = 0.2
	cam.far = 160.0
	add_child(cam)
	cam.current = true

func _update_camera() -> void:
	var target := Vector3(0, 0.8, 0)
	var offset := Vector3(
		sin(cam_yaw) * cos(cam_elev),
		sin(cam_elev),
		cos(cam_yaw) * cos(cam_elev)
	) * cam_dist
	cam.position = target + offset
	cam.look_at(target, Vector3.UP)

func _process(delta: float) -> void:
	_time += delta
	for u in _units:
		var node: Node3D = u["node"]
		u["x"] = float(u["x"]) + float(u["dir"]) * float(u["speed"]) * delta
		if float(u["dir"]) > 0.0 and float(u["x"]) >= float(u["x1"]):
			u["x"] = float(u["x0"])
		elif float(u["dir"]) < 0.0 and float(u["x"]) <= float(u["x1"]):
			u["x"] = float(u["x0"])
		# 行走循环：步幅驱动腿/臂摆动 + 身体起伏 + 落脚步尘
		var is_glb: bool = String(node.name).begins_with("Ally_swordsman")
		var is_rigged: bool = u.get("anim_player") != null
		var walking: bool = (not is_rigged) or String(u.get("anim_state", "Walk")) == "Walk"
		var walk_speed: float = 7.2 + float(u["speed"]) * 1.4
		if walking:
			u["step"] = float(u["step"]) + delta * walk_speed
		var step_t: float = float(u["step"])
		var sw: float = sin(step_t)
		# 骨骼动画自带 root 起伏与侧摆，绑骨模型不再叠加整节点的跳动/摇摆
		var hop: float = 0.0 if is_rigged else absf(sw) * 0.05
		node.position = Vector3(float(u["x"]), float(u["base_y"]) + hop, float(u["z"]))
		node.rotation.x = 0.0 if is_rigged else sw * (0.07 if is_glb else 0.04)
		node.rotation.z = 0.0 if is_rigged else sw * (0.05 if is_glb else 0.03)
		var ap_ref = u.get("anim_player")
		if ap_ref != null:
			var ap := ap_ref as AnimationPlayer
			if walking and ap.has_animation("Walk"):
				var wl: float = maxf(0.05, ap.get_animation("Walk").length)
				ap.speed_scale = wl * walk_speed / TAU  # 一个 Walk 周期对应 step_t 的 2π
			else:
				ap.speed_scale = 1.0
		for ch in node.get_children():
			if ch.name == "LegLeft":
				ch.rotation.z = sw * 0.55
			elif ch.name == "LegRight":
				ch.rotation.z = -sw * 0.55
			elif ch.name == "ArmLeft":
				ch.rotation.z = -sw * 0.42 - 0.06
			elif ch.name == "ArmRight":
				ch.rotation.z = sw * 0.42
			elif ch.name == "ArmPivot":
				ch.rotation_degrees.z = sw * 35.0
		var wmat = u.get("walk_mat")
		if wmat != null:
			(wmat as ShaderMaterial).set_shader_parameter("phase", step_t)
		var step_idx: int = int(floor(step_t / PI))
		if walking and step_idx != int(u["last_step"]):
			u["last_step"] = step_idx
			_spawn_dust(float(u["x"]) - float(u["dir"]) * 0.35, float(u["z"]))
	for p in _projectiles:
		var node: Node3D = p["node"]
		p["x"] = float(p["x"]) + float(p["speed"]) * delta
		if float(p["x"]) > 12.0:
			p["x"] = -10.5
		node.position = Vector3(float(p["x"]), 1.35, float(p["z"]))
	for i in range(_dust.size() - 1, -1, -1):
		var d: Dictionary = _dust[i]
		d["life"] = float(d["life"]) + delta
		var t: float = float(d["life"]) / 0.45
		if t >= 1.0:
			(d["node"] as Node3D).queue_free()
			_dust.remove_at(i)
			continue
		var mat: StandardMaterial3D = d["mat"]
		mat.albedo_color.a = 0.5 * (1.0 - t)
		(d["node"] as Node3D).scale = Vector3(1.0 + t * 0.9, 0.3 + t * 0.35, 1.0 + t * 0.9)

func _spawn_dust(x: float, z: float) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.18
	sm.radial_segments = 6
	sm.rings = 3
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.68, 0.55, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.roughness = 1.0
	mi.material_override = mat
	mi.position = Vector3(x, 0.08, z)
	mi.scale = Vector3(1.0, 0.35, 1.0)
	add_child(mi)
	_dust.append({"node": mi, "mat": mat, "life": 0.0})

func _play_footman_anim(u: Dictionary, anim_name: String) -> void:
	var ap_ref = u.get("anim_player")
	if ap_ref == null:
		return
	var ap := ap_ref as AnimationPlayer
	if not ap.has_animation(anim_name):
		return
	u["anim_state"] = anim_name
	if FOOTMAN_ANIM_LOOPS.has(anim_name):
		u["loop_anim"] = anim_name
		u["last_step"] = int(floor(float(u["step"]) / PI))
	ap.speed_scale = 1.0
	ap.play(anim_name)
	ap.seek(0.0, true)

func _on_footman_anim_finished(anim_name: StringName, u: Dictionary) -> void:
	var st := String(u.get("anim_state", "Walk"))
	if (st == "Attack" or st == "Hit") and anim_name == st:
		_play_footman_anim(u, String(u.get("loop_anim", "Walk")))

func _set_demo_animation(anim_name: String) -> void:
	for u in _units:
		if u.get("anim_player") != null:
			_play_footman_anim(u, anim_name)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_dist = clampf(cam_dist - 1.5, 14.0, 38.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_dist = clampf(cam_dist + 1.5, 14.0, 38.0)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		cam_yaw -= mm.relative.x * 0.005
		cam_elev = clampf(cam_elev + mm.relative.y * 0.004, deg_to_rad(22.0), deg_to_rad(65.0))
		_update_camera()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.size = Vector2(1200, 760)
	ui.theme = UIStyle.make_theme()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var top := Panel.new()
	top.position = Vector2(0, 0)
	top.size = Vector2(1200, 46)
	top.add_theme_stylebox_override("panel", UIStyle.flat(Color(0.05, 0.08, 0.07, 0.88), 0, UIStyle.COL_BORDER, 0))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top)
	var title := Label.new()
	title.text = "3D 战场原型 · 45° 等距俯视（斜上） · 拖拽旋转 / 滚轮缩放"
	title.position = Vector2(20, 11)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color("#e7c46a"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(title)
	_add_hp_bar(ui, Vector2(610, 8), "我方大本营", 82.0, Color("#8fbf6a"), Color("#3f5a3a"))
	_add_hp_bar(ui, Vector2(880, 8), "敌方大本营", 74.0, Color("#e06a5a"), Color("#5a3a3a"))

	var info := Panel.new()
	info.position = Vector2(20, 648)
	info.size = Vector2(1160, 92)
	info.add_theme_stylebox_override("panel", UIStyle.flat(Color(0.05, 0.08, 0.07, 0.88), 12, UIStyle.COL_BORDER, 1))
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(info)
	var txt := Label.new()
	txt.text = "当前原型：地面 / 灯光 / 阴影 / 镜头 / 雾效为程序化生成；我方剑士为 Blender 绑骨导出的步兵模型（23 骨骼，5 段动画：Idle / Walk / Attack / Hit / Death）。\n其余兵种、怪物、大本营仍为程序化低多边形 3D 模型；左下角按钮可切换剑士演示动作，Walk 循环播放并随移速调速。"
	txt.position = Vector2(20, 14)
	txt.size = Vector2(1120, 68)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.add_theme_font_size_override("font_size", 14)
	txt.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.add_child(txt)

	var back := Button.new()
	back.text = "返回战斗"
	back.position = Vector2(20, 574)
	back.size = Vector2(150, 44)
	UIStyle.style_button(back, UIStyle.COL_PANEL_LIGHT, Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 16, 10)
	UIStyle.add_button_anim(back)
	back.pressed.connect(_on_back_pressed)
	ui.add_child(back)

	var anim_hint := Label.new()
	anim_hint.text = "步兵动作演示："
	anim_hint.position = Vector2(190, 542)
	anim_hint.add_theme_font_size_override("font_size", 14)
	anim_hint.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	anim_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(anim_hint)
	var bx := 190.0
	for pair in FOOTMAN_ANIM_BUTTONS:
		var ab := Button.new()
		ab.text = String(pair[0])
		ab.position = Vector2(bx, 574)
		ab.size = Vector2(92, 44)
		UIStyle.style_button(ab, UIStyle.COL_PANEL_LIGHT, Color("#2c4a3a"), Color("#132019"), UIStyle.COL_TEXT, 15, 8)
		UIStyle.add_button_anim(ab)
		ab.pressed.connect(_set_demo_animation.bind(String(pair[1])))
		ui.add_child(ab)
		bx += 100.0

func _add_hp_bar(parent: Control, pos: Vector2, title_text: String, value: float, fill_col: Color, bg_col: Color) -> void:
	var panel := Panel.new()
	panel.position = pos
	panel.size = Vector2(250, 50)
	panel.add_theme_stylebox_override("panel", UIStyle.flat(Color(0.07, 0.10, 0.08, 0.9), 10, UIStyle.COL_BORDER, 1))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	var lbl := Label.new()
	lbl.text = "%s %d / 100" % [title_text, int(value)]
	lbl.position = Vector2(12, 6)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lbl)
	var bg := Panel.new()
	bg.position = Vector2(12, 30)
	bg.size = Vector2(226, 10)
	bg.add_theme_stylebox_override("panel", UIStyle.flat(bg_col, 5, Color(0, 0, 0, 0), 0))
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bg)
	var fill := Panel.new()
	fill.position = Vector2(12, 30)
	fill.size = Vector2(226.0 * value / 100.0, 10)
	fill.add_theme_stylebox_override("panel", UIStyle.flat(fill_col, 5, Color(0, 0, 0, 0), 0))
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(fill)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/grammar_battle.tscn")
