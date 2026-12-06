extends SceneTree
const FX = preload("res://systems/runner/combat_fx.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var fx = FX.new()
	root.add_child(fx)
	for i in range(40):
		fx.shot(Vector3(0,1,0),Vector3(0,1,-4))
		fx.impact(Vector3(0,1,-4),Vector3(0,0,-1),true)
		var body := Node3D.new()
		root.add_child(body)
		body.position.z = -4.0
		fx.fall(body,Vector3(0,0,-1))
	if fx.particles.size() != fx.MAX_PARTICLES or fx.bodies.size() != fx.MAX_BODIES or fx.stains.size() != fx.MAX_STAINS:
		push_error("FAIL combat effect budgets")
		quit(1)
		return
	fx.advance(0.6,0)
	if not fx.particles.is_empty() or absf(fx.bodies[0]["node"].rotation.x) < 1.4:
		push_error("FAIL combat fall or particle expiry")
		quit(1)
		return
	fx.advance(8.0,0)
	if not fx.bodies.is_empty() or not fx.stains.is_empty() or fx.get_child_count() != 0:
		push_error("FAIL combat effect cleanup")
		quit(1)
		return
	print("PASS combat effect budgets and cleanup")
	quit(0)
