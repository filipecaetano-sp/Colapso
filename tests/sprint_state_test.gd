extends SceneTree

func _initialize() -> void:
	var stamina := SprintState.new()
	assert(stamina.advance(1.0,true,true))
	assert(is_equal_approx(stamina.value,82.0))
	assert(not stamina.advance(0.1,true,false))
	assert(not stamina.advance(5.0,true,true) and stamina.exhausted)
	assert(not stamina.advance(3.0,true,true))
	assert(stamina.exhausted)
	assert(not stamina.advance(0.1,false,true))
	assert(not stamina.exhausted)
	assert(stamina.advance(0.1,true,true))
	assert(LabOperator.tactical_speed(Vector2.UP,Vector2.ZERO,"",true)==365.0)
	assert(LabOperator.tactical_speed(Vector2.UP,Vector2.ZERO,"",false)==245.0)
	assert(LabOperator.tactical_speed(Vector2.UP,Vector2.UP,"",true)<245.0)
	assert(LabOperator.tactical_speed(Vector2.UP,Vector2.ZERO,"reload",true)<245.0)
	print("PASS stamina drain, exhaustion lock, recovery, sprint speed and aiming safety")
	quit(0)
