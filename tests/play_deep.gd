extends SceneTree
## Flies the 3D mission by computer with real damage, to see how hard it is.
## godot --headless --path . --script res://tests/play_deep.gd -- [skill] [difficulty 0 to 2]

func _initialize() -> void:
	var skill := float(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 1.0
	var args := OS.get_cmdline_user_args()
	for level: Dictionary in (Sim.LEVELS if args.size() < 2 else [Sim.LEVELS[int(args[1])]]):
		var line := "%s:" % level.name
		for go in 2:
			seed(go)
			var s := DeepSim.new(load("res://missions/41_canyon_run.gd").new())
			s.level = level
			s.start_over()
			var ended := [""]
			var why := {}
			var downs := []
			s.lost.connect(func(_b: String) -> void: ended[0] = "lost")
			s.won.connect(func() -> void: ended[0] = "won")
			var ticks := 0
			while ended[0] != "won" and ticks < 60 * 500 and downs.size() < 12:
				DeepPilot.fly(s, ticks, skill)
				var h := s.hits
				s.step(1.0 / 60.0)
				if s.hits > h:
					for k: String in s.hurt_by:
						why[k] = why.get(k, 0) + 1
					s.hurt_by.clear()
				ticks += 1
				if ended[0] == "lost":
					ended[0] = ""
					downs.append(int(s.time))
					s.retry()
			line += "\n  %s in %ds, %d hits, down at %s, relays %s, score %d, %s" % [ended[0], ticks / 60, s.hits, downs, s.progress(), s.score, why]
		print(line)
	quit()
