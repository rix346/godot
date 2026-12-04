extends RefCounted
## Card pool offered on level-up. To add a card: add an entry to POOL and a
## branch in apply() and remove() (passives) or in main.gd's _use_skill() (skills).
## max_stacks is how many times a card can be picked; -1 means no limit.
## Some passives need nothing in apply(): main.gd reads how many copies you
## hold (player.stacks()) times their number below.

## Each card's chance weight, by rarity. With 16 commons and 13 rares, these
## make each rarity show up about as often as 60 and 30 did with 7 and 10:
## about half the cards offered are common, 37% rare, 9% epic, 2% legendary.
const RARITY_WEIGHTS := {common = 26, rare = 23, epic = 10, legendary = 3}
## What each copy of these passives adds (see main.gd for where they count).
const SCAVENGER := 0.1  # chance that an enemy drops a coin (9 copies: every enemy always does)
const PROSPECTOR := 0.1  # chance that an enemy drops a material (8 copies: always, from 25%)
const LUMBERJACK := 1  # wood from every tree you chop
const QUICK_FEET := 0.05  # chance to dodge a hit
const DEEP_BREATH := 0.1  # share of your max HP the stairs heal, on top of main.gd's DESCEND_HEAL (7 copies: all of it)
const THICK_SKULL := 3  # max HP, and you heal to full when you pick it
const BULLY := 2  # damage to enemies with less HP than you
const LUCKY_COIN := 0.1  # chance that the shop's next reroll is free
const EXECUTIONER_BELOW := 0.25  # Executioner: double damage to enemies below this share of their max HP

const RARITY_COLORS := {
	common = Color(0.8, 0.8, 0.8),
	rare = Color(0.4, 0.65, 1.0),
	epic = Color(0.8, 0.45, 1.0),
	legendary = Color(1.0, 0.82, 0.3),
}

