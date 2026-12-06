extends SceneTree
const Enemies = preload("res://systems/runner/enemy_profiles.gd")
const Career = preload("res://systems/career.gd")
const PATH := "user://boss_test.cfg"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	for phase in range(1,5):
		Career.record(true,0,0,75.0,PATH,phase)
	set_meta("colapso_stage",5)
	var runner = load("res://scenes/runner.tscn").instantiate()
	runner.career_path = PATH
	root.add_child(runner)
	runner.set_physics_process(false)
	if runner.stage != 5 or Enemies.profile("brute",1.0)["hp"] <= Enemies.profile("walker",1.0)["hp"]:
		fail("stage and enemy profiles")
		return
	if not Enemies.is_horde(30.0,95.0) or Enemies.is_horde(10.0,95.0):
		fail("horde window")
		return
	runner.next_enemy = INF
	runner.elapsed = runner.run_duration-24.0
	runner._physics_process(0.016)
	if not runner.boss_spawned or runner.enemies.size() != 1 or not runner.hud.boss_panel.visible:
		fail("boss scheduling")
		return
	var entry: Dictionary = runner.enemies[0]
	runner.boss_attack_timer = 1.0
	runner._advance_boss(entry,0.01)
	if not runner.boss_warning or not is_instance_valid(runner.boss_marker):
		fail("boss warning")
		return
	var health: float = runner.hp
	runner.player.position.x = -3.0 if runner.boss_attack_x >= 0.0 else 3.0
	runner._advance_boss(entry,1.1)
	if not is_equal_approx(runner.hp,health) or runner.boss_warning:
		fail("attack avoidance")
		return
	runner.boss_attack_timer = 1.0
	runner._advance_boss(entry,0.01)
	runner._advance_boss(entry,1.1)
	if runner.hp >= health:
		fail("attack damage")
		return
	var node: Node3D = entry["node"]
	node.position = runner.player.position+Vector3(0,0,-8)
	runner.damage = 300.0
	runner._shoot()
	if not runner.boss_defeated or runner.boss_hp != 0.0 or runner.kills != 1:
		fail("boss defeat")
		return
	runner.elapsed = runner.run_duration
	runner._finish_run()
	if Career.read(PATH)["wins"] != 5:
		fail("extraction after boss defeat")
		return
	runner.queue_free()
	await process_frame
	DirAccess.remove_absolute(PATH)
	remove_meta("colapso_stage")
	print("PASS enemy archetypes, horde windows and Colossus encounter")
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL enemy encounter: "+message)
	quit(1)
