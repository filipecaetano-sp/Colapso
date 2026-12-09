extends RefCounted
# Diagnostic only. Preserve the source light's center, scale, and every
# non-transparent texel. Never crop a shadow-casting light in the lab.
# Two transparent pixels protect linear filtering at the new boundary.
static func symmetric_crop_rect(image: Image) -> Rect2i:
	if image==null or image.is_empty():
		return Rect2i()
	var size := image.get_size()
	var whole := Rect2i(Vector2i.ZERO,size)
	var used := image.get_used_rect()
	if not used.has_area():
		return whole
	var x := maxi(0,mini(used.position.x,size.x-used.end.x)-2)
	var y := maxi(0,mini(used.position.y,size.y-used.end.y)-2)
	return Rect2i(Vector2i(x,y),size-Vector2i(x,y)*2)

static func prepare(texture: Texture2D) -> Dictionary:
	if texture==null:
		return {}
	var image := texture.get_image()
	if image==null or image.is_empty():
		return {}
	if image.is_compressed() and image.decompress()!=OK:
		return {}
	var bounds := symmetric_crop_rect(image)
	if bounds.size==image.get_size():
		return {}
	var cropped := image.get_region(bounds)
	return {"texture":ImageTexture.create_from_image(cropped),"source_pixels":image.get_width()*image.get_height(),"cropped_pixels":bounds.size.x*bounds.size.y}
