extends RefCounted
## Raids on your base (main.gd runs them). Walk into a totem you built
## (builds.gd) to call one: raids never start on their own. Raiders come in
## from just outside your land (ring()), wave after wave, as strong as the
## enemies on the depth that matches your level when the raid starts. They
## know where you are from the start, and break the walls, gates and
## barricades in their way (Builds.HP), or walk round them when that's
## quicker. Each wave you beat gives coins and materials (reward()), and
## after the last one your walls are patched up. Dying in a raid ends your
## run, like any death.
##
## Heat makes a raid harder, and pay more: it's the Bad Omen wishes you made
## this run (see wishes.gd), plus the raids you already called this run.
## Each point of heat brings one more wave, one more raider in every wave,
## tougher raiders, and a raid boss in every wave after the WAVES-th. It has
## no cap, and starts over with every run.

const Base := preload("res://scripts/base.gd")
const Builds := preload("res://scripts/builds.gd")

const WAVES := 3  # waves in a raid with no heat
const FIRST_WAVE := 3  # raiders in the first wave, with no heat
const WAVE_GROWTH := 2  # and this many more in each wave after it: 3, 5, 7
const BREAK := 5  # turns between one wave and the next, to patch things up
const SPAWN_DIST := 12  # raiders come in at least this many steps away from you, where there's room
const COINS := 5  # coins for beating a wave, times its number: 5, 10, 15
const MATERIALS := 2  # materials for beating a wave, times its number: 2, 4, 6
## Raiders pick their way in as if every WALL_STEPS HP a wall has left were
## one more step: they break a wooden wall (20 HP) rather than walk 7 steps
## round it, and walk a long way round an obsidian one.
const WALL_STEPS := 3.0
## What each point of heat adds:
const HEAT_WAVES := 1  # waves
const HEAT_RAIDERS := 1  # raiders in every wave
const HEAT_STRENGTH := 0.25  # +25% HP and attack for every raider, bosses too
const HEAT_REWARD := 0.25  # +25% coins and materials for beating each wave
## Bosses that join raids, one of them in each wave after the WAVES-th (so
## only with heat), picked at random. A boss here needs setup_boss(depth), and
## its boss_turn() walks with main.gd's _raid_step() when it's a raider (see
## cow.gd).
const BOSSES := [preload("res://scripts/cow.gd")]
const BOSS_MIN_DEPTH := 5  # raid bosses are at least as strong as on this depth, the first boss floor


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


## A raid's heat: the Bad Omen wishes made this run, and the raids already
## called this run.
static func heat(omens: int, raids_before: int) -> int:
	return omens + raids_before


## Waves in a raid at `heat`.
static func wave_count(heat: int) -> int:
	return WAVES + HEAT_WAVES * heat


## Raiders in wave `wave` (1, 2, 3...) of a raid at `heat`, besides its boss.
static func wave_size(wave: int, heat: int) -> int:
	return FIRST_WAVE + WAVE_GROWTH * (wave - 1) + HEAT_RAIDERS * heat


## Bosses in wave `wave`: one in each wave after the WAVES-th.
static func bosses(wave: int) -> int:
	return 1 if wave > WAVES else 0


## How much tougher heat makes raiders: their HP and attack are times this.
static func toughness(heat: int) -> float:
	return 1.0 + HEAT_STRENGTH * heat


## What beating wave `wave` (1, 2, 3...) gives you, when its raiders are as
## strong as on depth `strength`, at `heat`: {coins, materials = {material:
## count}}. The materials are rolled like enemy drops on that depth
## (Builds.roll_material), so steel comes from level 5 and obsidian from
## level 10.
static func reward(wave: int, strength: int, heat := 0) -> Dictionary:
	var more := 1.0 + HEAT_REWARD * heat
	var pile := {}
	for i in roundi(MATERIALS * wave * more):
		var m := Builds.roll_material(strength)
		if m != "":
			pile[m] = pile.get(m, 0) + 1
	return {coins = roundi(COINS * wave * more), materials = pile}
