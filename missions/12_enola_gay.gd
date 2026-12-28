extends Mission
## CHAPTER 3, MISSION 5: Enola Gay, July to August 6, 1945.
## New skill: precise bombing practice. Each range sets its own wind (sideways drift) and fall (seconds
## a practice bomb takes to land, longer from higher up).
## After the practice, type = "still" begins the last flight: no score, no enemies, nothing to press.
## It ends before the release. Keep it that way.


func _init() -> void:
	name = "Enola Gay"
	date = "July to August 6, 1945"
	chapter = 2
	quiet = true
	intro = "On the island of Tinian, B-29 crews practice dropping a single bomb with great precision. Few of them have been told why."
	objectives = [
		"Put at least 3 of 5 practice bombs on target",
		"Fly the last flight",
	]
	guide = [
		["button", "Press DROP when the sight is over the target."],
		["bomb", "Bombs take time to fall. The sight already allows for your height, so it moves ahead of you as you climb."],
		["range", "The sight doesn't know about the wind. If the arrow points right, aim to the left of the target."],
	]
	won_title = "August 6, 1945"
	won_text = "This mission ends before the bomb was released over Hiroshima. By the end of 1945 it had killed about 140,000 people, most of them civilians. A second bomb was dropped on Nagasaki on August 9, and Japan announced its surrender on August 15.\n\nColonel Paul Tibbets commanded the real plane, the Enola Gay."
	goal = "drops"
	goal_label = "On target"
	supplies_needed = 3
	plane = "b29"
	handling = 0.8
	bombsight = true
	action = "DROP"
	altitude = 2.4
	start_y = 0.6
	ground = "res://art/ground/gulf"
	ground_loop = Vector2i(3, 10)
	lights = [
		[0.0, Color(1.0, 0.98, 0.94)], [58.0, Color(1.0, 0.98, 0.94)], [63.0, Color(0.26, 0.31, 0.5)],
		[76.0, Color(0.3, 0.35, 0.53)], [88.0, Color(0.95, 0.74, 0.66)], [100.0, Color(1.0, 0.97, 0.93)],
	]
	hints = [
		{"t": 0.4, "text": "Practice range ahead. Press DROP when the sight is over the target.", "keys": "Practice range ahead. Press Space when the sight is over the target."},
		{"t": 12.0, "text": "Now there's wind. Aim to the side it blows from."},
		{"t": 23.0, "text": "Higher up, bombs fall for longer. The sight moves farther ahead."},
		{"t": 62.0, "text": "August 6, 1945. Tinian, 2:45 in the morning."},
		{"t": 69.0, "text": "Three weather planes have gone ahead to look at the sky over three cities."},
		{"t": 82.0, "text": "The sun comes up over the Pacific."},
		{"t": 92.0, "text": "A weather plane radios that there is little cloud over Hiroshima."},
		{"t": 101.0, "text": "It is Monday morning. In the city, people are on their way to work."},
	]
	waves = [
		{"t": 4, "type": "range", "x": 180, "wind": 0, "fall": 1.6},
		{"t": 14, "type": "range", "x": 230, "wind": 22, "fall": 1.6},
		{"t": 25, "type": "range", "x": 130, "wind": -18, "fall": 2.6},
		{"t": 36, "type": "range", "x": 240, "wind": 30, "fall": 2.6},
		{"t": 47, "type": "range", "x": 150, "wind": -26, "fall": 3.4, "gate": true},
		{"t": 58, "type": "still"},
		{"t": 65, "type": "friend", "pic": "b29", "x": 290, "y": 0.42, "leave": 5, "size": 0.62},
		{"t": 108, "type": "end"},
	]