const POOL := [
	# Passives
	{id = "tough_hide", name = "Tough Hide", type = "passive", rarity = "common", max_stacks = -1,
		desc = "+5 max HP and heal 5."},
	{id = "sharpened_blade", name = "Sharpened Blade", type = "passive", rarity = "common", max_stacks = -1,
		desc = "+1 attack."},
	{id = "thorns", name = "Thorns", type = "passive", rarity = "common", max_stacks = 3,
		desc = "Enemies that hit you in melee take 1 damage."},
	{id = "keen_eye", name = "Keen Eye", type = "passive", rarity = "common", max_stacks = 3,
		desc = "+15% chance to deal double damage."},
	{id = "quick_study", name = "Quick Study", type = "passive", rarity = "common", max_stacks = 3,
		desc = "+25% XP from kills."},
	{id = "scavenger", name = "Scavenger", type = "passive", rarity = "common", max_stacks = 9,
		desc = "+10% chance that enemies drop a coin."},
	{id = "prospector", name = "Prospector", type = "passive", rarity = "common", max_stacks = 8,
		desc = "+10% chance that enemies drop stone, steel or obsidian."},
	{id = "lumberjack", name = "Lumberjack", type = "passive", rarity = "common", max_stacks = 3,
		desc = "+1 wood from every tree you chop."},
	{id = "antidote", name = "Antidote", type = "passive", rarity = "common", max_stacks = 1,
		desc = "Poison lasts half as long."},
	{id = "quick_feet", name = "Quick Feet", type = "passive", rarity = "common", max_stacks = 3,
		desc = "5% chance to dodge a hit."},
	{id = "deep_breath", name = "Deep Breath", type = "passive", rarity = "common", max_stacks = 7,
		desc = "The stairs heal 10% more of your max HP."},
	{id = "thick_skull", name = "Thick Skull", type = "passive", rarity = "common", max_stacks = -1,
		desc = "+3 max HP and heal to full."},
	{id = "bully", name = "Bully", type = "passive", rarity = "common", max_stacks = -1,
		desc = "+2 damage to enemies with less HP than you."},
	{id = "lucky_coin", name = "Lucky Coin", type = "passive", rarity = "common", max_stacks = 10,
		desc = "10% chance that the shop's next reroll is free."},
	{id = "vampiric", name = "Vampiric Fangs", type = "passive", rarity = "rare", max_stacks = 3,
		desc = "Heal 1 HP every time you hit."},
	{id = "second_wind", name = "Second Wind", type = "passive", rarity = "rare", max_stacks = 3,
		desc = "Regenerate 1 HP every few turns (faster per stack)."},
	{id = "iron_skin", name = "Iron Skin", type = "passive", rarity = "rare", max_stacks = 3,
		desc = "Take 1 less damage from every hit (min 1)."},
	{id = "berserker", name = "Berserker", type = "passive", rarity = "rare", max_stacks = 2,
		desc = "+50% damage while below half HP."},
	{id = "executioner", name = "Executioner", type = "passive", rarity = "rare", max_stacks = 1,
		desc = "Double damage to enemies below 25% HP."},
	{id = "bloodlust", name = "Bloodlust", type = "passive", rarity = "epic", max_stacks = 3,
		desc = "Heal 3 HP on every kill."},
	{id = "glass_cannon", name = "Glass Cannon", type = "passive", rarity = "epic", max_stacks = 2,
		desc = "+3 attack, but -5 max HP."},
	{id = "phoenix_heart", name = "Phoenix Heart", type = "passive", rarity = "legendary", max_stacks = 1,
		desc = "The first time you would die, revive with half your HP."},
	{id = "titans_grip", name = "Titan's Grip", type = "passive", rarity = "legendary", max_stacks = 1,
		desc = "+5 attack and +10 max HP."},
	{id = "night_vision", name = "Night Vision", type = "passive", rarity = "legendary", max_stacks = 1,
		desc = "See the whole floor and every enemy on it. No more fog."},
	{id = "coin_magnet", name = "Coin Magnet", type = "passive", rarity = "epic", max_stacks = 1,
		desc = "Coins fly straight to you instead of dropping on the ground."},
	# Skills (active, used with keys 1-3, cost a turn, have a cooldown)
	{id = "fireball", name = "Fireball", type = "skill", rarity = "common", cooldown = 4, max_stacks = 3,
		desc = "Blast the nearest enemy within 6 tiles for attack +3."},
	{id = "whirlwind", name = "Whirlwind", type = "skill", rarity = "rare", cooldown = 5, max_stacks = 3,
		desc = "Hit every enemy around you (8 directions)."},
	{id = "mend", name = "Mend", type = "skill", rarity = "rare", cooldown = 10, max_stacks = 3,
		desc = "Restore 40% of max HP."},
	{id = "stone_skin", name = "Stone Skin", type = "skill", rarity = "rare", cooldown = 9, max_stacks = 3,
		desc = "Block all damage for the next 2 enemy turns."},
	{id = "dash", name = "Dash", type = "skill", rarity = "rare", cooldown = 5, max_stacks = 3,
		desc = "Pick a direction, then jump up to 3 tiles that way, even over enemies."},
	{id = "bear_trap", name = "Bear Trap", type = "skill", rarity = "rare", cooldown = 6, max_stacks = 3,
		desc = "Set a trap where you stand. The first enemy to step on it is stuck for 3 turns."},
	{id = "chain_lightning", name = "Chain Lightning", type = "skill", rarity = "epic", cooldown = 6, max_stacks = 3,
		desc = "Zap the nearest enemy, then jump to 2 more nearby, for attack damage each."},
	{id = "break_wall", name = "Break Wall", type = "skill", rarity = "legendary", cooldown = 4, max_stacks = 3,
		desc = "Smash a wall next to you into floor to make a new path. The map edge can't break."},
	# Weapons: one equipped at a time, picking another replaces it. Icon is
	# art/weapon_<id>.png. Optional keys change the basic attack (see main.gd
	# _player_attack): atk, crit, hits + hit_mult, reach, pierce, sweep,
	# cleave, giant_slayer. Ranged weapons (see main.gd _shoot) also fire on
	# every step: ranged (tiles), shot_mult, arrows (targets per shot).
	{id = "dagger", name = "Dagger", type = "weapon", rarity = "common", max_stacks = 1,
		hits = 2, hit_mult = 0.6, desc = "Strike twice, each for 60% damage."},
	{id = "sword", name = "Sword", type = "weapon", rarity = "rare", max_stacks = 1,
		atk = 2, desc = "+2 attack."},
	{id = "spear", name = "Spear", type = "weapon", rarity = "rare", max_stacks = 1,
		atk = 1, reach = 2, pierce = true,
		desc = "+1 attack. Reaches 2 tiles and pierces to the enemy behind."},
	{id = "trident", name = "Trident", type = "weapon", rarity = "epic", max_stacks = 1,
		atk = 2, sweep = true, desc = "+2 attack. Also hits enemies on both sides of your target."},
	{id = "mythril_blade", name = "Mythril Blade", type = "weapon", rarity = "epic", max_stacks = 1,
		atk = 4, crit = 0.2, desc = "+4 attack and +20% crit chance."},
	{id = "dragon_slayer", name = "Dragon Slayer", type = "weapon", rarity = "legendary", max_stacks = 1,
		atk = 6, giant_slayer = true, desc = "+6 attack. Double damage to enemies with 15 or more max HP."},
	{id = "excalibur", name = "Excalibur", type = "weapon", rarity = "legendary", max_stacks = 1,
		atk = 5, cleave = true, desc = "+5 attack. Every attack also hits all enemies around you."},
	{id = "bow", name = "Bow", type = "weapon", rarity = "rare", max_stacks = 1,
		ranged = 5, shot_mult = 0.75, desc = "Each step, shoot the nearest enemy (5 tiles) for 75% damage."},
	{id = "starlight", name = "Starlight", type = "weapon", rarity = "epic", max_stacks = 1,
		atk = 2, ranged = 5, arrows = 2, desc = "+2 attack. Each step, shoot the 2 nearest enemies (5 tiles)."},
]


