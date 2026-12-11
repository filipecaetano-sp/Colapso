extends Node2D
class_name RoomProp

var body: PhysicsBody2D
var art: Sprite2D
var art_path := ""
var art_bounds := Rect2()
var shape_node: CollisionShape2D
var kind := ""
var label_text := ""
var slide := Vector2.ZERO
var open := false
var moving := false
var travel := 0.0
var target := 0.0
static var shared_contact_texture: ImageTexture

# The projected prop stays rotation-locked to preserve baked lighting.
static func impact_material(label: String, prop_kind: String) -> String:
	var name_lower := label.to_lower()
	if prop_kind=="door" or "metal" in name_lower or "cart" in name_lower or "wheelchair" in name_lower or "shelf" in name_lower or "shelves" in name_lower:
		return "metal"
	if "crate" in name_lower or "desk" in name_lower or "chair" in name_lower:
		return "wood"
	return "stone"

func point(raw: Array) -> Vector2:
	return Vector2(float(raw[0]),float(raw[1]))

func configure(entry: Dictionary,defer_visual: bool = false) -> void:
	kind = str(entry["kind"])
	label_text = str(entry["name"])
	var anchor := point(entry["anchor"])
	if kind=="movable":
		var rigid := RigidBody2D.new()
		rigid.mass = float(entry["mass"])
		rigid.gravity_scale = 0.0
		rigid.lock_rotation = true
		rigid.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
		rigid.linear_damp = 5.0
		rigid.collision_layer = 4
		rigid.collision_mask = 1|4
		rigid.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
		body = rigid
	else:
		var fixed := StaticBody2D.new()
		fixed.collision_layer = 1
		fixed.collision_mask = 0
		body = fixed
	body.set_meta("impact_material",impact_material(label_text,kind))
	body.position = anchor
	add_child(body)
	var minimum := point(entry["polygon"][0])
	var maximum := minimum
	for raw in entry["polygon"]:
		var p := point(raw)
		minimum = minimum.min(p)
		maximum = maximum.max(p)
	var rectangle := RectangleShape2D.new()
	rectangle.size = maximum-minimum
	shape_node = CollisionShape2D.new()
	shape_node.shape = rectangle
	shape_node.position = (minimum+maximum)*0.5-anchor
	body.add_child(shape_node)
	if kind=="movable" or kind=="door":
		if shared_contact_texture==null:
			var image := Image.create(96,64,false,Image.FORMAT_RGBA8)
			for y in range(64):
				for x in range(96):
					var d := Vector2((x-48.0)/48.0,(y-32.0)/32.0).length()
					image.set_pixel(x,y,Color(0.012,0.016,0.016,0.46*pow(maxf(0.0,1.0-d),1.5)))
			shared_contact_texture = ImageTexture.create_from_image(image)
		var contact := Sprite2D.new()
		contact.texture = shared_contact_texture
		contact.scale = (rectangle.size+Vector2(36,30))/Vector2(96,64)
		body.add_child(contact)
		if kind=="door":
			slide = point(entry["slide"])
			contact.name = "DoorShadow"
	art = Sprite2D.new()
	art_path = str(entry["path"])
	art.centered = false
	art.position = point(entry["crop_origin"])-anchor
	body.add_child(art)
	if not defer_visual:
		art.texture = load(art_path) as Texture2D
		assert(art.texture!=null)
	var visual_size := Vector2.ZERO
	if entry.has("image_size"):
		visual_size = point(entry["image_size"])
	elif art.texture!=null:
		visual_size = art.texture.get_size()
	art_bounds = Rect2(point(entry["crop_origin"]),visual_size)
	y_sort_enabled = true

func distance_to_actor(actor: Vector2) -> float:
	return body.global_position.distance_to(actor)

func can_close() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape_node.shape
	query.transform = shape_node.global_transform
	query.collision_mask = 2|4|8|16
	query.margin = 3.0
	return get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()

func toggle_door() -> bool:
	if kind!="door" or moving:
		return false
	if open and not can_close():
		return false
	target = 0.0 if open else 1.0
	moving = true
	if target==0.0:
		shape_node.set_deferred("disabled",false)
	return true

func advance(delta: float) -> void:
	if not moving:
		return
	var previous := travel
	travel = move_toward(travel,target,delta/0.48)
	art.position += slide*(travel-previous)
	var contact := body.get_node_or_null("DoorShadow") as Sprite2D
	if contact!=null:
		contact.position = slide*travel
	if is_equal_approx(travel,target):
		open = target>0.5
		moving = false
		shape_node.set_deferred("disabled",open)
