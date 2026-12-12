extends RefCounted
class_name LabTestPolicy

# Only debug Android packages with explicit opt-in erase the campaign.
# No network accounts exist. Never remove arbitrary user:// files.
static var reset_done := false
const VIEW_ZOOM := 0.66
const PREPARATION := 2.0

static func should_reset(enabled: bool,fixture: bool,custom_path: String,debug: bool,mobile: bool,already_reset: bool) -> bool:
	return enabled and not fixture and custom_path=="user://quarantine_checkpoint" and debug and mobile and not already_reset

static func automatic_ready(fixture: bool,state: String,remaining: float,stream_ready: bool) -> bool:
	return not fixture and state=="idle" and remaining<=0.0 and stream_ready

static func view_size(viewport_size: Vector2,fixture: bool) -> Vector2:
	return viewport_size if fixture else viewport_size/VIEW_ZOOM

# Match Camera2D limits where the world can contain the viewport; for a compact
# map center that axis. Prevent visible chunks from being missing at borders.
static func camera_center(point: Vector2,world: Vector2,view: Vector2) -> Vector2:
	var half := view*0.5
	return Vector2(world.x*0.5 if view.x>=world.x else clampf(point.x,half.x,world.x-half.x),world.y*0.5 if view.y>=world.y else clampf(point.y,half.y,world.y-half.y))
