extends SceneTree
const Generator = preload("res://systems/gates/gate_generator.gd")

func _initialize() -> void:
	var generator = Generator.new(67241)
	var counts: Array[int] = [0,0,0,0]
	var tested: int = 0
	var varied: int = 0
	for map_index in range(1,41):
		for phase in range(1,6):
			for attempt in range(20):
				var gates: Array[Dictionary] = generator.generate(map_index,phase,0.0,9.0,0.65)
				if gates.size() != 3:
					fail("expected exactly three gates")
					return
				var ids: Array[String] = []
				var right: float = -4.5
				var safe := false
				for i in range(3):
					var g: Dictionary = gates[i]
					var w: float = float(g["width"])
					var x: float = float(g["x"])
					if ids.has(str(g["id"])) or w < 1.0999 or x-w/2.0 < right-0.001 or x+w/2.0 > 4.5:
						fail("duplicate or invalid geometry")
						return
					if Generator.select(gates,x) != i:
						fail("center selection mismatch")
						return
					ids.append(str(g["id"]))
					right = x+w/2.0
					var category: int = int(g["category"])
					counts[category] += 1
					safe = safe or category <= 1
				if not safe:
					fail("no safe choice")
					return
				if absf(float(gates[0]["width"])-float(gates[1]["width"])) > 0.05:
					varied += 1
				tested += 1
	var a = Generator.new(123)
	var b = Generator.new(123)
	if a.generate(12,3) != b.generate(12,3) or varied < 3000 or not generator.generate(1,1,0.0,2.0).is_empty():
		fail("seed, variation or invalid track")
		return
	print("PASS gate generator: ",tested," sets; varied=",varied," categories=",counts)
	quit(0)

func fail(message: String) -> void:
	push_error("FAIL gate generator: "+message)
	quit(1)
