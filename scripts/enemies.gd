class_name Enemies extends RefCounted
## Every enemy's strength, size and score.
##   hp      hits to destroy          r     size, as a radius
##   points  score                    ground  moves with the ground instead of flying
##   gun     picture that turns to face the player

const KIND := {
	"scout": {"hp": 3, "r": 17.0, "points": 100},
	"twoseater": {"hp": 16, "r": 24.0, "points": 400},
	"ace": {"hp": 170, "r": 29.0, "points": 5000},
	"balloon": {"hp": 30, "r": 28.0, "points": 800, "ground": true},
	"nest": {"hp": 7, "r": 20.0, "points": 250, "ground": true, "gun": "nest_gun"},
	"flak": {"hp": 15, "r": 25.0, "points": 500, "ground": true, "gun": "flak_gun"},
	"val": {"hp": 6, "r": 19.0, "points": 200},
	"destroyer": {"hp": 34, "r": 26.0, "points": 800, "ground": true},
}

## How each danger is named on the "Shot down" screen
const BLAME := {
	"scout": "enemy scouts", "twoseater": "two-seater gunners", "ace": "the ace",
	"nest": "gun nests", "flak": "artillery", "ram": "collisions", "val": "dive bombers", "bomb": "falling bombs",
	"destroyer": "destroyers", "carrier": "the carrier's guns", "balloon": "the guns around the balloons",
}
