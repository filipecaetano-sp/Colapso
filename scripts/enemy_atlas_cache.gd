extends RefCounted
class_name EnemyAtlasCache

# Budget is the RGBA8 equivalent of cached cells, not measured VRAM.
# Active sprites retain their own references; they may outlive an eviction.
const BUDGET_BYTES := 80*1024*1024
const MAX_ENTRIES := 96
static var textures: Dictionary = {}
static var costs: Dictionary = {}
static var order: Array[String] = []
static var bytes := 0
static var hits := 0
static var misses := 0
static var evictions := 0

static func acquire(path: String,expected_size: Vector2i) -> Texture2D:
	if textures.has(path):
		hits += 1
		order.erase(path)
		order.append(path)
		return textures[path] as Texture2D
	misses += 1
	var texture := ResourceLoader.load(path) as Texture2D
	assert(texture!=null,"Missing enemy atlas: "+path)
	assert(Vector2i(texture.get_width(),texture.get_height())==expected_size,"Invalid enemy atlas: "+path)
	var cost := expected_size.x*expected_size.y*4
	if cost>BUDGET_BYTES:
		return texture
	while not order.is_empty() and (bytes+cost>BUDGET_BYTES or order.size()>=MAX_ENTRIES):
		var oldest: String = order.pop_front()
		bytes -= int(costs[oldest])
		costs.erase(oldest)
		textures.erase(oldest)
		evictions += 1
	textures[path] = texture
	costs[path] = cost
	order.append(path)
	bytes += cost
	return texture

static func clear() -> void:
	textures.clear()
	costs.clear()
	order.clear()
	bytes = 0
