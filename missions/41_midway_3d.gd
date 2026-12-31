extends "res://missions/06_midway.gd"
## TRIAL: Midway again, flown from behind the plane with real depth. The enemies, their times and the three
## carriers all come from the mission file above, so a change there changes both. The rules are in
## scripts/deep_sim.gd.


func _init() -> void:
	super()
	name = "Midway in 3D"
	chapter = 12
	trial = true
	deep = true
	altitude = 1.0
	scroll = 60.0
	handling = 1.0
	guide = [
		["b26", "Put a thumb down anywhere and push. The plane keeps going that way until you let go. Up climbs and down dives."],
		["button", "When a carrier is ahead, hold TORPEDO. The plane drops low by itself. Stop steering until the two lines meet, then let go."],
		["carrier", "The carrier keeps moving, so point a little ahead of her. The lines turn green when you will hit."],
		["torpedo", "Pull up and fly over her. If you missed, she comes around again."],
	]
	hints = [
		{"t": 0.4, "text": "Push with a thumb and hold. The plane keeps going that way.", "keys": "Hold the arrow keys to fly"},
		{"t": 8.0, "text": "Ships ahead. Fly over them, not into them."},
		{"t": 18.0, "text": "Carrier ahead. Hold TORPEDO and stop steering until the lines meet.", "keys": "Carrier ahead. Hold Space and stop steering until the lines meet."},
	]
