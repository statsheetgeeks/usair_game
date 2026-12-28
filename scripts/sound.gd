extends Node
## Plays the sounds. Each one is a WAV file in /audio.

## The shortest time allowed between two plays of the same sound, so that busy moments don't get harsh
const GAP := {"gun": 0.1, "hit": 0.05, "boom": 0.04, "bigboom": 0.04, "hurt": 0.1, "good": 0.1, "warn": 0.2, "order": 0.1, "drop": 0.1}
const LOOPS := ["march", "engine"]

var _players := {}
var _last := {}


func _ready() -> void:
	AudioServer.set_bus_volume_db(0, 6.0)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for n: String in GAP.keys() + LOOPS:
		var a := AudioStreamPlayer.new()
		a.stream = load("res://audio/%s.wav" % n)
		a.max_polyphony = 1 if n in LOOPS else 4
		add_child(a)
		_players[n] = a


func play(n: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last.get(n, -1.0) >= GAP[n]:
		_last[n] = now
		_players[n].play()


## The march and the engine run while a mission is on, and stop on the pause screen.
func loops(on: bool) -> void:
	for n: String in LOOPS:
		var a: AudioStreamPlayer = _players[n]
		if on and not a.playing:
			a.play()
		a.stream_paused = not on


## Leave only the engine playing during the quiet part of a mission.
func hush(on: bool) -> void:
	var want := -60.0 if on else 0.0
	_players.march.volume_db = move_toward(_players.march.volume_db, want, 0.5)


func set_on(on: bool) -> void:
	AudioServer.set_bus_mute(0, not on)