## Picks up to `count` different cards, weighted by rarity. Once you hold a
## weapon, at least one card is never a weapon, so a level-up can't force a swap.
static func roll_choices(player, count := 3) -> Array:
	var available := POOL.filter(func(c): return can_offer(player, c))
	var picked := []
	while picked.size() < count and not available.is_empty():
		var options := available
		if picked.size() == count - 1 and not player.weapon.is_empty() \
				and picked.all(func(c): return c.type == "weapon"):
			var others := available.filter(func(c): return c.type != "weapon")
			if not others.is_empty():
				options = others
		var card: Dictionary = _weighted_pick(options)
		picked.append(card)
		available.erase(card)
	return picked


static func _weighted_pick(cards: Array) -> Dictionary:
	var total := 0
	for c in cards:
		total += RARITY_WEIGHTS[c.rarity]
	var roll := randi() % total
	for c in cards:
		roll -= RARITY_WEIGHTS[c.rarity]
		if roll < 0:
			return c
	return cards.back()


static func can_offer(player, card: Dictionary) -> bool:
	if card.type == "weapon":
		return player.weapon.get("id", "") != card.id
	var stacks: int = player.card_stacks.get(card.id, 0)
	if card.type == "skill" and stacks == 0 and player.skills.size() >= player.MAX_SKILLS:
		return false
	return card.max_stacks < 0 or stacks < card.max_stacks


