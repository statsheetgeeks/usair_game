class_name SpaceSim extends OpenSim
## Flying in space. Nothing slows the ship down, so it keeps drifting when the left thumb lifts, and you push
## the other way to stop. Each ship has one ability on the button between the thumbs.

const DRAG := 0.06         ## a trace of drag, so that a ship left alone settles in the end
const BOOST := 330.0
const BOOST_TIME := 1.1
const SHIELD_TIME := 3.5
const MATES := 2

## What each ship can do. push is how hard it accelerates and top is its highest speed.
const SHIPS := {
	"boost": {"ship": "dart", "name": "BOOST", "wait": 4.0, "push": 285.0, "top": 290.0},
	"shield": {"ship": "bulwark", "name": "SHIELD", "wait": 8.0, "push": 215.0, "top": 225.0},
	"drones": {"ship": "shepherd", "name": "SEND\nDRONES", "wait": 5.0, "push": 240.0, "top": 250.0},
}

class Rock:
	var x := 0.0
	var y := 0.0
	var dx := 0.0
	var dy := 0.0
	var r := 20.0
	var ang := 0.0
	var spin := 0.0
	var gone := false

## One of the two drones that fly with the drone-leading ship
class Mate:
	var x := 0.0
	var y := 0.0
	var ang := 0.0
	var cool := 0.0
	var left := 0.0        ## seconds until it comes back
	var mark: Foe

var carry := "boost"       ## the ability picked in the training
var air := false           ## down in the air again, where the plane flies as in chapter 9
var ability := ""
var thrust := Vector2.ZERO
var wait := 0.0            ## seconds until the ability is ready
var boost := 0.0           ## seconds of boost left
var shield := 0.0          ## seconds of shield left
var rocks: Array[Rock] = []
var mates: Array[Mate] = []


func _init(m: Mission) -> void:
	super(m)


## Change to the ship with this ability.
func _board(what: String, picture := "") -> void:
	ability = what
	ship = picture if picture else SHIPS[what].ship
	wait = 0.0
	boost = 0.0
	shield = 0.0
	mates.clear()
	for i in MATES if what == "drones" else 0:
		var m := Mate.new()
		m.x = p.x
		m.y = p.y
		mates.append(m)


func _push(push: Vector2, dt: float) -> void:
	if air:
		super(push, dt)
		return
	thrust = push
	var top: float = SHIPS[ability].top
	speed += push * SHIPS[ability].push * dt
	speed *= 1.0 - DRAG * dt
	boost = maxf(0.0, boost - dt)
	if boost == 0.0 and speed.length() > top:   # settle back to its usual top speed
		speed = speed.move_toward(speed.normalized() * top, 420.0 * dt)
	var next := Vector2(p.x, p.y) + speed * dt
	if next.x < 24.0 or next.x > mission.open.x - 24.0:   # a soft bounce at the edge of the map
		speed.x *= -0.3
	if next.y < 24.0 or next.y > mission.open.y - 24.0:
		speed.y *= -0.3


func button() -> Dictionary:
	if air:
		return {}
	var kind: Dictionary = SHIPS[ability]
	return {"text": kind.name, "ready": wait <= 0.0 and dead_for == 0.0 and won_for == 0.0, "left": wait, "full": kind.wait}


func use_button() -> void:
	if air or not button().ready:
		return
	wait = SHIPS[ability].wait
	sound.emit("order")
	match ability:
		"boost":
			boost = BOOST_TIME
			speed = Vector2.UP.rotated(p.aim) * maxf(BOOST, speed.length())
		"shield":
			shield = SHIELD_TIME
		"drones":
			var taken := []
			for m in mates:
				var best: Foe = null
				for f in foes:
					if f not in taken and (best == null or _far(f) < _far(best)):
						best = f
				if best:
					taken.append(best)
					m.mark = best
					m.left = 4.5


func _far(f: Foe) -> float:
	return Vector2(f.x - p.x, f.y - p.y).length()


func _goals(dt: float) -> void:
	wait = maxf(0.0, wait - dt)
	shield = maxf(0.0, shield - dt)
	_step_rocks(dt)
	_step_mates(dt)


## An alien scout's shield covers its front.
func _deflects(f: Foe, b: Shot) -> bool:
	return f.type == "shade" and absf(angle_difference(f.ang - PI / 2.0, Vector2(-b.vx, -b.vy).angle())) < 1.05


