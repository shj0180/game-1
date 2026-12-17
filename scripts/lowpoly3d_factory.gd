extends RefCounted
## 程序化低多边形 3D 模型工厂：用基础几何体拼出兵种、怪物与大本营，
## 每个角色都是真实 3D 体积（不是贴图立牌），可随镜头旋转。

static func mat(color: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

static func glow_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.6
	return m

static func part(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return part(parent, m, pos, material, rot_deg)

static func sphere(parent: Node3D, pos: Vector3, radius: float, material: Material, scl := Vector3.ONE) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 10
	m.rings = 5
	return part(parent, m, pos, material, Vector3.ZERO, scl)

static func capsule(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 8
	m.rings = 4
	return part(parent, m, pos, material, rot_deg)

static func cone(parent: Node3D, pos: Vector3, top_r: float, bottom_r: float, height: float, material: Material, segs := 8, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = height
	m.radial_segments = segs
	m.rings = 1
	return part(parent, m, pos, material, rot_deg)

static func _arm(parent: Node3D, z_side: float, material: Material, hand_mat: Material, hold_item := "", pivot_name := "ArmPivot") -> Node3D:
	var pivot := Node3D.new()
	pivot.name = pivot_name
	pivot.position = Vector3(0, 1.28, z_side * 0.42)
	parent.add_child(pivot)
	box(pivot, Vector3(0, -0.28, 0), Vector3(0.15, 0.56, 0.15), material)
	sphere(pivot, Vector3(0.02, -0.60, 0), 0.10, hand_mat)
	match hold_item:
		"sword":
			box(pivot, Vector3(0.30, -0.86, 0), Vector3(0.10, 1.05, 0.17), mat(Color("#cfd8e2"), 0.4), Vector3(0, 0, -18))
			box(pivot, Vector3(0.16, -0.30, 0), Vector3(0.34, 0.07, 0.20), mat(Color("#d8b24a"), 0.5))
		"axe":
			box(pivot, Vector3(0.28, -0.95, 0), Vector3(0.09, 1.15, 0.09), mat(Color("#5a4630")))
			box(pivot, Vector3(0.42, -0.58, 0), Vector3(0.38, 0.28, 0.06), mat(Color("#9aa3ad"), 0.5), Vector3(0, 0, 0))
		"spear":
			box(pivot, Vector3(0.26, -0.45, 0), Vector3(0.07, 1.85, 0.07), mat(Color("#5a4630")))
			cone(pivot, Vector3(0.26, 0.52, 0), 0.0, 0.10, 0.30, mat(Color("#c9d2dc"), 0.4))
		"club":
			box(pivot, Vector3(0.26, -0.82, 0), Vector3(0.14, 1.05, 0.14), mat(Color("#5a4630")))
			sphere(pivot, Vector3(0.26, -1.36, 0), 0.28, mat(Color("#6b5a44")), Vector3(1, 1.2, 1))
		"staff_gold":
			cone(pivot, Vector3(0.20, -0.35, 0), 0.06, 0.06, 1.75, mat(Color("#8a6a44")), 6)
			sphere(pivot, Vector3(0.20, 0.58, 0), 0.16, glow_mat(Color("#ffd66b")))
		"staff_purple":
			cone(pivot, Vector3(0.20, -0.35, 0), 0.055, 0.055, 1.75, mat(Color("#3a2a55")), 6)
			sphere(pivot, Vector3(0.20, 0.58, 0), 0.18, glow_mat(Color("#b07dff")))
		"bow":
			var wood := mat(Color("#7a5b36"))
			box(pivot, Vector3(0.36, -0.12, 0), Vector3(0.06, 0.55, 0.08), wood, Vector3(0, 0, -18))
			box(pivot, Vector3(0.36, -0.62, 0), Vector3(0.06, 0.55, 0.08), wood, Vector3(0, 0, 18))
			box(pivot, Vector3(0.30, -0.37, 0), Vector3(0.03, 0.85, 0.02), mat(Color("#d8d8d8")))
		"orb":
			sphere(pivot, Vector3(0.34, -0.55, 0), 0.18, glow_mat(Color("#7fe7c4")))
	return pivot

static func _humanoid(cfg: Dictionary, hold_right := "", hold_left := "") -> Node3D:
	var root := Node3D.new()
	var skin: Material = mat(cfg.get("skin", Color("#e7b98f")))
	var body: Material = mat(cfg.get("body", Color("#3a5f9e")))
	var legs: Material = mat(cfg.get("legs", Color("#3a3f4a")))
	var accent: Material = mat(cfg.get("accent", Color("#d8b24a")))
	var head_y := float(cfg.get("head_y", 1.62))
	# legs (each on a hip pivot so they can swing when walking)
	for side in [-0.16, 0.16]:
		var leg := Node3D.new()
		leg.name = "LegLeft" if float(side) < 0.0 else "LegRight"
		leg.position = Vector3(float(side), 0.74, 0.0)
		root.add_child(leg)
		box(leg, Vector3(0, -0.36, 0), Vector3(0.21, 0.72, 0.24), legs)
	# torso
	box(root, Vector3(0, 1.02, 0), Vector3(0.62, 0.70, 0.42), body)
	# head
	sphere(root, Vector3(0, head_y, 0), 0.28, skin)
	# eyes (facing +X)
	box(root, Vector3(0.24, head_y + 0.04, 0.11), Vector3(0.05, 0.08, 0.07), mat(Color("#1a1a1a")))
	box(root, Vector3(0.24, head_y + 0.04, -0.11), Vector3(0.05, 0.08, 0.07), mat(Color("#1a1a1a")))
	_arm(root, -1.0, body, skin, hold_left, "ArmLeft")
	_arm(root, 1.0, body, skin, hold_right, "ArmRight")
	return root

static func make_unit(kind: String) -> Node3D:
	match kind:
		"swordsman":
			var n := _humanoid({"skin": Color("#e7b98f"), "body": Color("#3a5f9e"), "legs": Color("#4a5262"), "accent": Color("#d8b24a")}, "sword")
			# 头盔 + 红色盔缨
			cone(n, Vector3(0, 1.88, 0), 0.05, 0.32, 0.34, mat(Color("#b8c4d0"), 0.4))
			box(n, Vector3(0, 2.10, 0), Vector3(0.16, 0.22, 0.08), mat(Color("#c94a3a")))
			# 胸甲
			box(n, Vector3(0.02, 1.08, 0), Vector3(0.66, 0.34, 0.46), mat(Color("#aab6c2"), 0.4))
			# 盾牌（左臂）
			var left := n.get_node("ArmLeft")
			for c in left.get_children():
				if c is MeshInstance3D:
					c.visible = false
			var shield := Node3D.new()
			left.add_child(shield)
			box(shield, Vector3(0.05, -0.25, -0.14), Vector3(0.72, 0.86, 0.10), mat(Color("#2f5d9e")))
			box(shield, Vector3(0.05, -0.25, -0.20), Vector3(0.58, 0.70, 0.04), mat(Color("#d8b24a"), 0.5))
			sphere(shield, Vector3(0.06, -0.25, -0.23), 0.13, mat(Color("#ffd66b"), 0.5))
			return n
		"archer":
			var n := _humanoid({"skin": Color("#e7b98f"), "body": Color("#3f6b3a"), "legs": Color("#3a3a30"), "accent": Color("#a4c26a")}, "bow")
			cone(n, Vector3(0, 1.92, 0), 0.06, 0.36, 0.42, mat(Color("#2f5a30")))
			# 披风 + 箭袋
			box(n, Vector3(-0.30, 1.02, 0), Vector3(0.10, 0.95, 0.62), mat(Color("#284d28")))
			box(n, Vector3(-0.30, 1.36, -0.30), Vector3(0.16, 0.62, 0.16), mat(Color("#5a4630")), Vector3(0, 0, -12))
			box(n, Vector3(-0.20, 1.62, -0.30), Vector3(0.10, 0.20, 0.10), mat(Color("#c9c9c9")))
			return n
		"cleric":
			var n := _humanoid({"skin": Color("#eec9a2"), "body": Color("#e6e0cf"), "legs": Color("#c9c2b0"), "accent": Color("#e8c15a")}, "staff_gold")
			cone(n, Vector3(0, 0.55, 0), 0.30, 0.48, 1.10, mat(Color("#d8d2c0")))
			cone(n, Vector3(0, 1.98, 0), 0.0, 0.24, 0.42, mat(Color("#f4e6b8"), 0.4))
			box(n, Vector3(0.23, 1.10, 0), Vector3(0.05, 0.34, 0.12), mat(Color("#d8b24a"), 0.5))
			box(n, Vector3(0.23, 1.10, 0), Vector3(0.05, 0.12, 0.34), mat(Color("#d8b24a"), 0.5))
			return n
		"warlock":
			var n := _humanoid({"skin": Color("#c9b6d8"), "body": Color("#5a3d8a"), "legs": Color("#2a1b40"), "accent": Color("#b07dff")}, "staff_purple")
			cone(n, Vector3(0, 0.55, 0), 0.30, 0.46, 1.10, mat(Color("#3b2660")))
			cone(n, Vector3(0, 1.96, 0), 0.0, 0.24, 0.42, mat(Color("#3b2660")))
			cone(n, Vector3(0, 1.84, 0), 0.42, 0.42, 0.05, mat(Color("#2a1b40")), 10)
			box(n, Vector3(0.24, 1.05, 0), Vector3(0.04, 0.42, 0.16), mat(Color("#b07dff"), 0.4))
			return n
		"curse":
			var n := _humanoid({"skin": Color("#9bbfb0"), "body": Color("#2f5a52"), "legs": Color("#16302c"), "accent": Color("#7fe7c4")}, "orb")
			cone(n, Vector3(0, 0.55, 0), 0.30, 0.46, 1.10, mat(Color("#1d3d38")))
			cone(n, Vector3(0, 1.96, 0), 0.0, 0.34, 0.44, mat(Color("#1d3d38")))
			sphere(n, Vector3(0.26, 1.60, 0), 0.24, mat(Color("#d9d4c0")))
			return n
		"grunt":
			var n := _humanoid({"skin": Color("#6f9a4b"), "body": Color("#6b4a30"), "legs": Color("#3a2e22"), "accent": Color("#9c7a4a")}, "axe")
			cone(n, Vector3(0, 1.88, 0), 0.04, 0.30, 0.28, mat(Color("#7a6a55"), 0.5))
			box(n, Vector3(0, 1.10, 0), Vector3(0.56, 0.32, 0.44), mat(Color("#7a5c3a")))
			return n
		"ghoul":
			var n := _humanoid({"skin": Color("#a9b0b8"), "body": Color("#5a4a44"), "legs": Color("#4a3f3a"), "head_y": 1.52}, "club")
			# 驼背
			sphere(n, Vector3(-0.18, 1.44, 0), 0.28, mat(Color("#5a4a44")))
			return n
		"troll":
			var n := _humanoid({"skin": Color("#5d9a5a"), "body": Color("#5a3a2a"), "legs": Color("#3a2a20"), "head_y": 1.86}, "spear")
			box(n, Vector3(0, 1.26, 0), Vector3(0.56, 0.72, 0.44), mat(Color("#6b4a30")))
			box(n, Vector3(0, 2.08, 0), Vector3(0.16, 0.22, 0.10), mat(Color("#c94a3a")))
			cone(n, Vector3(0.20, 1.82, 0.12), 0.0, 0.05, 0.20, mat(Color("#f0ead8")), 6, Vector3(0, 0, -70))
			cone(n, Vector3(0.20, 1.82, -0.12), 0.0, 0.05, 0.20, mat(Color("#f0ead8")), 6, Vector3(0, 0, -70))
			return n
		"gargoyle":
			var n := _humanoid({"skin": Color("#7b8490"), "body": Color("#4a5260"), "legs": Color("#3a404a")}, "")
			# 双翼
			box(n, Vector3(-0.30, 1.35, 0.62), Vector3(0.08, 1.10, 0.85), mat(Color("#4a5260")), Vector3(-18, 0, 22))
			box(n, Vector3(-0.30, 1.35, -0.62), Vector3(0.08, 1.10, 0.85), mat(Color("#4a5260")), Vector3(18, 0, 22))
			cone(n, Vector3(0.10, 1.92, 0.16), 0.0, 0.07, 0.26, mat(Color("#4a5260")), 6, Vector3(0, 0, -28))
			cone(n, Vector3(0.10, 1.92, -0.16), 0.0, 0.07, 0.26, mat(Color("#4a5260")), 6, Vector3(0, 0, -28))
			return n
		"ogre", "overlord":
			var red := kind == "overlord"
			var n := _humanoid({"skin": Color("#c98f6a") if red else Color("#d8a86a"), "body": Color("#5a2a2a") if red else Color("#6b4a30"), "legs": Color("#3a2a20"), "head_y": 1.78}, "club")
			n.scale = Vector3(1.42, 1.42, 1.42) if red else Vector3(1.22, 1.22, 1.22)
			sphere(n, Vector3(0.20, 1.02, 0), 0.42, mat(Color("#d8a86a") if not red else Color("#a85048")), Vector3(1, 0.9, 1.0))
			box(n, Vector3(0, 2.02, 0), Vector3(0.84, 0.30, 0.44), mat(Color("#5a2a2a") if red else Color("#7a5c3a")))
			cone(n, Vector3(0.06, 2.28, 0.20), 0.0, 0.08, 0.30, mat(Color("#e8e0c8")), 6)
			cone(n, Vector3(0.06, 2.28, -0.20), 0.0, 0.08, 0.30, mat(Color("#e8e0c8")), 6)
			if red:
				n.set_meta("elite", true)
			return n
		"necromancer":
			var n := _humanoid({"skin": Color("#c9c0d0"), "body": Color("#2a2440"), "legs": Color("#1a1628")}, "staff_purple")
			cone(n, Vector3(0, 0.55, 0), 0.30, 0.48, 1.10, mat(Color("#221d33")))
			cone(n, Vector3(0, 1.96, 0), 0.0, 0.36, 0.50, mat(Color("#221d33")))
			sphere(n, Vector3(0.16, 1.64, 0), 0.16, mat(Color("#e8e4da")))
			return n
	return _humanoid({})

static func make_base(team: String) -> Node3D:
	var root := Node3D.new()
	var ally := team == "ally"
	var stone := mat(Color("#8a93a0") if ally else Color("#3d3946"))
	var dark := mat(Color("#5b6470") if ally else Color("#27232f"))
	var roof: Material = mat(Color("#2f5db0") if ally else Color("#9a2f2f"))
	var roof_dark: Material = mat(Color("#1f3f7f") if ally else Color("#6e1f1f"))
	var banner: Material = mat(Color("#e8c15a") if ally else Color("#e05a4a"))
	var glow: Material = mat(Color("#ffd66b") if ally else Color("#ff6a5a"))
	# 六边形平台
	cone(root, Vector3(0, 0.16, 0), 2.25, 2.5, 0.32, dark, 6)
	cone(root, Vector3(0, 0.36, 0), 1.85, 2.05, 0.14, stone, 6)
	# 主堡
	box(root, Vector3(0, 1.15, 0), Vector3(1.55, 1.45, 1.35), stone)
	box(root, Vector3(0, 1.22, 0.70), Vector3(0.9, 1.4, 0.12), dark)  # 门
	cone(root, Vector3(0, 2.30, 0), 0.0, 1.42, 1.15, roof, 4, Vector3(0, 45, 0))
	cone(root, Vector3(0, 3.25, 0), 0.0, 0.5, 0.9, roof_dark, 4, Vector3(0, 45, 0))
	box(root, Vector3(0, 3.85, 0), Vector3(0.05, 0.75, 0.05), dark)
	box(root, Vector3(0.18, 4.08, 0), Vector3(0.36, 0.26, 0.03), banner)
	# 四角塔楼
	for sx in [-1.35, 1.35]:
		for sz in [-0.95, 0.95]:
			cone(root, Vector3(sx, 0.95, sz), 0.38, 0.44, 1.15, dark, 8)
			cone(root, Vector3(sx, 1.85, sz), 0.0, 0.60, 0.85, roof, 8)
	# 城门与火把
	box(root, Vector3(1.0, 0.86, 0), Vector3(0.24, 0.8, 0.8), stone)
	sphere(root, Vector3(1.06, 1.60, 0.55), 0.13, glow)
	sphere(root, Vector3(1.06, 1.60, -0.55), 0.13, glow)
	# 围墙
	for sz in [-0.9, 0.9]:
		box(root, Vector3(0, 0.62, sz * 1.28), Vector3(2.9, 0.5, 0.28), stone)
	box(root, Vector3(-1.28, 0.62, 0), Vector3(0.28, 0.5, 2.5), stone)
	return root
