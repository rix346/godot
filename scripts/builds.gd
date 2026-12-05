extends RefCounted
## What you can build in your base, and the materials it's made of. The build
## bar (build_bar.gd) lists KINDS, and main.gd builds them where you click.
##
## Materials: wood comes from trees and from burning cards at the campfire.
## Stone, steel and obsidian drop from enemies (roll_drop): stone from depth
## 1, steel from depth 5, obsidian from depth 10, and every boss drops
## obsidian. Rocks and ore on land you buy give stone and steel too (see
## base.gd). What you pick up in the dungeon only comes home with a light
## hook: die before that and it's lost.
##
## Tiered kinds come in each of TIERS and cost `cost` of that material (a
## stone wall costs 1 stone). The rest always cost wood, except Plant, which
## costs a seed (see farm.gd). Taking something down gives all of it back.
##
## Raids (see raids.gd) break what you built in their way: HP is how much
## damage that takes, by material, and a kind's `hp` is its share of it.
## Spikes have none: raiders walk over them. What raiders break is lost.

const TIERS := ["wood", "stone", "steel", "obsidian"]
const MATERIALS := ["stone", "steel", "obsidian"]  # the ones besides wood, which main.gd keeps on its own
const TIER_NAMES := {wood = "Wooden", stone = "Stone", steel = "Steel", obsidian = "Obsidian"}
## Each material's colour: on the build bar, on the ground, and for things
## built of it until their art exists.
const COLORS := {
	wood = Color(0.62, 0.42, 0.22), stone = Color(0.6, 0.6, 0.62),
	steel = Color(0.72, 0.8, 0.9), obsidian = Color(0.36, 0.2, 0.55),
}
## In the order the build bar shows them.
const KINDS := {
	wall = {name = "Wall", tiered = true, cost = 1, hp = 1.0, desc = "blocks you, enemies and arrows (%d HP)."},
	gate = {name = "Gate", tiered = true, cost = 2, hp = 1.0, desc = "you walk through it, enemies can't (%d HP)."},
	spikes = {name = "Spikes", tiered = true, cost = 2, desc = "hurt enemies that step on them (%d damage). You can walk on them."},
	barricade = {name = "Barricade", tiered = true, cost = 1, hp = 0.5, desc = "blocks walking, but arrows fly over it (%d HP)."},
	totem = {name = "Totem", tiered = false, cost = 10, hp = 1.0, desc = "walk into it to call a raid on your base (%d HP)."},
	campfire = {name = "Campfire", tiered = false, cost = 10, hp = 1.0, desc = "another campfire to sit by (%d HP)."},
	crafting_table = {name = "Crafting table", tiered = false, cost = 50, hp = 1.0, desc = "walk into it to cook your crops into food (%d HP)."},
	plant = {name = "Plant", tiered = false, cost = 1, desc = "click open ground to plant the seed picked on the right. Click it again to dig it up."},
	soil = {name = "Soil", tiered = false, cost = 2, desc = "click water to turn it into ground."},
	spawn = {name = "Spawn point", tiered = false, cost = 10, desc = "click open ground to appear there when you come home."},
	portal = {name = "Portal", tiered = false, cost = 10, desc = "click open ground to move the portal there."},
}
## Where each material comes from, for the build bar.
const SOURCES := {
	wood = "Wood: chop trees, or burn cards at the campfire.",
	stone = "Stone: break rocks on land you buy, or bring it home from the dungeon.",
	steel = "Steel: mine ore on land you buy, or bring it home from depth 5 and deeper.",
	obsidian = "Obsidian: bring it home from depth 10 and deeper, or from a boss.",
}
## Damage spikes do to an enemy that steps on them, by tier.
const SPIKE_DAMAGE := {wood = 2, stone = 4, steel = 7, obsidian = 12}
## The damage raiders have to do to break a wall, by material. Gates,
## totems and campfires take as much, and barricades half (`hp` in KINDS).
const HP := {wood = 20, stone = 40, steel = 80, obsidian = 160}

## Dungeon drops: the chance an enemy drops a material, the first depth for
## each one, and how likely each is once it can drop (stone 6 : steel 3 :
## obsidian 1). Bosses always drop BOSS_OBSIDIAN obsidian.
const DROP_CHANCE := 0.25
const DROP_FROM := {stone = 1, steel = 5, obsidian = 10}
const DROP_WEIGHT := {stone = 6, steel = 3, obsidian = 1}
const BOSS_OBSIDIAN := 3


