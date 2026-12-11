extends RefCounted
class_name LabDiagnostics

# One-second sampled local statistics; no frame readback, network or per-frame logs.
var elapsed := 0.0
var frames := 0
var fps := 0.0
var worst_ms := 0.0
var window_worst := 0.0
var node_count := 0
var memory_mb := 0.0
var draw_calls := 0

func sample(delta: float) -> bool:
	elapsed += delta
	frames += 1
	window_worst = maxf(window_worst,delta*1000.0)
	if elapsed<1.0:
		return false
	fps = float(frames)/elapsed
	worst_ms = window_worst
	node_count = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	memory_mb = Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0
	draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	elapsed = 0.0
	frames = 0
	window_worst = 0.0
	return true

func caption(transition_ms: int, encounter: LabEncounter = null) -> String:
	var result := "%.0f FPS  |  pico %.1f ms\nNós %d  |  %.1f MB estáticos\nDraw calls %d\nAtlas inimigos %.1f MiB (%d)\nÚltima troca %d ms" % [fps,worst_ms,node_count,memory_mb,draw_calls,float(EnemyAtlasCache.bytes)/1048576.0,EnemyAtlasCache.order.size(),transition_ms]
	if is_instance_valid(encounter):
		result += "\nInimigos %d/%d | IA %.2f ms (pico %.2f)\nRotas/tick %d | vizinhos %d\nAtlas H/M/E %d/%d/%d" % [encounter.alive_count(),encounter.active_limit,encounter.physics_cost_ms,encounter.physics_peak_ms,encounter.path_queries_tick,encounter.separation_checks,EnemyAtlasCache.hits,EnemyAtlasCache.misses,EnemyAtlasCache.evictions]
	return result
