class_name Enemies extends RefCounted
## Every enemy's strength, size and score.
##   hp      hits to destroy          r     size, as a radius
##   points  score                    ground  moves with the ground instead of flying
##   armored bullets bounce off, so it takes a bomb
##   gun     picture that turns to face the player

const KIND := {
	"scout": {"hp": 3, "r": 17.0, "points": 100},
	"twoseater": {"hp": 16, "r": 24.0, "points": 400},
	"ace": {"hp": 170, "r": 29.0, "points": 5000},
	"balloon": {"hp": 30, "r": 28.0, "points": 800, "ground": true},
	"nest": {"hp": 7, "r": 20.0, "points": 250, "ground": true, "gun": "nest_gun"},
	"flak": {"hp": 15, "r": 25.0, "points": 500, "ground": true, "gun": "flak_gun"},
	"val": {"hp": 6, "r": 19.0, "points": 200},
	"diver": {"hp": 4, "r": 18.0, "points": 300},
	"bunker": {"hp": 30, "r": 27.0, "points": 600, "ground": true, "armored": true},
	"bridge": {"hp": 50, "r": 30.0, "points": 1000, "ground": true, "armored": true},
	"truck": {"hp": 8, "r": 17.0, "points": 200, "ground": true},
	"tank": {"hp": 30, "r": 22.0, "points": 500, "ground": true},
	"mig": {"hp": 15, "r": 18.0, "points": 700},
	"radar": {"hp": 1, "r": 20.0, "points": 0, "ground": true, "gun": "radar_gun"},
	"samsite": {"hp": 20, "r": 36.0, "points": 1500, "ground": true, "armored": true},
	"command": {"hp": 20, "r": 30.0, "points": 1000, "ground": true, "armored": true},
	"scud": {"hp": 20, "r": 24.0, "points": 1500, "ground": true, "armored": true},
	"decoy": {"hp": 20, "r": 24.0, "points": 0, "ground": true, "armored": true},
	"t72": {"hp": 44, "r": 22.0, "points": 500, "ground": true},
	"spg": {"hp": 28, "r": 22.0, "points": 400, "ground": true},
	"post": {"hp": 20, "r": 28.0, "points": 1000, "ground": true, "armored": true},
	"technical": {"hp": 14, "r": 19.0, "points": 400, "ground": true},
	"wasp": {"hp": 4, "r": 16.0, "points": 150},
	"lancer": {"hp": 9, "r": 19.0, "points": 300},
	"hive": {"hp": 90, "r": 42.0, "points": 2500},
	"fort": {"hp": 420, "r": 42.0, "points": 2000, "ground": true},
	"turret": {"hp": 380, "r": 25.0, "points": 1000, "ground": true},
	"core": {"hp": 1050, "r": 46.0, "points": 4000, "ground": true},
	"engine": {"hp": 320, "r": 27.0, "points": 1500, "ground": true},
	"heart": {"hp": 850, "r": 46.0, "points": 6000, "ground": true},
	"target": {"hp": 12, "r": 18.0, "points": 250},
	"storm": {"hp": 1, "r": 30.0, "points": 0},
	"transport": {"hp": 1, "r": 30.0, "points": 0},
	"destroyer": {"hp": 34, "r": 26.0, "points": 800, "ground": true},
}

## How each danger is named on the "Shot down" screen
const BLAME := {
	"scout": "enemy scouts", "twoseater": "two-seater gunners", "ace": "the ace",
	"nest": "gun nests", "wasp": "small machines", "hive": "the carrier machine", "rock": "drifting rocks", "fort": "strongholds", "turret": "the enemy base's guns", "core": "the enemy base", "engine": "the Giant's guns", "heart": "the Giant's core", "beam": "the Giant's beam", "technical": "gun trucks", "flak": "artillery", "ram": "collisions", "val": "dive bombers", "bomb": "falling bombs",
	"destroyer": "destroyers", "diver": "diving planes", "bunker": "strongpoints", "carrier": "the carrier's guns", "tank": "tanks", "sam": "missiles", "seeker": "guided missiles", "decoy": "missiles", "armor": "tank guns", "heat": "overheated engines", "mig": "MiGs on your tail", "balloon": "the guns around the balloons",
}
