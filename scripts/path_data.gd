extends RefCounted
## 战场道路（战场局部坐标）：塔防式弯曲路径，妖魔从上方入口沿路径走向机枪手。

const POINTS := [
	Vector2(90, -40),
	Vector2(90, 96),
	Vector2(664, 96),
	Vector2(664, 232),
	Vector2(96, 232),
	Vector2(96, 372),
	Vector2(664, 372),
	Vector2(664, 500),
	Vector2(380, 500),
	Vector2(380, 560),
]

static func total_length() -> float:
	var total := 0.0
	for i in range(POINTS.size() - 1):
		total += POINTS[i].distance_to(POINTS[i + 1])
	return total

static func sample(dist: float) -> Vector2:
	if dist <= 0.0:
		return POINTS[0]
	var remain := dist
	for i in range(POINTS.size() - 1):
		var a: Vector2 = POINTS[i]
		var b: Vector2 = POINTS[i + 1]
		var seg := a.distance_to(b)
		if remain <= seg:
			return a.lerp(b, remain / seg)
		remain -= seg
	return POINTS[POINTS.size() - 1]
