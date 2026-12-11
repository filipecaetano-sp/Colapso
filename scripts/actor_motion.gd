extends RefCounted
class_name ActorMotion

const DIRECTION_MARGIN := 0.006

static func direction_index(heading: Vector2, previous: int, angles: Array[float]) -> int:
	if heading.length_squared()<0.0001 or angles.size()<2:
		return previous
	var angle := heading.angle()
	var step := TAU/float(angles.size())
	var handedness := signf(angle_difference(angles[0],angles[1]))
	var candidate := posmod(roundi(fposmod((angle-angles[0])*handedness,TAU)/step),angles.size())
	return candidate if absf(angle_difference(angles[previous],angle))-absf(angle_difference(angles[candidate],angle))>DIRECTION_MARGIN else previous

static func approach(current: Vector2, desired: Vector2, delta: float, acceleration: float, braking: float, reversal: float) -> Vector2:
	var rate := braking if desired.length_squared()<=0.01 else acceleration
	if current.length_squared()>25.0 and desired.length_squared()>25.0 and current.normalized().dot(desired.normalized())<0.0:
		rate = reversal
	return current.move_toward(desired,maxf(delta,0.0)*rate)

static func turn(current: Vector2, desired: Vector2, delta: float, radians_per_second: float) -> Vector2:
	if desired.length_squared()<0.0001:
		return current
	return Vector2.from_angle(rotate_toward(current.angle(),desired.angle(),radians_per_second*maxf(delta,0.0)))

static func stride_phase(phase: float, actual_speed: float, delta: float, stride: float) -> float:
	return fposmod(phase+actual_speed*maxf(delta,0.0)/maxf(stride,0.001),1.0)