## Text shown on the card; owned skills are offered as upgrades.
static func describe(player, card: Dictionary) -> String:
	var stacks: int = player.card_stacks.get(card.id, 0)
	if card.type == "weapon" and not player.weapon.is_empty():
		return "%s (Replaces %s)" % [card.desc, player.weapon.name]
	if card.type == "skill":
		if stacks > 0:
			return "Upgrade: cooldown -1 and ready now."
		return "%s Cooldown %d." % [card.desc, card.cooldown]
	if stacks > 0:
		return "%s (owned x%d)" % [card.desc, stacks]
	return card.desc


static func apply(player, card: Dictionary) -> void:
	if card.type == "weapon":
		player.equip(card)
		return
	player.card_stacks[card.id] = player.card_stacks.get(card.id, 0) + 1
	match card.id:
		"tough_hide":
			player.max_hp += 5
			player.heal(5)
		"sharpened_blade":
			player.attack += 1
		"vampiric":
			player.lifesteal += 1
		"thorns":
			player.thorns += 1
		"second_wind":
			player.regen_every = 6 if player.regen_every == 0 else max(2, player.regen_every - 2)
		"keen_eye":
			player.crit_chance += 0.15
		"quick_study":
			player.xp_mult += 0.25
		"iron_skin":
			player.armor += 1
		"berserker":
			player.berserk += 0.5
		"bloodlust":
			player.kill_heal += 3
		"phoenix_heart":
			player.revives += 1
		"night_vision":
			player.night_vision = true
		"coin_magnet":
			player.coin_magnet = true
		"titans_grip":
			player.attack += 5
			player.max_hp += 10
			player.heal(10)
		"thick_skull":
			player.max_hp += THICK_SKULL
			player.heal(player.max_hp)
		"glass_cannon":
			player.attack += 3
			player.max_hp = max(5, player.max_hp - 5)
			player.hp = min(player.hp, player.max_hp)
			player.queue_redraw()
	if card.type == "skill":
		var owned: Dictionary = player.find_skill(card.id)
		if owned.is_empty():
			player.skills.append({id = card.id, name = card.name, cooldown = card.cooldown, ready_in = 0})
		else:
			owned.cooldown = max(1, owned.cooldown - 1)
			owned.ready_in = 0


## Takes one copy of `card` away from the player and undoes what apply() did
## (burning cards at the campfire). Healing it gave you stays.
static func remove(player, card: Dictionary) -> void:
	if card.type == "weapon":
		if player.weapon.get("id", "") == card.id:
			player.equip({})
		return
	var stacks: int = player.card_stacks.get(card.id, 0)
	if stacks == 0:
		return
	if stacks == 1:
		player.card_stacks.erase(card.id)
	else:
		player.card_stacks[card.id] = stacks - 1
	match card.id:
		"tough_hide":
			player.max_hp -= 5
		"sharpened_blade":
			player.attack -= 1
		"vampiric":
			player.lifesteal -= 1
		"thorns":
			player.thorns -= 1
		"second_wind":
			player.regen_every = 0 if stacks == 1 else maxi(2, 6 - 2 * (stacks - 2))  # what the stacks left give
		"keen_eye":
			player.crit_chance -= 0.15
		"quick_study":
			player.xp_mult -= 0.25
		"iron_skin":
			player.armor -= 1
		"berserker":
			player.berserk -= 0.5
		"bloodlust":
			player.kill_heal -= 3
		"phoenix_heart":
			player.revives = maxi(0, player.revives - 1)  # 0 already if it saved you
		"night_vision":
			player.night_vision = false
		"coin_magnet":
			player.coin_magnet = false
		"titans_grip":
			player.attack -= 5
			player.max_hp -= 10
		"thick_skull":
			player.max_hp -= THICK_SKULL
		"glass_cannon":
			player.attack -= 3
			player.max_hp += 5
	if card.type == "skill":
		var owned: Dictionary = player.find_skill(card.id)
		if stacks == 1:
			player.skills.erase(owned)
		else:
			owned.cooldown += 1
	player.max_hp = maxi(1, player.max_hp)
	player.hp = mini(player.hp, player.max_hp)
	player.queue_redraw()
