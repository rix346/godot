extends RefCounted
## Raids on your base (main.gd runs them). Walk into a totem you built
## (builds.gd) to call one: raids never start on their own. Raiders come in
## from just outside your land (ring()), in WAVES, as strong as the enemies
## on the depth that matches your level when the raid starts. They know
## where you are from the start, and break the walls, gates and barricades
## in their way (Builds.HP), or walk round them when that's quicker. Each
## wave you beat gives coins and materials (reward()), and after the last
## one your walls are patched up. Dying in a raid ends your run, like any
## death.

const Base := preload("res://scripts/base.gd")
const Builds := preload("res://scripts/builds.gd")

const WAVES := [3, 5, 7]  # raiders in each wave
const BREAK := 5  # turns between one wave and the next, to patch things up
const SPAWN_DIST := 12  # raiders come in at least this many steps away from you, where there's room
const COINS := 5  # coins for beating a wave, times its number: 5, 10, 15
const MATERIALS := 2  # materials for beating a wave, times its number: 2, 4, 6
## Raiders pick their way in as if every WALL_STEPS HP a wall has left were
## one more step: they break a wooden wall (20 HP) rather than walk 7 steps
## round it, and walk a long way round an obsidian one.
const WALL_STEPS := 3.0


## The tiles just outside your land (`land` as in base.gd, `area` the
## rectangle around all of it), where raiders come in: not your land, but
## next to it. Diagonals count, so the ring goes round corners.
static func ring(land: Dictionary, area: Rect2i) -> Dictionary:
	var cells := {}
	var outer := area.grow(1)
	for y in range(outer.position.y, outer.end.y):
		for x in range(outer.position.x, outer.end.x):
			var c := Vector2i(x, y)
			if Base.tile(c, land) != "":
				continue
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if Base.tile(c + Vector2i(dx, dy), land) != "":
						cells[c] = true
	return cells


## What beating wave `wave` (1, 2, 3...) gives you, when its raiders are as
## strong as on depth `strength`: {coins, materials = {material: count}}.
## The materials are rolled like enemy drops on that depth (Builds.roll_material),
## so steel comes from level 5 and obsidian from level 10.
static func reward(wave: int, strength: int) -> Dictionary:
	var pile := {}
	for i in MATERIALS * wave:
		var m := Builds.roll_material(strength)
		if m != "":
			pile[m] = pile.get(m, 0) + 1
	return {coins = COINS * wave, materials = pile}