## "Stone wall", "Wooden spikes", "Campfire".
static func label(kind: String, tier: String) -> String:
	if not KINDS[kind].tiered:
		return KINDS[kind].name
	return "%s %s" % [TIER_NAMES[tier], KINDS[kind].name.to_lower()]


## The material `kind` is made of: its tier's, or wood.
static func material(kind: String, tier: String) -> String:
	return tier if KINDS[kind].tiered else "wood"


## How much of its material `kind` costs.
static func cost(kind: String) -> int:
	return KINDS[kind].cost


## The damage it takes to break `kind` made of `tier` in a raid, or 0 for
## what raiders don't break (spikes, and soil and the movers, which don't
## stand anywhere).
static func max_hp(kind: String, tier: String) -> int:
	return int(HP[material(kind, tier)] * KINDS[kind].get("hp", 0.0))


## True for the kinds that stand on the map once they're built, and can be
## taken down again. Soil turns water into ground, the spawn point and
## portal just move, and what you plant grows (see farm.gd).
static func stands(kind: String) -> bool:
	return kind not in ["soil", "spawn", "portal", "plant"]


## True for the kinds you (but not enemies, for a gate) can walk over. The
## others stand in the way like a wall.
static func walkable(kind: String) -> bool:
	return kind in ["gate", "spikes"]


## {stone = 0, steel = 0, obsidian = 0}
static func no_materials() -> Dictionary:
	var pile := {}
	for m in MATERIALS:
		pile[m] = 0
	return pile


## "Stone gate (2 stone): you walk through it, enemies can't (40 HP)."
static func describe(kind: String, tier: String) -> String:
	var desc: String = KINDS[kind].desc
	if kind == "plant":
		return "Plant (1 seed): " + desc
	if kind == "spikes":
		desc = desc % SPIKE_DAMAGE[tier]
	elif KINDS[kind].has("hp"):
		desc = desc % max_hp(kind, tier)
	return "%s (%s): %s" % [label(kind, tier), amount(material(kind, tier), cost(kind)), desc]


## What building `kind` does, for messages: "build a stone wall", "build
## steel spikes", "move the portal".
static func verb(kind: String, tier: String) -> String:
	match kind:
		"soil":
			return "turn water into ground"
		"spawn":
			return "move where you appear"
		"portal":
			return "move the portal"
		"spikes":
			return "build " + label(kind, tier).to_lower()
	var what := label(kind, tier).to_lower()
	return "build %s %s" % ["an" if what[0] in ["a", "e", "i", "o", "u"] else "a", what]


## "1 stone", "3 obsidian".
static func amount(material_name: String, n: int) -> String:
	return "%d %s" % [n, material_name]


## "2 stone and 1 steel", "1 stone, 2 steel and 1 obsidian": the materials in
## `pile` (material -> count), in TIERS order. Empty for none.
static func list(pile: Dictionary) -> String:
	var parts := []
	for m in TIERS:
		if pile.get(m, 0) > 0:
			parts.append(amount(m, pile[m]))
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, -1)) + " and " + parts.back()


## What an enemy drops when it dies, as {material: count}, or {} for nothing.
## `depth` is the depth its strength is from, and `bonus` is added to
## DROP_CHANCE (Prospector cards). A boss always drops obsidian.
static func roll_drop(depth: int, boss := false, bonus := 0.0) -> Dictionary:
	if boss:
		return {obsidian = BOSS_OBSIDIAN}
	if randf() >= DROP_CHANCE + bonus:
		return {}
	var m := roll_material(depth)
	return {m: 1} if m != "" else {}


## One of the materials that can drop at `depth`, picked by DROP_WEIGHT, or
## "" if none can.
static func roll_material(depth: int) -> String:
	var total := 0
	for m in DROP_FROM:
		if DROP_FROM[m] <= depth:
			total += DROP_WEIGHT[m]
	if total == 0:
		return ""
	var roll := randi() % total
	for m in DROP_FROM:
		if DROP_FROM[m] <= depth:
			roll -= DROP_WEIGHT[m]
			if roll < 0:
				return m
	return ""
