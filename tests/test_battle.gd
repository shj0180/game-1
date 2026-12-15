extends SceneTree
## 僵尸来袭逻辑无头测试：godot --headless --path . -s res://tests/test_battle.gd

var failed := false

func expect(cond: bool, msg: String) -> void:
	if not cond:
		failed = true
		print("FAIL: ", msg)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/battle.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	expect(scene.question_index >= 1, "first question generated")
	expect(scene.words.size() >= 30, "word bank loaded")
	expect(scene.hp == 100, "initial hp 100")
	expect(scene.bullets == 0, "initial bullets 0")

	# 选择题答对
	scene.answered = false
	scene.qtype = "choice"
	scene.current_word = {"word": "abandon", "meaning": "放弃；抛弃"}
	scene.choice_buttons.clear()
	var test_btn := Button.new()
	test_btn.text = "放弃；抛弃"
	root.add_child(test_btn)
	scene.choice_buttons.append(test_btn)
	var before_bullets: int = scene.bullets
	var before_correct: int = scene.correct_count
	scene._on_choice_pressed("放弃；抛弃", test_btn)
	expect(scene.correct_count == before_correct + 1, "choice correct count")
	expect(scene.bullets == before_bullets + 1, "choice gives 1 bullet")
	await create_timer(0.6).timeout

	# 拼写题答对（大小写不敏感，+2 子弹）
	scene.answered = false
	scene.qtype = "spell"
	scene.current_word = {"word": "abandon", "meaning": "放弃；抛弃"}
	before_bullets = scene.bullets
	before_correct = scene.correct_count
	scene._on_spell_submitted("Abandon")
	expect(scene.correct_count == before_correct + 1, "spell correct count")
	expect(scene.bullets == before_bullets + 2, "spell gives 2 bullets")
	await create_timer(0.6).timeout

	# 拼写答错
	scene.answered = false
	scene.current_word = {"word": "abandon", "meaning": "放弃；抛弃"}
	before_correct = scene.correct_count
	scene._on_spell_submitted("zzzz")
	expect(scene.correct_count == before_correct, "wrong spell no count")
	expect(scene.answered, "wrong spell locks question")
	await create_timer(1.4).timeout

	# 僵尸生成 + 自动开火 + 击杀
	scene.answered = true
	scene.spawn_timer = 999.0
	scene.zombies.clear()
	scene.bullets = 1
	scene.kills = 0
	scene._spawn_zombie()
	expect(scene.zombies.size() == 1, "zombie spawned")
	scene._fire()
	expect(scene.bullets == 0, "fire consumes 1 bullet")
	await create_timer(0.25).timeout
	expect(scene.kills == 1, "bullet kills one zombie")

	# 僵尸到达机枪手 → 掉血
	scene.zombies.clear()
	scene.hp = 100
	scene._spawn_zombie()
	var node = scene.zombies[0]["node"]
	node.position.y = scene.REACH_Y
	await process_frame
	await process_frame
	expect(scene.hp == 80, "zombie reaching gunner deals 20 damage, hp=%s" % str(scene.hp))
	expect(scene.zombies.is_empty(), "reaching zombie removed")

	# 生命归零 → 游戏结束
	scene.hp = 20
	scene._spawn_zombie()
	node = scene.zombies[0]["node"]
	node.position.y = scene.REACH_Y
	await process_frame
	await process_frame
	expect(scene.hp == 0, "hp reaches 0")
	expect(scene.game_over, "game over on hp 0")

	print("Battle tests: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
