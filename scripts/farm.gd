extends RefCounted
## Farming in your base: the seeds you plant, the crops you harvest, the food
## you cook from them at a crafting table, and the farmer who sells seeds and
## buys crops. main.gd does the planting, harvesting, cooking and eating, and
## base.gd saves it all with your base.
##
## Plant a seed on open ground in your base (Plant on the build bar). It grows
## one stage for every floor you go down in the dungeon, and is ripe after
## GROW of them: walk onto it to harvest HARVEST of its crop. A sapling grows
## into a tree instead. Seeds and crops stay in your base. Food goes with you
## into the dungeon, where you eat it with a key (it heals, then you wait
## EAT_COOLDOWN turns to eat again), and it's lost if you die there.

const GROW := 3  # floors down in the dungeon until what you plant is ripe (or a tree)
const HARVEST := 3  # crops you get from each ripe plant
## What you can plant, and what the farmer sells it for (coins). A sapling
## grows into a tree, so it has no crop.
const SEEDS := {
	wheat = {name = "Wheat seeds", one = "wheat seed", many = "wheat seeds", price = 2, crop = "wheat"},
	carrot = {name = "Carrot seeds", one = "carrot seed", many = "carrot seeds", price = 2, crop = "carrot"},
	potato = {name = "Potato seeds", one = "potato seed", many = "potato seeds", price = 2, crop = "potato"},
	sapling = {name = "Sapling", one = "sapling", many = "saplings", price = 3, crop = ""},
}
## The crops you harvest, and what the farmer pays for each (coins).
const CROPS := {
	wheat = {name = "Wheat", one = "wheat", many = "wheat", price = 1},
	carrot = {name = "Carrot", one = "carrot", many = "carrots", price = 1},
	potato = {name = "Potato", one = "potato", many = "potatoes", price = 1},
}
## The food you cook at a crafting table: the crop it takes, how many of it,
## and the HP it heals when you eat it.
const FOODS := {
	bread = {name = "Bread", one = "Bread", many = "Bread", crop = "wheat", needs = 3, heal = 15},
	carrot_stick = {name = "Carrot Stick", one = "Carrot Stick", many = "Carrot Sticks", crop = "carrot", needs = 1, heal = 5},
	hot_potato = {name = "Hot Potato", one = "Hot Potato", many = "Hot Potatoes", crop = "potato", needs = 1, heal = 5},
}
const EAT_COOLDOWN := 5  # turns after eating before you can eat again
const FARMER_CHANCE := 0.5  # chance the farmer is visiting when you come home from the dungeon
const FARMER_NEAR := 6  # he stands this many steps or less from where you appear, if there's room
## Seeds the farmer gives you the first time you walk into him, so you can
## start farming even when dying has cost you all your coins.
const FARMER_GIFT := {wheat = 3, carrot = 1, potato = 1}
## Colours for what you grow, until its art exists.
const SOIL := Color(0.36, 0.24, 0.13)
const LEAF := Color(0.3, 0.62, 0.22)
const CROP_COLORS := {wheat = Color(0.93, 0.78, 0.33), carrot = Color(0.98, 0.55, 0.15), potato = Color(0.72, 0.53, 0.3)}


## None of anything in `table` (SEEDS, CROPS or FOODS): {wheat = 0, ...}.
static func none(table: Dictionary) -> Dictionary:
	var pile := {}
	for id in table:
		pile[id] = 0
	return pile


## How many things there are in `pile`, all kinds together.
static func total(pile: Dictionary) -> int:
	var n := 0
	for id in pile:
		n += pile[id]
	return n


## "1 wheat seed", "3 carrots", "2 Hot Potatoes": `n` of `id` from `table`.
static func amount(table: Dictionary, id: String, n: int) -> String:
	return "%d %s" % [n, table[id].one if n == 1 else table[id].many]


## "3 wheat seeds, 1 carrot seed and 1 potato seed": what's in `pile`, in
## `table`'s order. Empty for nothing.
static func list(table: Dictionary, pile: Dictionary) -> String:
	var parts := []
	for id in table:
		if pile.get(id, 0) > 0:
			parts.append(amount(table, id, pile[id]))
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, -1)) + " and " + parts.back()


## "Bread 2, Carrot Stick 1" for the bar at the bottom: what's in `pile`, by
## name, in `table`'s order. Empty for nothing.
static func counts(table: Dictionary, pile: Dictionary) -> String:
	var parts := []
	for id in table:
		if pile.get(id, 0) > 0:
			parts.append("%s %d" % [table[id].name, pile[id]])
	return ", ".join(parts)


## What a seed grows into, for the build bar and the farmer: "Ripe after 3
## floors down in the dungeon: 3 wheat."
static func grows_into(id: String) -> String:
	if SEEDS[id].crop == "":
		return "Grows into a tree after %d floors down in the dungeon." % GROW
	return "Ripe after %d floors down in the dungeon: %s." % [GROW, amount(CROPS, SEEDS[id].crop, HARVEST)]


## How many of food `id` the crops in `crops` can make.
static func can_cook(crops: Dictionary, id: String) -> int:
	return crops.get(FOODS[id].crop, 0) / FOODS[id].needs


## The food to eat when you're missing `missing` HP, out of `food` (id ->
## how many you have): the one that heals you the most without wasting more
## than half of it, or if they all would, the smallest. Of two that heal as
## much, the one you have more of. "" if you have no food.
static func pick_food(food: Dictionary, missing: int) -> String:
	var best := ""
	for id in FOODS:
		if food.get(id, 0) > 0 and (best == "" or _better(id, best, food, missing)):
			best = id
	return best


static func _better(a: String, b: String, food: Dictionary, missing: int) -> bool:
	var heal_a: int = FOODS[a].heal
	var heal_b: int = FOODS[b].heal
	var fits_a := mini(heal_a, missing) * 2 >= heal_a  # wastes half of it or less
	var fits_b := mini(heal_b, missing) * 2 >= heal_b
	if fits_a != fits_b:
		return fits_a
	if heal_a != heal_b:
		return heal_a > heal_b if fits_a else heal_a < heal_b
	return food[a] > food[b]
