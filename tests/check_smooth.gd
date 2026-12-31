extends SceneTree
## Checks that missions with depth move smoothly at every screen speed, by following things on the screen from
## one picture to the next: your plane while the thumb is held, an enemy, a carrier, and the flight home.
## Nothing may step back and forth or jump. Run with: godot --headless --path . --script res://tests/check_smooth.gd

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1080, 2340)
	var g: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for beat: Array in [[45], [60], [90], [120], [60, 45], [120, 60, 90]]:   # the last two are uneven
		for part: String in ["steer", "home"]:
			g._on_chosen(g.story())
			g._on_fly()
			g.set_process(false)
			g.deep.set_process(false)
			var s: DeepSim = g.sim
			s.next_wave = s.mission.waves.size()
			seed(1)
			s.at = Vector2(-26, 14)
			if part == "home":
				s.won_for = 0.01
			else:
				s.stick = Vector2(0.45, -0.1)
				s._appear({"type": "carrier", "x": 180}, 0)
				s._appear({"type": "scout", "move": "vee"}, 0)
			var enemy: DeepSim.Thing = s.things[1] if part == "steer" else null
			var ship := s.flat_top
			var was := []
			var when := []
			var clock := 0.0
			var n := 0
			while clock < 3.2:
				var real: float = 1.0 / beat[n % beat.size()]
				# A phone reports these times with some error
				var told := real * randf_range(0.85, 1.15)
				g._process(told)
				g.deep.place(told)
				clock += real
				n += 1
				if clock > 0.7:
					was.append([_seen(g, Vector3(s.at.x, s.at.y, 0)), _seen(g, Vector3(enemy.x, enemy.y, enemy.z)) if enemy else Vector2.ZERO, _seen(g, Vector3(ship.x, 5, ship.z)) if ship else Vector2.ZERO])
					when.append(real)
			for k in (3 if part == "steer" else 1):
				var jump := 0.0
				var back := 0
				for i in range(2, was.size()):
					var a: Vector2 = was[i - 1][k] - was[i - 2][k]
					var b: Vector2 = was[i][k] - was[i - 1][k]
					jump = maxf(jump, (b - a).length())
					if a.dot(b) < -0.02:
						back += 1
				var name: String = [["your plane", "an enemy", "a carrier"][k], "your plane flying home"][int(part == "home")]
				var ok := jump < 0.3 and back <= 2
				_failed += int(not ok)
				print("%s %s at %s: biggest change in one picture %.2f, turned back %d of %d times" % ["  ok   " if ok else "FAIL   ", name, beat, jump, back, was.size()])
	print("All checks passed" if _failed == 0 else "%d checks failed" % _failed)
	quit(mini(_failed, 1))


func _seen(g: Node, at: Vector3) -> Vector2:
	return g.deep.camera.unproject_position(Vector3(at.x, at.y, -at.z))