## Scouts circle what they attack and turn slowly, so you can get behind them.
func _think(f: Foe, dt: float) -> void:
	if f.type != "shade":
		super(f, dt)
		return
	f.age += dt
	f.cool -= dt * mission.pace * level.pace
	f.flash = maxf(0.0, f.flash - dt)
	var here := Vector2(f.x, f.y)
	var you := Vector2(p.x, p.y)
	var prey := _prey(f)
	if here.distance_to(you) < 260.0:
		prey = you
	f.look += dt * (0.35 if f.i % 2 else -0.35)
	var go := (prey + Vector2.from_angle(f.look) * 175.0 - here).limit_length(80.0) / 80.0 * 85.0
	var now := Vector2(f.dx, f.dy).lerp(go, minf(1.0, dt * 1.6))
	f.dx = now.x
	f.dy = now.y
	for o in foes:
		if o != f and _near(o.x, o.y, f.x, f.y, 46.0):
			var off := (here - Vector2(o.x, o.y)).normalized() * 70.0 * dt
			f.x += off.x
			f.y += off.y
	f.x += f.dx * dt
	f.y += f.dy * dt
	var free := _clear_of(Vector2(f.x, f.y), 14.0)
	f.x = free.x
	f.y = free.y
	f.ang = rotate_toward(f.ang, (prey - here).angle() + PI / 2.0, 0.7 * dt)
	if f.cool <= 0.0 and here.distance_to(prey) < 290.0 and absf(angle_difference(f.ang, (prey - here).angle() + PI / 2.0)) < 0.4:
		f.cool = 3.2
		for side: float in [-0.09, 0.09]:
			_bullet(f, f.ang - PI / 2.0 + side, 118.0)
			fire[-1].at_bombers = prey != you
	if dead_for == 0.0 and _near(f.x, f.y, p.x, p.y, f.r + 7.0):
		if shield > 0.0:
			_harm(f, 1)
		_hurt("ram")


func _hurt(by: String) -> void:
	if shield <= 0.0:
		super(by)


func _add_rock(at: Vector2, r: float) -> void:
	var k := Rock.new()
	k.x = at.x
	k.y = at.y
	k.r = r
	var way: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(8.0, 26.0) * float(level.pace)
	k.dx = way.x
	k.dy = way.y
	k.ang = randf() * TAU
	k.spin = randf_range(-0.6, 0.6)
	rocks.append(k)


## Rocks drift, stop bullets, and break against a shield.
func _step_rocks(dt: float) -> void:
	for k in rocks:
		k.x += k.dx * dt
		k.y += k.dy * dt
		k.ang += k.spin * dt
		if k.x < k.r or k.x > mission.open.x - k.r:
			k.dx = -k.dx
			k.x = clampf(k.x, k.r, mission.open.x - k.r)
		if k.y < k.r or k.y > mission.open.y - k.r:
			k.dy = -k.dy
			k.y = clampf(k.y, k.r, mission.open.y - k.r)
		if dead_for > 0.0 or won_for > 0.0 or not _near(k.x, k.y, p.x, p.y, k.r + (30.0 if shield > 0.0 else 13.0)):
			continue
		if shield > 0.0:
			k.gone = true
			score += 100
			_boom(k.x, k.y, k.r / 24.0)
			continue
		if p.safe <= 0.0:   # bounce off it
			var off := (Vector2(p.x, p.y) - Vector2(k.x, k.y)).normalized()
			speed = off * maxf(90.0, speed.length() * 0.5)
		_hurt("rock")
	rocks = rocks.filter(func(k: Rock) -> bool: return not k.gone)


func _in_tower(at: Vector2) -> bool:
	for k in rocks:
		if _near(k.x, k.y, at.x, at.y, k.r):
			return true
	return super(at)


func _step_mates(dt: float) -> void:
	for i in mates.size():
		var m := mates[i]
		m.left -= dt
		m.cool -= dt
		if m.mark and (m.mark.gone or m.left <= 0.0):
			m.mark = null
		var here := Vector2(m.x, m.y)
		if m.mark == null:
			var to := Vector2(p.x, p.y) + Vector2(54.0 if i else -54.0, 26.0).rotated(p.aim)
			here = here.lerp(to, 1.0 - exp(-5.0 * dt))
			m.ang = rotate_toward(m.ang, p.aim, 6.0 * dt)
		else:
			var foe := Vector2(m.mark.x, m.mark.y)
			var to := foe + (here - foe).normalized().rotated(0.5) * 80.0
			here = here.move_toward(to, 380.0 * dt)
			m.ang = (foe - here).angle() + PI / 2.0
			if m.cool <= 0.0 and here.distance_to(foe) < 170.0:
				m.cool = 0.16
				_puff(foe.x, foe.y, "spark", 0, 0, 8, 0.2)
				_harm(m.mark, 1)
		m.x = here.x
		m.y = here.y
