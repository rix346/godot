# Dungeons: To The Bottom

A turn-based dungeon crawler made in Godot. Every run starts in your base, a calm place where you build with what you bring home. From there, fight your way down an endless dungeon, one floor at a time, or head out into the wild overworld beyond your land. Every time you level up, pick 1 of 3 cards (passives, skills or weapons) and build a different hero each run. Collect coins and spend them at the shopkeeper for even more cards, and face a boss every 5 floors.

![Title screen](docs/title.png)

**Contents:** [Running the game](#running-the-game) · [How to play](#how-to-play) · [Controls](#controls) · [Options](#options) · [Saving](#saving) · [Your base](#your-base) · [Building](#building) · [Raids](#raids) · [Campfire](#campfire) · [Farming](#farming) · [Overworld](#overworld) · [Enemies](#enemies) · [Boss floors](#boss-floors) · [Big floors](#big-floors) · [Coins and the shop](#coins-and-the-shop) · [Wishing well](#wishing-well) · [Light hook](#light-hook) · [Cards](#cards) · [Weapons](#weapons) · [Skills](#skills) · [Passives](#passives) · [Adding art](#adding-art) · [For developers](#for-developers) · [Credits](#credits)

---

## Running the game

You need **Godot 4.5 or newer** (we use 4.7). Use the normal version, not the .NET one.

1. Download Godot from [godotengine.org/download](https://godotengine.org/download). It's a single program, so there's no installer.
2. Get the project:
   - **With GitHub Desktop:** File → Clone repository → `rix346/godot`.
   - **Without Git:** on GitHub press **Code → Download ZIP** and unzip it.
3. Open Godot, press **Import**, pick the `project.godot` file in the folder, then **Import & Edit**.
4. Press **Play** (top right):

   | | Run the game | Stop |
   |---|---|---|
   | Mac | ⌘B | ⌘. |
   | Windows / Linux | F5 | F8 |

The game opens on the title screen. Press **Play** to start (it says **Continue** when you have a run to carry on), or **Options** to change the keys or get a [save code](#save-codes).

### Getting updates

In GitHub Desktop, press **Fetch origin**, then **Pull origin**. Close Godot before pulling. If a pull complains about an untracked `.import` file, delete that file and pull again.

To try a change before it's merged, go to **Current Branch → Pull Requests**, pick the PR and run the game.

---

## How to play

![Gameplay](docs/game.png)

- **Your base.** Every run starts in your base. Chop down trees for wood, and build walls, gates, spikes and more with the build bar. Sit by the campfire to look back on your runs and to buy more land, which comes with enemies on it. Walk into the portal to go down to depth 1. See [Your base](#your-base), [Building](#building) and [Campfire](#campfire).
- **Raids.** Build a totem in your base and walk into it to call a raid: waves of raiders come in from outside your land and break through your walls to get to you. Beat each wave for coins and materials. Raids never start on their own, and dying in one ends your run. The more raids you call in a run, the harder they get, and the more they pay. See [Raids](#raids).
- **Farming.** Plant seeds in your base, and they grow while you're down in the dungeon. Cook what you harvest into food at a crafting table, and eat it in the dungeon to heal. The farmer sometimes visits when you're back, to sell you seeds and buy your crops. See [Farming](#farming).
- **The overworld.** Walk off the outer edge of land you bought to head out into the overworld: big regions of wild land with ruined towers, bandit camps, crypts and overgrown farms to raid for their chests, enemies roaming the open, and the Cow waiting in some of them. Walk off a region's edge to go on to a new, tougher one. The way home is a portal. See [Overworld](#overworld).
- **It's turn-based.** Nothing moves until you do. After each of your actions, every enemy takes its turn.
- **Attack by walking into an enemy.** With a melee weapon or your fists, that hits for **2× your attack** (the ATK in the bar at the bottom). Holding a bow it's a plain 1× hit, since the bow does its damage by shooting.
- **Healing.** You heal **1 HP every 10 turns** on your own, and 30% of your max HP every time you take the stairs. Cards like Second Wind, Vampiric Fangs, Bloodlust, Mend and Deep Breath heal more.
- **Clear the floor.** When every enemy on a floor is dead, the **stairs** appear. Step on them to go one depth deeper, and you **heal 30% of your max HP** on the way down. The dungeon never ends. Each depth has 2 more enemies than the last, up to 20, and after that the enemies just keep getting tougher. See [Enemies](#enemies).
- **Boss floors.** Every 5th depth (5, 10, 15, ...) is a cave with one boss in it, the Cow. See [Boss floors](#boss-floors).
- **Big floors.** From depth 2, some floors are 4 screens in size, with twice the enemies. The map follows you around, and a minimap shows where you've been. See [Big floors](#big-floors).
- **Coins and the shop.** Enemies sometimes drop coins. Spend them at the shopkeeper, who shows up on some floors, or on seeds at the farmer. See [Coins and the shop](#coins-and-the-shop).
- **Materials.** Enemies sometimes drop stone, steel or obsidian to build with. You carry them until a light hook takes you home, and lose them if you die first. See [Materials](#materials).
- **Wishing well.** From depth 2, a wishing well sometimes shows up when you clear a floor. A wish makes the rest of the run harder, and kills give more XP. Bad Omen makes raids harder instead. See [Wishing well](#wishing-well).
- **Light hook.** From depth 2, a light hook sometimes shows up when you clear a floor, and always on a boss floor. Step on it to go up to your base in the middle of a run, then take the portal back down. See [Light hook](#light-hook).
- **Fog of war.** You see 7 tiles around you, and walls block your view. Places you've already seen stay on the map, darker.
- **Level up.** Kills give XP. Each level-up pauses the game and offers **3 cards**, and you pick one. Each level needs a bit more XP than the last.
- **Saving.** Your run is saved as you play, so you can close the game (or the browser tab) whenever you like, and **Continue** on the title screen carries on where you left off. A [save code](#save-codes) moves your progress to another browser or computer. See [Saving](#saving).
- **Dying.** The run is over, and its save with it. Your coins and the materials, seeds and food you're carrying are lost. Press **R** to go back to your base and start a new run, or **Esc** to go back to the menu.

The bar at the bottom shows depth, turn, HP, attack, level, XP, enemies left, your weapon, skills, food (once you have some), passives, your wishes (once you've made one) and the last few combat messages. In the dungeon it also shows the materials you're carrying, and in the overworld the region you're in instead of the depth, and everything you're carrying. In your base it shows your wood (and your stone, steel and obsidian, once you have some) instead of the depth and turn, your crops next to your food, and the enemies left on your land, if there are any. During a raid it shows the wave and how many raiders are left, or how many turns until the next wave, and the raid's [heat](#heat) if it has any. Your coins are in its top-right corner.

You start with **20 HP** and **3 attack**.

---

## Controls

These are the default keys. You can change the keys for moving, waiting, skills and eating in [Options](#options).

| Key | Action |
|---|---|
| Arrows / WASD | Move. Walk into an enemy to attack it |
| Space or `.` | Wait one turn |
| 1, 2, 3 | Use skill 1-3. Break Wall and Dash then ask for a direction (a move key) |
| E | Eat the food that suits how hurt you are. It uses a turn, and then you wait 5 turns to eat again |
| Left mouse click on an enemy | Choose the target for a ranged weapon (doesn't use a turn) |
| Walk into a tree, rock or ore in your base or the overworld | Chop the tree for 2 wood, break the rock for 2 stone, or mine the ore for 2 steel |
| Walk onto a ripe crop in your base | Harvest it |
| Left mouse click on the build bar in your base | Pick what to build, and what it's made of |
| Left mouse click on the map in your base | Build what's picked on the build bar, or take down what you built and get it all back. With Plant picked, plant a seed, or dig it up again (doesn't use a turn, except during a raid) |
| Right mouse click on the map in your base | Take down what you built, whatever is picked (doesn't use a turn, except during a raid) |
| 1-7 or click | Pick a card on the level-up screen, buy one in the shop (1-3), make a wish at the well (1-4), cook at the crafting table (1-3), or buy and sell at the farmer (1-7) |
| Shift + 1-7 or Shift + click | Cook all you can at the crafting table, or at the farmer, buy as many seeds as you can pay for or sell all of a crop |
| Walk into the shopkeeper | Open the shop (doesn't use a turn) |
| Walk into the wishing well | See the wishes (doesn't use a turn) |
| Walk into the campfire in your base | Sit by the fire: your stats, and burning cards for wood (doesn't use a turn) |
| Walk into a totem in your base | Call a raid: walk into it twice in a row to start one (doesn't use a turn) |
| Walk into the crafting table in your base | Cook your crops into food (doesn't use a turn) |
| Walk into the farmer | Buy seeds and sell your crops (doesn't use a turn) |
| Step on the light hook | Go up to your base in the middle of a run |
| Walk off the outer edge of land you bought | Head out into the [overworld](#overworld). The first time it only tells you what's out there, so walk that way twice (no turn passes the first time) |
| Walk off the edge of an overworld region | Go on to a new region, also twice |
| Walk into a chest in the overworld | Open it (uses a turn) |
| Step into the portal in the overworld | Go home |
| R | Go back to your base after dying, or reroll the shop's cards (5 coins) |
| Esc | Leave the shop, the well, the crafting table or the farmer, cancel Break Wall, or go back to the title screen (your run is saved) |

---

## Options

![Options](docs/options.png)

Press **Options** on the title screen.

- **Change a key.** Click a key, then press the new key for it. Each action can have two keys, and **Backspace** clears one. A key only does one thing, so if it was already in use, it moves over and the screen says where from. **Default keys** puts every key back. Your keys are saved, so they stay after you quit.
- **Keys you can't change:** Esc, R (after dying and in the shop), Shift (at the crafting table and the farmer) and the number keys that pick a card: 1, 2, 3 on the level-up and shop screens and at the crafting table, 1-4 at the wishing well, and 1-7 at the farmer.
- **Save code.** All your progress as one line of text, to copy and keep somewhere safe, or to load in another browser or on another computer. See [Save codes](#save-codes).
- **Reset base progress.** Starts your base over: everything you built and planted, the trees, rocks and ore you cleared, your wood, stone, steel and obsidian, your seeds, crops and food, and the land you bought are gone, and the base is back to how it was on your first run. It asks first, and its **Yes** button only works after a 5-second countdown, so you have time to think it over. Your keys stay as they are.

---

## Saving

Your run is saved as you play: a moment after you stop moving, every 10 turns while you keep going, when you take the stairs, a light hook or a portal, when you head into the overworld or a new region of it, and when you go back to the menu with **Esc**. So you can close the game, or the browser tab, whenever you like.

- **Continue.** While you have a run going, **Play** on the title screen says **Continue**, and you carry on just where you were: the same floor and the places you've seen on it, every enemy where it was and as hurt as it was (the Cow even keeps winding up its attack), the coins, materials and bear traps on the floor, the shop and the well, your HP, cards, skills, coins, wishes and food, and a level-up you hadn't picked a card for yet. In your base, a raid carries on from the same wave. In the [overworld](#overworld), you carry on in the same region, with its chests open or shut as you left them.
- **Dying ends the run,** and its save, so Play starts a new one. Your base, your stats and your keys are saved on their own, and they stay.
- **In the browser** (on itch.io), it's all saved in your browser, so it's still there when you come back, but only in that browser on that computer. Private windows and clearing your browsing data lose it, and so can privacy settings that block saving in games that run inside another page (like Safari's "Prevent cross-site tracking"). A save code keeps it safe.

### Save codes

![The Save code box in Options, with a code picked out and copied](docs/save-code.png)

A save code is all your progress (your base, your run, your stats and your keys) as one line of text. Keep it as a backup, or use it to carry on in another browser or on another computer.

- **Get yours:** Options → **Save code**. It's picked out already, so press **Copy** (or Ctrl+C, Cmd+C on a Mac) and paste it somewhere safe, like a note or a message to yourself. A code is your progress at the moment you made it, so make a new one after you've played.
- **Load one:** Options → Save code → **Load a code**, paste it into the box (Ctrl+V, Cmd+V on a Mac) and press **Load**. It tells you what run the code holds and asks first, because the code's progress takes the place of everything you have there now. Then press **Continue** on the title screen.
- **It can't be changed by hand.** A code looks like random letters, and it's signed: a code with even one letter changed, or one that was cut off when it was copied, doesn't load. Spaces and line breaks in it don't matter.

---

## Your base

![Your base](docs/base.png)

Every run starts in your base, and when you die, **R** brings you back there. A [light hook](#light-hook) can also take you there in the middle of a run. It's a calm place with no fog, and the only enemies come with [land you buy](#buying-land), or with a [raid](#raids) you call yourself.

- **Chop trees.** Walk into a tree to chop it down. You get **2 wood** (more with the Lumberjack card), and the tree leaves open ground. Chopping uses a turn, like an attack. Trees don't grow back. The bar at the bottom shows your wood. [Land you buy](#buying-land) also has rocks to break for stone and ore to mine for steel, the same way.
- **Build.** Pick something on the build bar along the bottom of the map, then click the map to build it: walls, gates, spikes and barricades in wood, stone, steel or obsidian, a totem to call raids, another campfire, a crafting table, soil to fill in water, and new spots for where you appear and for the portal. Click what you built to take it down and get it all back. See [Building](#building).
- **Farm.** Plant seeds with the build bar, and they grow while you're down in the dungeon. Cook what you harvest into food at a crafting table to take down with you, and trade with the farmer when he visits. See [Farming](#farming).
- **It's saved.** What you built, the trees, rocks and ore you've cleared, your wood and other materials, what you planted, your seeds and crops, the food you keep at home, and your land (with the enemies still on it) stay after you die and after you quit the game. In the browser version on itch.io they're saved in your browser. Private windows and clearing your browsing data lose them. To start your base over, use **Reset base progress** in [Options](#options).
- **Sit by the campfire.** Walk into it to see your stats, burn cards for wood and buy more land. See [Campfire](#campfire).
- **Go down.** Walk into the portal to start the run on depth 1, or to go back to your run after a light hook. It starts out between the four stones, and you can move it with the build bar.
- **Head out.** Walk off the outer edge of land you bought to head out into the [overworld](#overworld).

---

## Building

![Building in your base: stone, steel and obsidian walls, a steel gate with obsidian spikes in front of it, wooden and stone barricades, a second campfire with the spot where you appear moved next to it, a totem, and the build bar with Wall and Stone picked](docs/building.png)

In your base, the **build bar** along the bottom of the map picks what a click builds. Pick a thing on the left, and for walls, gates, spikes and barricades, the material it's made of on the right. The material buttons show how much of each you have. With Plant picked, your seeds take their place. Hover over a button to see what it does and what it costs, or where its material comes from.

- **Left click** the map to build what's picked. The gold outline shows where a click will build, and it turns red when you don't have enough. Building doesn't use a turn, except during a [raid](#raids).
- **Take it down** with a left or right click, and you get **all of it back**. A right click only ever takes things down, whatever is picked. The base's own walls are wooden walls, so they come down for 1 wood each.
- **Where you can build:** open ground on your land. Not on trees, rocks, ore, water (except with soil), the campfire, the portal, the spot where you appear, crops, the farmer, coins or materials lying on the ground, an enemy, or where you stand.
- **It's saved** with the rest of your base.

| Build | Cost | What it does |
|---|---|---|
| **Wall** | 1 | Blocks you, enemies and arrows |
| **Gate** | 2 | You walk through it, enemies can't |
| **Spikes** | 2 | Hurt an enemy that steps on them: 2 damage for wooden spikes, 4 for stone, 7 for steel and 12 for obsidian. You can walk on them, and they don't hurt you |
| **Barricade** | 1 | Blocks walking, but arrows fly over it, yours and the archers' |
| **Totem** | 10 wood | Walk into it to call a [raid](#raids) on your base |
| **Campfire** | 10 wood | Another campfire to sit by |
| **Crafting table** | 50 wood | Walk into it to cook your crops into food. See [Crafting table](#crafting-table) |
| **Plant** | 1 seed | Click open ground to plant the seed picked on the right. Click it again to dig it up and get the seed back, or to harvest it once it's ripe. See [Farming](#farming) |
| **Soil** | 2 wood | Click water to turn it into ground. Click that ground again to dig it back out and get the wood back |
| **Spawn point** | 10 wood | Click open ground to appear there when you come home. You can click where you stand |
| **Portal** | 10 wood | Click open ground to move the portal there |

Walls, gates, spikes and barricades come in **wood, stone, steel and obsidian**, and cost that much of the material they're made of: a stone wall costs 1 stone, and steel spikes 2 steel. A wooden wall looks just like the base's own walls. The material changes how they look, how hard spikes hit, and how much it takes a raid to break them (see [Raids](#raids)). Moving the spawn point or the portal costs 10 wood every time, and you don't get it back.

### Materials

| Material | Where it comes from |
|---|---|
| **Wood** | Chop trees (2 each), burn cards at the [campfire](#campfire), or chests lying in the open in the [overworld](#overworld) |
| **Stone** | Break rocks on [land you buy](#buying-land) or in the overworld (2 each), enemies from depth 1, or bandit camps' chests |
| **Steel** | Mine ore on land you buy or in the overworld (2 each), enemies from depth 5, or bandit camps' chests |
| **Obsidian** | Enemies from depth 10, every boss, and crypts' chests |

**Drops.** When an enemy dies, there's a **25%** chance it drops a material on its tile (more with the Prospector card). Walk over it to pick it up. Which material depends on the depth: stone from depth 1, steel from depth 5 and obsidian from depth 10. Stone is the most common, then steel, then obsidian (6 : 3 : 1 once all three can drop). Every boss drops **3 obsidian**. Enemies on your land drop them too, going by the depth their strength comes from.

**Bring them home.** Materials you pick up in the dungeon aren't yours yet: you **carry** them, and the bar at the bottom shows what you're carrying. Take a [light hook](#light-hook) up to your base and they're yours to build with, and saved. **If you die before that, they're lost** (unless Phoenix Heart brings you back). Materials still lying on the floor when you take the stairs or a light hook are left behind, like coins. The ones you pick up on your own land go straight into your base. In the [overworld](#overworld) you carry everything you gather or find, wood and seeds too, until a portal takes you home.

---

## Raids

![A raid on the base: a goblin on the spikes in front of the steel gate, next to the hole where it broke a wooden wall, another goblin coming past the barricades, a raider hitting the house's top wall, and the bar showing "Raid: wave 1/3, 3 left"](docs/raid.png)

Build a **totem** (10 wood) and walk into it to call a raid on your base. Raids never start on their own. The first time you walk into the totem it tells you what's coming, and walking into it again starts the raid. That doesn't use a turn.

- **Three waves:** 3 raiders, then 5, then 7, or more with [heat](#heat). They're as strong as the enemies on the depth that matches your level when the raid starts (at level 4, the ones on depth 4), and from level 9 some are elites.
- **They come from outside.** Raiders come in from just outside your land, at least 12 steps away from you when there's room. Once your land is more than one screen, the minimap shows them as red dots, and the ones still outside your land at the edge of the map.
- **They know where you are,** and come straight for you. They break what's in their way: walls, gates, barricades, totems, campfires you built and the base's own walls. Or they walk round it, when that's quicker: they break a wooden wall rather than walk 7 steps round it, but walk a long way round an obsidian one. They can't get through trees, rocks, ore or water, and they walk over spikes (which hurt them). Archers only shoot once they're on your land.
- **What they break is gone,** and so is what it was made of. A wall that's been hit shows how much it has left.
- **Beating a wave** gives **coins** (5 for wave 1, 10 for wave 2, 15 for wave 3, and so on) and **materials** (2, 4, 6 and so on, the way enemies drop them on the raid's depth: stone, then steel from level 5 and obsidian from level 10), and more with heat. They go straight into your base. The next wave comes **5 turns** later, so you have time to patch things up.
- **After the last wave,** your walls are patched up: anything that was hit but not broken is as good as new. Stories at the campfire counts the raids you've held off.
- **During a raid,** building and taking things down use a turn, and the campfire and the portal don't work. Raiders killed outside your land give you their coins and materials straight away.
- **Dying in a raid ends your run,** like any other death. What the raid broke stays broken.

How much it takes to break each thing:

| | Wood | Stone | Steel | Obsidian |
|---|---|---|---|---|
| **Wall**, **gate** | 20 | 40 | 80 | 160 |
| **Barricade** | 10 | 20 | 40 | 80 |
| **Totem**, **campfire**, **crafting table** | 20 | | | |

The base's own walls are wooden walls (20). Spikes, trees, rocks, ore, water and the base's first campfire can't be broken. Raiders walk over your crops without hurting them, and round the farmer. Each hit takes off as much as the raider's attack.

### Heat

![A raid at heat 1: wave 4 of 4 coming in from outside the land with the Cow among them, a goblin on the spikes by the steel gate, and the bar showing "Raid: wave 4/4, 11 left, heat 1"](docs/raid-heat.png)

Every raid you call in a run makes the next one harder, and so does the [Bad Omen](#wishing-well) wish. That's the raid's **heat**: the Bad Omens you've made this run, plus the raids you've already called this run. The totem tells you the heat before you start, and the bar shows it during the raid. Heat has no cap, so calling raid after raid with a few Bad Omens gets wild, and you can't farm easy raids to get strong before you go down to depth 1. It starts over with every run. Each point of heat brings:

- **1 more wave,** and every wave after the 3rd has a [raid boss](#raid-bosses) in it.
- **1 more raider** in every wave.
- **+25% HP and attack** for every raider, raid bosses too.
- **25% more coins and materials** for beating each wave.

| Heat | Waves | Raiders in each wave | Raid bosses | Raiders' HP and attack | Coins for beating every wave |
|---|---|---|---|---|---|
| 0 | 3 | 3, 5, 7 | none | as usual | 30 |
| 1 | 4 | 4, 6, 8, 10 | 1 | +25% | 63 |
| 3 | 6 | 6, 8, 10, 12, 14, 16 | 3 | +75% | 185 |
| 6 | 9 | 9, 11, 13, ... 25 | 6 | +150% | 565 |

### Raid bosses

A boss comes in each wave after the 3rd, so only when the raid has heat. For now the only raid boss is [the Cow](#the-cow). New bosses can join raids too.

- **It's tough.** A raid Cow is as strong as the Cow on depth 5, or on the depth that matches your level if that's deeper, and heat makes it tougher still.
- **It comes for you like a raider.** It knows where you are, and breaks the walls and gates in its way. It still only walks every other turn, and still uses its big attacks. Its charge stops at walls, gates and barricades.
- **The bar counts it** with the raiders left, and the wave isn't beaten until it's dead. Like on a boss floor, it drops 5 coins and 3 obsidian, and Stories counts it as a boss beaten.

---

## Campfire

![The campfire's three cards](docs/campfire.png)

Walk into the campfire in your base to sit by it. It doesn't use a turn. Pick one of its three cards with a click or **1**, **2**, **3**. **Esc** goes back, then leaves.

- **Stories.** Your stats: this run so far (your level, deepest depth, overworld regions, kills, turns and coins), your best run (deepest depth, highest level, most kills, most turns), all your runs together (runs, enemies killed, bosses beaten, raids held off, coins found, wishes made, trees chopped, cards burned, overworld regions explored and chests opened), and how your last run ended and what killed you. They're saved, so they stay after you quit. Runs from before the campfire was added aren't counted.
- **Burn cards.** Pick cards you hold and throw them into the fire for wood: **1** for a common card, **2** for a rare, **3** for an epic and **5** for a legendary. Each copy of a passive and each skill upgrade is its own card. A burned card is gone for the rest of the run, and so is what it did (healing it gave you stays). Burn your last copy of a skill to free its slot. Your cards only last for one run, so this is for when a [light hook](#light-hook) brings you home in the middle of one.
- **Base upgrades.** A map of your land, 3 × 3 screens with your base in the middle, where you buy more of it. See [Buying land](#buying-land).

![Your stats in Stories](docs/campfire-stories.png)

![Picking cards to burn](docs/campfire-burn.png)

### Buying land

![Buying land at the campfire](docs/land.png)

Your base is the middle of a 3 × 3 map of land, and **Base upgrades** at the campfire shows all of it. Each piece of land is one screen, as big as your base.

- **Buy it with wood.** Click land that's for sale, then the **Buy** button. The first piece costs **50 wood**, then **100**, **250**, **500**, **1000**, **2500**, **5000** and **10000**. You can only buy land next to land you already own, so you can always walk onto it.
- **What's on it.** Each new piece of land is different: open ground with one or two ponds, clumps of trees, clumps of rocks to break for **stone**, a vein of ore to mine for **steel**, and forest along the outer edge of your land. Beyond that edge lies the [overworld](#overworld). A rock or ore gives 2, like a tree. Chop, mine and build on it like on the rest of your base.
- **Enemies.** New land comes with **6 enemies**, as strong as the ones on the depth that matches your level when you buy it (at level 4, the ones on depth 4). So land bought on a [light hook](#light-hook) visit in the middle of a run has tougher enemies, and from level 9 some are elites. They give XP and drop coins as usual, and dying to them ends your run like any other death.
- **They follow you.** Enemies come after you anywhere on your land, into the middle of your base too. Once killed they're gone for good. The ones still alive are saved as hurt as they are, so they're still there on your next run. When you come back to your base, any that wandered off are back inside their own land, so none are waiting where you appear.
- **A bigger map.** Once your land is more than one screen, the map follows you and a minimap in the corner shows all of it, with enemies as red dots. Land you don't own yet is dark, with its price on it.
- **It's saved** with the rest of your base. **Reset base progress** in [Options](#options) takes your land back.

![Your base with land bought to the north and west](docs/land-base.png)

---

## Farming

![Farming in your base: wheat, carrots and potatoes at every stage from seeds to ripe, three saplings growing, the crafting table, the farmer visiting, and the build bar with Plant and wheat seeds picked](docs/farming.png)

Grow crops in your base, cook them into food at a crafting table, and take the food down into the dungeon to heal.

- **Plant.** Pick **Plant** on the build bar, then a seed on the right of it (the buttons show how many you have), and click open ground on your land. It doesn't use a turn, except during a [raid](#raids). Click it again to dig it up and get the seed back. Your first seeds come from the [farmer](#the-farmer), and chests in overgrown farms in the [overworld](#overworld) have some too.
- **It grows while you're away.** What you plant grows a stage every time you go down a floor in the dungeon, and is **ripe after 3 floors**. Nothing grows while you're in your base.
- **Harvest.** Walk onto a ripe crop (or click it with Plant picked) to get **3** of it: wheat, carrots or potatoes. Walking onto it uses a turn, like a step. It stays ripe until you harvest it. You and enemies can walk over a crop that isn't ripe without hurting it.
- **Saplings** grow into a **tree** after 3 floors, to chop for wood like any other.
- **Crops stay in your base.** Only food goes down into the dungeon.
- **It's saved** with the rest of your base: what you planted, your seeds and crops, and the food you keep at home.

| Seed | The farmer sells it for | Grows into |
|---|---|---|
| **Wheat seeds** | 2 coins | 3 wheat |
| **Carrot seeds** | 2 coins | 3 carrots |
| **Potato seeds** | 2 coins | 3 potatoes |
| **Sapling** | 3 coins | a tree |

### Crafting table

![The crafting table: Bread, Carrot Stick and Hot Potato, with what each takes and how many you have](docs/crafting-table.png)

Build a **crafting table** (50 wood) and walk into it to cook your crops into food. It doesn't use a turn. Click a food or press **1**, **2**, **3** to cook one, or hold **Shift** to cook as many as your crops make. **Esc** leaves.

| Food | Takes | Heals |
|---|---|---|
| **Bread** | 3 wheat | 15 HP |
| **Carrot Stick** | 1 carrot | 5 HP |
| **Hot Potato** | 1 potato | 5 HP |

### Eating

- **Press E to eat.** It picks the food that heals you the most without wasting more than half of it: missing 8 HP or more, a Bread, and less than that, a Carrot Stick or Hot Potato (whichever you have more of). If you only have one kind, you eat that. Eating uses a turn, and you can't eat at full HP.
- **5 turns between meals.** After you eat, you wait 5 turns before you can eat again. The bar at the bottom shows your food, and the turns left to wait.
- **Food goes down with you.** When you walk into the portal, all your food comes with you, and a [light hook](#light-hook) brings what's left back home. The same when you head out into the [overworld](#overworld), and its portal brings it home. **If you die in the dungeon, the food you're carrying is lost** (unless Phoenix Heart brings you back). Dying in your base doesn't lose it.

### The farmer

![The farmer's stall: four seeds to buy on top with their prices, and your wheat, carrots and potatoes to sell below](docs/farmer.png)

Every time you come back to your base from the dungeon (after dying, or on a light hook), there's a **50%** chance the farmer is visiting. He stands near where you appear, and stays until you go down the portal. He can't be hurt, and enemies walk round him. Walk into him to trade. It doesn't use a turn.

- **The first time** you meet him, he gives you 3 wheat seeds, 1 carrot seed and 1 potato seed to get you started.
- **He sells seeds** for 2 coins each, and saplings for 3 coins.
- **He buys your crops** for 1 coin each.
- Click a card or press **1-4** to buy a seed and **5-7** to sell a crop, one at a time. Hold **Shift** to buy as many as you can pay for, or to sell all of a crop. **Esc** leaves.

---

## Overworld

![The overworld: a path leading up to a bandit camp, with its tents, its chest and an Orc, a Goblin and an Archer guarding it, trees and ponds around it, and the minimap showing the way you came past a ruined tower](docs/overworld.png)

Beyond your land lies the **overworld**: wild land full of enemies, with old structures to raid for the chests inside them. It's more dangerous than buying land one piece at a time, and it's different every time you go.

- **Head out.** Walk off the outer edge of any land you bought, where the 3 × 3 map of your land ends. The first time, the log says what's out there and no turn passes. Walk that way again to head out. You can't leave during a [raid](#raids).
- **It's part of your run.** Heading out starts a run, like the portal does, or carries on with the one you're on. You keep your HP, level, cards, coins and wishes, and your food comes with you. Kills give XP and drop coins and materials as usual, and dying out there ends the run.
- **Regions.** The overworld comes in **regions** of 120 × 72 tiles (4 × 4 screens), made at random when you get there. The map follows you, and the minimap in the corner shows what you've seen: chests in gold until you open them, and the portal once you've found it. You see 7 tiles around you, like in the dungeon, and Night Vision lights up the whole region.
- **Travel on.** Walk off any edge of a region (it asks first too) to go on to a brand new region, and you arrive on its far side. The region you leave is gone for good, so you can't go back. Every new region's enemies are tougher, and travelling doesn't heal you.
- **Enemies.** Packs of 2 to 4 roam the open, and guards wait inside every structure. They're as strong as the enemies on the depth that matches your level when you get to the region, plus one depth for every region you've already been through on that trip: at level 4, the ones on depth 4 in your first region, and on depth 6 in your third. Once they're as strong as on depth 9, some are elites, like in the dungeon.
- **Structures.** Each region has 6 to 8 of them, with dirt paths between their doors. Walk into a chest to open it. That uses a turn. A few more chests lie out in the open. Chests in tougher regions hold more coins, steel and obsidian.

| Structure | Its guards | Its chest |
|---|---|---|
| **Ruined tower** | Wraiths and Bats | Coins, and a **card** to pick (like a level-up card) |
| **Bandit camp** | Archers, Orcs and Goblins | Coins, **steel** and **stone** |
| **Crypt**, with graves round it | Spiders and Wraiths, and one is always an elite | Coins and **obsidian** |
| **Overgrown farm** | Rats and Goblins | A few coins, two kinds of **seeds** and some **food** |
| A chest lying in the open | – | Coins, **wood**, and sometimes stone, steel or obsidian |

- **Gather.** Chop trees, break rocks and mine ore out there too, the same way as in your base.
- **Carry it home.** Coins go in your purse and food in your bag, but everything else you find (wood, stone, steel, obsidian and seeds) you **carry**, and the bar at the bottom shows it. **If you die before you get home, it's lost**, like materials in the dungeon.
- **The way home is a portal.** Half the regions have an **arena** where [the Cow](#the-cow) waits, and when you beat it a portal home opens in the middle of the arena. The others have a portal standing somewhere in the open, far from where you arrive. The log says which one it is when you get there. The arena's Cow is as strong as a raid's: like the Cow on depth 5, or on the depth that matches the region's enemies if that's deeper.
- **Home again.** Step into the portal and you're back in your base. What you carried is yours to build and plant with now, and saved, your food goes back home, and poison wears off on the way. The run goes on: the portal in your base takes you down to depth 1, or back to your run in the dungeon if a [light hook](#light-hook) brought you up.
- **Saving.** Your run is saved out there too, so **Continue** puts you back in the same region, with the same chests (open or shut), enemies and what you've seen. Your base isn't saved while you're away, since you can't change it from out there.
- **Stories** at the [campfire](#campfire) counts the regions you've explored and the chests you've opened.

---

## Enemies

Enemies get stronger the deeper you go: **+2 HP per depth** and **+1 attack every 2 depths**. The table shows their stats at the depth where they first appear.

| Enemy | From depth | HP | Attack | XP | Coin drop | Special |
|---|---|---|---|---|---|---|
| Rat | 1 | 4 | 1 | 1 | 18% | – |
| Bat | 1 | 3 | 1 | 2 | 26% | Fast: acts twice per turn |
| Goblin | 1 | 7 | 2 | 2 | 26% | – |
| Archer | 2 | 7 | 2 | 3 | 34% | Shoots you from up to 5 tiles away in a straight line |
| Orc | 2 | 14 | 3 | 4 | 42% | Tough |
| Brute | 3 | 24 | 7 | 8 | 74% | Slow: rests every other turn (shows a "z") |
| Wraith | 3 | 13 | 6 | 6 | 58% | Hits hard |
| Spider | 3 | 10 | 3 | 4 | 42% | **Poison:** its bite deals 1 damage per turn for 3 turns |
| Knight | 5 | 23 | 9 | 10 | 90% | The hardest hitter |

Enemies chase you once you're within 7 tiles of them, or further with the [Loud Steps](#wishing-well) wish.

### Deeper down

- **Up to 20 enemies a floor.** A floor has 3 + 2 × depth enemies, which reaches 20 on depth 9. Deeper floors don't get more crowded, they get harder. [Big floors](#big-floors) have twice as many, up to 40.
- **A tougher mix.** On depth 1 every enemy type is about as likely. The deeper you go, the more often the tough types show up and the weak ones fade out. By depth 10 a Knight is 10 times as likely as a Rat.
- **Elites.** From depth 9, some enemies spawn as **elites** with a **gold frame**: 5% of them on depth 9, then 5% more every depth, up to 75%. An elite has **double HP**, **1.5× attack** and gives **double XP**, and it **always drops a coin**. Its name starts with "Elite" in the log.

| Depth | Enemies | Knights, Brutes, Wraiths | Rats, Bats, Goblins | Elites |
|---|---|---|---|---|
| 1 | 5 | – | 100% | – |
| 4 | 11 | 33% | 28% | – |
| 9 | 20 | 57% | 14% | 5% |
| 14 | 20 | 69% | 8% | 30% |
| 19 | 20 | 78% | 4% | 55% |
| 24 | 20 | 85% | 2% | 75% |

---

## Boss floors

Every 5th depth (5, 10, 15, ...) is a **boss floor**: one big cave instead of rooms, drawn with the depth 1 tiles, with a boss and no other enemies. You start in the middle of the cave and the boss is somewhere further in. While the boss is the only enemy on a floor, the bar at the bottom shows its HP instead of the enemy count. Kill it and the stairs appear as usual, along with a [light hook](#light-hook) up to your base.

The [Boss Madness](#wishing-well) wish makes boss caves 4 screens big, with more bosses, and brings bosses to normal floors too.

![The Cow winding up its stomp](docs/boss.png)

### The Cow

| HP | Attack | XP | Coins |
|---|---|---|---|
| 60 on depth 5, +8 per depth | 4 on depth 5, +1 per depth | 10 × depth | Always drops 5 |

It also waits in an arena in some regions of the [overworld](#overworld).

Its thick hide stops most arrows: the **Bow and Starlight only do 20% damage** to it (at least 1 per shot). Bring a melee weapon, or be ready to walk up and hit it.

The Cow hits you up close like any enemy, but it only walks toward you every other turn, so it's easy to get away from. Every few turns, when it can see you within 8 tiles, it winds up one of three **big attacks** instead. It marks the tiles the attack will hit first, and does nothing else while it winds up:

| Attack | Warning | What happens | Damage |
|---|---|---|---|
| **Line blast** | The row or column you're standing in turns **red**, and a "!" shows over the Cow | Next turn the red tiles explode. It always picks a line you can step out of | 1.5× its attack |
| **Charge** | An **orange** path from the Cow to where you're heading: one more step the way you just moved, or where you stand if you didn't move | Next turn it dashes along the path. If you're still on it, it stops in front of you and rams you | 2× its attack |
| **Stomp** | The **5×5** area around it turns **red**, with a countdown (3, 2, 1) over the Cow. Only when you're within 2 tiles | It stands still for 3 turns, then the whole area explodes | 2.5× its attack |

After a big attack lands, it fights normally for 2 turns before it can start the next one. Stone Skin blocks the big attacks too.

**Tips:** the charge aims one step ahead of you, so if you keep walking the same way you run straight into it. Step sideways or stand still. The stomp gives you a couple of free hits before you have to get 3 tiles away.

---

## Big floors

From depth 2, every floor has a 30% chance to be a **big floor**: 60 × 36 tiles, 4 times the size of a normal floor (one screen). The base is never big, and boss floors are only big with the [Boss Madness](#wishing-well) wish. When you arrive, the log says so, and the bar at the bottom says "(big floor)" after the depth.

![A big floor right after it was cleared, with the stairs and the shopkeeper on the minimap](docs/big-floor.png)

- **The map follows you.** You stay in the middle of the screen and the map scrolls as you move. At the edge of the map it stops scrolling.
- **More rooms and more enemies.** A big floor has about 4 times the rooms, and **twice the enemies**: 3 + 2 × depth, times 2, up to 40. More enemies also means more XP and coins.
- **Minimap.** The box in the top-right corner shows the floor you've explored and where you are (white). It fades while you walk behind it.
- **Finding the way out.** When you clear a big floor, the stairs (yellow) are marked on the minimap right away, and so are the shopkeeper (purple), the wishing well (blue) and the light hook (green) if they show up. You don't have to search the whole floor for them.

---

## Coins and the shop

**Coins.** When an enemy dies it may drop a coin on its tile. Tougher enemies drop them more often (see the *Coin drop* column above), and the Scavenger card adds 10% per copy. Walk over a coin to pick it up. Coins still on the floor when you take the stairs are left behind, and **when you die you lose all your coins**. With the **Coin Magnet** passive, coins fly straight to your counter instead. Spend them on cards at the shopkeeper, or on seeds at the [farmer](#the-farmer) when he visits your base.

**The shopkeeper ($).** From depth 2, when you clear a floor a shopkeeper sometimes appears along with the stairs: 40% of the time, and never 3 floors in a row without one. The shopkeeper always stands in an open spot, so they never block a corridor, and they can't be hurt.

Walk into the shopkeeper to open the shop. It has 3 cards for sale, picked the same way as level-up cards. Buy one with **1-3** or a click, and leave with **Esc**. Browsing doesn't use a turn, and you can come back as long as you're on that floor.

Don't like the cards? Press **R** or click **Reroll** to swap all 3 for new ones, for **5 coins** each time. Sold cards get replaced too. With the **Lucky Coin** card, the next reroll is sometimes free, and the button says so.

| Rarity | Price |
|---|---|
| Common | 3 coins |
| Rare | 5 coins |
| Epic | 8 coins |
| Legendary | 12 coins |

---

## Wishing well

![The wishing well's 4 wishes: Challenge, Boss Madness, Loud Steps and Bad Omen](docs/wishing-well.png)

From depth 2, when you clear a floor a **wishing well** sometimes appears along with the stairs: 25% of the time. Like the shopkeeper, it stands in an open spot and can't be hurt. Walk into it to see the wishes. Looking doesn't use a turn, and neither does making a wish. Each well grants **one wish** and then runs dry. You can walk away with **Esc** and come back while you're on that floor.

A wish makes the **rest of the run harder**, from the next floor on. In return, **every wish makes kills give 25% more XP** (2 wishes: +50%, and so on). Wishes **stack**: you can make the same wish again at the next well, and its effect adds up. They last until you die. The bar at the bottom lists the wishes you've made.

**Bad Omen** is the odd one out: it makes [raids](#heat) on your base harder instead, and they pay more. It gives no XP, and like every wish it only lasts for the run.

| Wish | What each one does |
|---|---|
| **Challenge** | Every enemy gets **+25% HP and attack** (2 wishes: +50%, and so on) |
| **Boss Madness** | Bosses can show up on **normal floors**, along with the other enemies: a 25% chance per wish, so with 4 wishes there's one on every floor. **Boss caves are big** (4 screens, like [big floors](#big-floors)) and get **1 more boss** per wish. Bosses get **+25% HP and attack**, on top of Challenge |
| **Loud Steps** | Enemies notice you from **7 tiles further away**: 14 tiles after one wish (twice as far), 21 after two, and so on. Bosses too |
| **Bad Omen** | Raids get **1 more point of [heat](#heat)**: 1 more wave, 1 more raider in every wave, **+25% HP and attack** for raiders, a **raid boss** in each wave after the 3rd, and **25% more coins and materials**. It adds up with the raids you've already called this run. No XP |

---

## Light hook

![A cleared floor with a light hook next to you, the stairs and the shopkeeper](docs/light-hook.png)

From depth 2, when you clear a floor a **light hook** sometimes appears: 20% of the time, and **always when you clear a boss floor**. It hangs in an open spot, away from the stairs, the shopkeeper and the well.

**Step on it** to be pulled up to [your base](#your-base) in the middle of a run. You keep everything: your HP, level, cards, weapon, skills, coins and wishes. The [materials](#materials) you carry come home with you, and they're yours to build with now, and so does the [food](#eating) you haven't eaten. Coins and materials still lying on the floor are left behind, like with the stairs. Poison wears off at home.

In the base you can chop trees and build as usual, harvest what's ripe, burn cards you don't want at the [campfire](#campfire) for wood, and the bar at the bottom shows where the portal goes. When you're ready, **walk into the portal** to go back down to the **next depth**, as if you'd taken the stairs. You heal 30% of your max HP on the way down, like on the stairs.

---

## Cards

Each level-up offers 3 different cards. How often a card shows up depends on its rarity:

| Rarity | Colour | Chance weight (each card) | Cards | Share of the cards offered |
|---|---|---|---|---|
| Common | Grey | 26 | 16 | about 51% |
| Rare | Blue | 23 | 13 | about 37% |
| Epic | Purple | 10 | 8 | about 9% |
| Legendary | Yellow | 3 | 6 | about 2% |

When you add cards, change the weights in `RARITY_WEIGHTS` (in `scripts/cards.gd`) if you want each rarity to keep its share.

There are three kinds of card: **weapons**, **skills** and **passives**. Once you hold a weapon, a level-up never offers 3 weapons at once, so you're never forced to swap. With your fists, any mix can come up.

![Level-up cards](docs/level-up.png)

---

## Weapons

You hold **one weapon at a time**. Picking a new one replaces the old one. Without a weapon you fight with your fists.

Melee weapons and fists hit for **2× your attack**, and the percentages below are of that hit (a Dagger strike is 60% of 2× = 1.2× your attack). Ranged weapons shoot for the percentage of your attack shown (Starlight's arrows do 100%).

| Weapon | Rarity | Effect |
|---|---|---|
| Dagger | Common | Strike twice, each for 60% damage |
| Sword | Rare | +2 attack |
| Spear | Rare | +1 attack. Reaches 2 tiles and pierces to the enemy behind |
| Bow | Rare | **Ranged.** Each step, shoots the nearest enemy within 5 tiles for 75% damage |
| Trident | Epic | +2 attack. Also hits the enemies on both sides of your target |
| Mythril Blade | Epic | +4 attack and +20% crit chance |
| Starlight | Epic | **Ranged.** +2 attack. Each step, shoots the 2 nearest enemies within 5 tiles |
| Dragon Slayer | Legendary | +6 attack. Double damage to enemies with 15 or more max HP |
| Excalibur | Legendary | +5 attack. Every attack also hits all enemies around you |

**How ranged weapons work:** every time you **move or wait**, the weapon fires by itself at the closest enemy you can see within 5 tiles (walls block shots). A **yellow box** marks that target. **Left-click** another enemy in range to aim at it instead, and the box turns **red**. You can still walk into enemies for a melee hit, but with a bow that's only 1× your attack.

---

## Skills

Skills go in your skill bar (up to **3**) and are used with keys **1-3**. Using one takes a turn, then it goes on cooldown (shown in the HUD). Picking the same skill card again lowers its cooldown by 1 and makes it ready right away.

| Skill | Rarity | Cooldown | Effect |
|---|---|---|---|
| Fireball | Common | 4 | Blasts the nearest enemy within 6 tiles for attack + 3 |
| Whirlwind | Rare | 5 | Hits every enemy around you (8 directions) |
| Mend | Rare | 10 | Restores 40% of max HP |
| Stone Skin | Rare | 9 | Blocks all damage for the next 2 enemy turns |
| Dash | Rare | 5 | Jumps up to 3 tiles in a straight line, over enemies but not walls, to the furthest tile you can land on. Press its key, then a direction (any other key cancels). The gold outlines show where each direction lands you. If there's nowhere to land, nothing happens and no turn passes |
| Bear Trap | Rare | 6 | Sets a trap where you stand. The first enemy to step on it is stuck for 3 turns: it can't move or attack. Bosses too. A trap you leave behind is gone on the next floor |
| Chain Lightning | Epic | 6 | Zaps the nearest enemy, then jumps to 2 more nearby |
| Break Wall | Legendary | 4 | Smashes a wall next to you into floor, making a new path. Press its key, then a direction (any other key cancels). Only the wall around the edge of the map can't break |

---

## Passives

Passives are always on. Most can be picked more than once (how many times is in brackets).

| Passive | Rarity | Effect |
|---|---|---|
| Tough Hide (no limit) | Common | +5 max HP and heal 5 |
| Sharpened Blade (no limit) | Common | +1 attack |
| Thorns (3) | Common | Enemies that hit you in melee take 1 damage |
| Keen Eye (3) | Common | +15% chance to deal double damage |
| Quick Study (3) | Common | +25% XP from kills |
| Scavenger (9) | Common | +10% chance that enemies drop a coin. With all 9, every enemy does |
| Prospector (8) | Common | +10% chance that enemies drop stone, steel or obsidian (25% without it). With all 8, every enemy does |
| Lumberjack (3) | Common | +1 wood from every tree you chop in your base |
| Antidote (1) | Common | Poison lasts half as long, rounded up: a Spider's 3 turns become 2 |
| Quick Feet (3) | Common | 5% chance to dodge a hit, boss attacks too. A dodged hit does no damage and doesn't poison you |
| Deep Breath (7) | Common | The stairs heal 10% more of your max HP (30% without it). With all 7, they heal you to full |
| Thick Skull (no limit) | Common | +3 max HP and heal to full |
| Bully (no limit) | Common | +2 damage to enemies with less HP than you have right now |
| Lucky Coin (10) | Common | 10% chance that the shop's next reroll is free. With all 10, every reroll is |
| Vampiric Fangs (3) | Rare | Heal 1 HP every time you hit |
| Second Wind (3) | Rare | Regenerate 1 HP every few turns (faster per stack), on top of the 1 HP every 10 turns everyone gets |
| Iron Skin (3) | Rare | Take 1 less damage from every hit (min 1) |
| Berserker (2) | Rare | +50% damage while below half HP |
| Executioner (1) | Rare | Double damage to enemies below 25% of their max HP |
| Bloodlust (3) | Epic | Heal 3 HP on every kill |
| Glass Cannon (2) | Epic | +3 attack, but −5 max HP |
| Coin Magnet (1) | Epic | Coins fly straight to you instead of dropping on the ground |
| Phoenix Heart (1) | Legendary | The first time you would die, revive with half your HP |
| Titan's Grip (1) | Legendary | +5 attack and +10 max HP |
| Night Vision (1) | Legendary | See the whole floor and every enemy on it. No more fog |

---

## Adding art

All art lives in [`art/`](art/README.md) and is picked up **by file name**. Drop in a PNG with the right name, open Godot once so it imports, and it shows up in the game. Anything without a file is drawn as a coloured square with a letter.

- Units: `player.png`, and enemies by lowercase name (`rat.png`, `spider.png`, `knight.png`, ...). Size 32×32.
- Tiles: `floor.png`, `wall.png`, `stairs.png`. Add `wall_4.png` and so on to change the look from that depth on.
- Cards: `card_common.png` ... `card_legendary.png` (64×100). Weapon icons: `weapon_<id>.png` (32×32).
- UI: `hud.png` (bottom bar) and `menu_panel.png` (title screen scroll).
- Coins and the shop: `coin.png` (32×32, drawn at half size on the floor) and `shopkeeper.png` (32×32).
- Light hook: `light_hook.png` (32×32, drawn on top of the floor). Until it exists, it's a glowing rope with a hook.
- Bear Trap: `bear_trap.png` (32×32, drawn on top of the floor). Until it exists, it's a ring of steel teeth.
- Wishing well: `well.png` (32×32, drawn darker once it's dry). Icons on the wish cards: `wish_challenge.png`, `wish_boss_madness.png`, `wish_loud_steps.png`, `wish_bad_omen.png` (32×32). Until they exist, the well is a ring of stones around blue water, and the wish cards have no icon.
- Bosses: `cow.png` (32×32). Until it exists, the Cow is a white square with a `C`.
- Your base: `base_floor.png`, `base_wall.png`, `tree.png`, `rock.png`, `ore.png`, `water.png`, `campfire.png`, `portal.png` and `spawn_point.png` (32×32). Until they exist, the base is drawn with plain shapes.
- Building: the materials, `wood.png`, `stone.png`, `steel.png` and `obsidian.png` (on the build bar, and at half size lying on the floor), and what you build, by kind and material: `wall_stone.png`, `gate_wood.png`, `spikes_obsidian.png`, `barricade_steel.png` and so on (32×32). A wooden wall uses `base_wall.png`. Until they exist, they're drawn with plain shapes in the material's colour. The totem is `totem.png`, and until it exists it's a carved post with wings, whose eyes glow red during a raid.
- Campfire: pictures on its three cards, `campfire_stories.png`, `campfire_burn.png` and `campfire_land.png` (32×32). Until they exist, the cards have no picture.
- Overworld: the ground, `ow_grass.png` and `ow_path.png`, the structures' walls and floors, `ruin_wall.png` and `ruin_floor.png` (ruined towers, and the crypts' floor), `crypt_wall.png`, `fence.png` and `field.png` (overgrown farms), `arena_wall.png` and `arena_floor.png`, and `tent.png`, `grave.png`, `chest.png` and `chest_open.png` (32×32). Bandit camps' walls are `base_wall.png`, and trees, rocks, ore, water and the portal use the base's art. Until they exist, they're drawn in plain colours, and tents, graves and chests with plain shapes.
- Farming: `farmer.png` and `crafting_table.png`, and what you plant, `plant_<seed>_<stage>.png` (`plant_wheat_0.png` for just planted up to `plant_wheat_3.png` for ripe, the same for `carrot` and `potato`, and `plant_sapling_0.png` to `plant_sapling_2.png`). Pictures on the cards: `seeds_<id>.png` (also on the build bar), `crop_<id>.png` and `food_<id>.png`. All 32×32. Until they exist, they're drawn with plain shapes, and the cards have no picture.

The full list is in [art/README.md](art/README.md). **Commit each `.png` together with its `.png.import` file.**

---

## For developers

Written in GDScript. The UI is built in code, so there are only two scenes.

| File | What's in it |
|---|---|
| `scenes/title.tscn`, `scripts/title.gd` | Title screen (Play, or Continue when there's a saved run / Options / Credits / Exit). Credits text is `CREDITS` |
| `scripts/options_ui.gd` | The Options screen: changing keys, save codes, and resetting the base (`RESET_WAIT` is the countdown before it works) |
| `scripts/run_save.gd` | Saving your run: the file (`SAVE_PATH`), how often (`AUTOSAVE_EVERY` turns, and `IDLE_SAVE` seconds after you stop), the save's `VERSION`, and reading it back with anything odd in it skipped |
| `scripts/save_code.gd` | Save codes: making one from the save files, and reading, checking (`SECRET`) and loading one |
| `scripts/code_box.gd` | The box in Options that a save code is shown in and pasted into. In the browser it's a text box on the web page, laid over the game, since the game can't always use the clipboard inside itch.io's page |
| `scripts/keybinds.gd` | The keys you can change (`ACTIONS`, with their defaults), and saving them |
| `scripts/scroll.gd` | The parchment scroll that the title screen and Options are drawn on |
| `scenes/main.tscn`, `scripts/main.gd` | The base (chopping trees, breaking rocks and mining ore, building, buying land and its enemies, raids, farming and the farmer), dungeon generation (rooms, big floors, and caves on boss floors), the overworld (heading out, its regions on the map, chests, travelling on, the portal home), the camera and minimap, fog of war, turn loop, combat, weapons, skills, coins, materials (drops, and carrying them home), shop, wishing well and what the wishes change, light hook, eating, HUD |
| `scripts/base.gd` | The base's starting map (`LAYOUT`, one character per tile), what a tree, rock or ore gives (`YIELDS`), the land around it (its prices are `PLOT_PRICES`, its enemies `PLOT_ENEMIES`, its rocks and ore `PLOT_ROCKS` and `PLOT_ORE`, and `make_plot()` makes it), saving what players change, and growing what they planted when they go down a floor (`grow()`) |
| `scripts/overworld.gd` | The overworld: a region's size (`SIZE`), how much tougher each one is (`REGION_STEP`), how often it has the Cow's arena (`ARENA_CHANCE`), the structures (`SITES`, drawn one character per tile, with their guards), how much of everything a region has (`SITE_COUNT`, `PACKS`, `PACK_SIZE`, `WILD_CHESTS`, `PONDS`, `FOREST`, `ROCKS`, `ORE_VEINS`), making a region (`generate()`), reading one back from a saved run (`read()`), where you arrive (`arrival()`), and what's in the chests (`chest_loot()`) |
| `scripts/builds.gd` | What you can build (`KINDS`, with what each costs), the materials (`TIERS`), how hard spikes hit (`SPIKE_DAMAGE`), how much it takes a raid to break things (`HP`, and each kind's `hp` share of it), and what enemies drop (`DROP_CHANCE`, `DROP_FROM`, `DROP_WEIGHT`, `BOSS_OBSIDIAN`) |
| `scripts/build_bar.gd` | The build bar along the bottom of the map in your base |
| `scripts/raids.gd` | Raids: the waves (`WAVES`, `FIRST_WAVE`, `WAVE_GROWTH`), the break between them (`BREAK`), where raiders come in (`ring()`, `SPAWN_DIST`), what beating a wave gives (`reward()`, `COINS`, `MATERIALS`), how raiders weigh breaking a wall against walking round it (`WALL_STEPS`), what heat does (`heat()`, `HEAT_WAVES`, `HEAT_RAIDERS`, `HEAT_STRENGTH`, `HEAT_REWARD`), and the bosses that join raids (`BOSSES`, `BOSS_MIN_DEPTH`) |
| `scripts/unit.gd` | Shared grid unit: HP, drawing, damage, movement |
| `scripts/player.gd` | XP, levels and the stats cards change |
| `scripts/enemy.gd` | Enemy types (`KINDS`), depth scaling, the tougher mix deeper down (`random_kind`) and elites |
| `scripts/cow.gd` | The Cow boss: its stats, its three big attacks and when it uses them |
| `scripts/cards.gd` | Every card (`POOL`), offer rules and effects, the numbers for the passives that count copies (`SCAVENGER`, `PROSPECTOR`, `LUMBERJACK`, `QUICK_FEET`, `DEEP_BREATH`, `THICK_SKULL`, `BULLY`, `LUCKY_COIN`, `EXECUTIONER_BELOW`), and undoing a card when it's burned (`remove()`) |
| `scripts/level_up_ui.gd` | The 3-card pick screen |
| `scripts/shop_ui.gd` | The shop screen. Prices are in `PRICES`, the reroll cost in `REROLL_PRICE` |
| `scripts/wishes.gd` | The wishes at the wishing well (`POOL`) and their numbers: the XP per wish (`REWARD`), the extra HP and attack (`STRENGTH`) and the boss chance on normal floors (`BOSS_CHANCE`). Bad Omen's numbers are heat, in `scripts/raids.gd` |
| `scripts/well_ui.gd` | The wishing well screen |
| `scripts/campfire_ui.gd` | The campfire screen: Stories, burning cards (the wood for each rarity is `BURN_WOOD`) and base upgrades (the map of your land, and buying more) |
| `scripts/stats.gd` | Your stats over every run (`START` lists them), and saving them |
| `scripts/farm.gd` | Farming's numbers: the seeds and their prices (`SEEDS`), the crops and what the farmer pays for them (`CROPS`), the food, what it takes and what it heals (`FOODS`), the floors until ripe (`GROW`), the harvest (`HARVEST`), the wait between meals (`EAT_COOLDOWN`), the farmer (`FARMER_CHANCE`, `FARMER_NEAR`, `FARMER_GIFT`), and which food E eats (`pick_food()`) |
| `scripts/crafting_ui.gd` | The crafting table screen |
| `scripts/farmer_ui.gd` | The farmer's screen |
| `tools/sim.gd` | Headless bot that plays random turns (smoke test) |
| `tools/feature_test.gd` | Checks the base (layout, chopping trees, building, saving, the portal), the coin, shop, Night Vision, Break Wall, enemy cap, elite and boss rules (each of the Cow's attacks), double melee damage, natural healing, arrows against the Cow, big floors (size, rooms, enemies, the camera and minimap), the wishing well with each of its wishes, the light hook up to your base and back, changing keys, Options (its keys and the base reset), save codes (making and reading one, changed or cut-off codes, loading one, the Save code box), the title menu (and Continue), the campfire (counting and saving stats, Stories, burning cards), that burning any card undoes it, buying land (prices, where you can buy, the map and minimap, the land's enemies following you and going back to their land, saving and killing them, building on it, its rocks and ore), building (every kind and material, what it costs and gives back, gates, spikes, barricades and arrows, campfires, soil, moving the spawn point and the portal, saving), materials (drops, carrying them home, losing them when you die), raids (the totem, where raiders come in, each wave and its reward, breaking walls and gates or walking round them, the campfire and portal during a raid, saving what broke, dying in one), heat (Bad Omen, raids called this run adding up, more waves, raiders and pay, the Cow in the extra waves breaking through a gate), the newer cards (Scavenger, Prospector, Lumberjack, Antidote, Quick Feet, Deep Breath, Thick Skull, Bully, Lucky Coin, Executioner, Dash and Bear Trap), farming (planting and digging up, growing a stage a floor, saplings into trees, harvesting, the crafting table and cooking, eating and the wait, taking food down and losing it when you die there, the farmer, his gift, buying and selling, saving), saving your run (the floor and what you've seen of it, the enemies, the Cow halfway through an attack, the shop and the well, a big floor, your base, a raid, when it's saved, dying, broken save files), the overworld (regions made from every side, with their structures, chests, guards, packs, paths and the way home, nothing cut off, where you arrive, what's in each chest, heading out from your land, chopping and opening chests out there, the ruined tower's card, travelling on, Night Vision, the Cow's arena and its portal, the portal home, saving and carrying on out there, dying there), then applies every card and fires every skill on a depth-3 floor |

**Changing the base:** edit `LAYOUT` in `scripts/base.gd`. The key is at the top of the file. `LAYOUT` is the middle of the land, and the land around it is made at random when it's bought (`make_plot()`). Only what players change is saved (what they built or took down, the trees, rocks and ore they cleared, the water they filled in, where they moved the spawn point and the portal, their wood and materials, what they planted, their seeds, crops and food, and the land they bought with the enemies still on it), so edits to `LAYOUT` reach everyone's base. To start your own base over, use **Reset base progress** in Options.
**Building:** what you can build is `KINDS` in `scripts/builds.gd`, in the order the build bar shows them, and tiered kinds come in each material in `TIERS`. What building one does is in `_build()` and `_place()` in `scripts/main.gd`, what enemies can't walk through and what arrows can't fly past in `_blocks_enemies()` and `_see_through()`, and how it's drawn until its art exists in `_draw_built()`. What enemies drop is `roll_drop()` in `scripts/builds.gd`.
**Raids:** the numbers are at the top of `scripts/raids.gd`, and how much it takes to break things is `HP` in `scripts/builds.gd`. The raid itself is in the Raids part of `scripts/main.gd`: `_use_totem()` and `_start_raid()` start it, `_spawn_wave()` brings in a wave, `_raider_act()` is a raider's turn (raiders find their way with their own pathfinding, `_raid_astar`, where a wall costs extra steps for the HP it has left, `_raid_cost()`), `_hit_wall()` breaks things, and `_wave_beaten()`, `_raid_tick()` and `_end_raid()` run the waves. A raid's heat is set when it starts (`raid_heat`, from `_next_heat()`: the Bad Omen wishes and `raids_called`), and `_heat_up()` makes raiders tougher. A raid that's on is saved with your run, and `_resume_raid()` brings it back.
**Farming:** the numbers are at the top of `scripts/farm.gd`. Planting, harvesting and eating are in the Farming part of `scripts/main.gd` (`_plant()`, `_dig_up()`, `_harvest()`, `_eat()`), and so is the farmer (`_farmer_spot()` picks where he stands). What you planted grows in `grow()` in `scripts/base.gd` every time you go down a floor, and `_build_base()` in `main.gd` turns a grown sapling into a tree and brings the farmer. To add a crop, add its seed to `SEEDS` and the crop to `CROPS`, and a food made from it to `FOODS` (with its card frame in `FRAMES` in `scripts/crafting_ui.gd`). Until its art exists, draw it ripe in `_draw_ripe()` in `main.gd`.
**Overworld:** the numbers and the structures are at the top of `scripts/overworld.gd`. To add a structure, draw it in `SITES` (the key is above it) with the enemies that guard it, add it to `KINDS`, and say what's in its chest in `chest_loot()`. A new kind of ground, wall or thing standing on the ground needs a character in `GROUND`, `WALLS` or `PROPS`, and a colour in `COLORS`. In `scripts/main.gd`, the Overworld part has `_walk_off()` (heading out, and travelling on), `_new_region()` (the region and its enemies, and how strong they are), `_open_chest()`, `_open_arena_portal()` and `_portal_home()`. A region is saved with your run as rows of characters (`OVERWORLD_VARS` and `_region_rows()`), and `_load_region()` puts it back.
**Keys:** the actions you can change, with their default keys, are `ACTIONS` in `scripts/keybinds.gd`. Each player's keys are saved in `dungeons_to_the_bottom_keys.json` in Godot's user data folder (in Godot: **Project → Open User Data Folder**). To add an action, add it to `ACTIONS` and handle it in `_unhandled_input()` in `scripts/main.gd`.
**Adding an enemy:** add a line to `KINDS` in `scripts/enemy.gd`. The optional keys are `actions`, `range`, `slow` and `poison`.
**Big floors:** `BIG_FLOOR_SIZE`, `BIG_FLOOR_CHANCE`, `BIG_FLOOR_FIRST_DEPTH` and `BIG_FLOOR_ENEMIES` at the top of `scripts/main.gd` set how big they are, how often they come, from which depth, and how many more enemies they have.
**Wishing well:** `WELL_CHANCE` and `WELL_FIRST_DEPTH` at the top of `scripts/main.gd` set how often a well appears and from which depth. What each wish does is in `_empower()`, `aggro_range()`, `_madness_bosses()`, `_new_floor()` and `_next_heat()` in `scripts/main.gd`, and the numbers are in `scripts/wishes.gd`.
**Light hook:** `HOOK_CHANCE` and `HOOK_FIRST_DEPTH` at the top of `scripts/main.gd` set how often a light hook appears and from which depth (a cleared boss floor always gets one). `_hook_up()` takes you up to the base, and `return_depth` is the depth the portal takes you back down to.
**Adding a boss:** make a script that extends `scripts/enemy.gd`, like `scripts/cow.gd`, with a `boss_turn(game)` function. `main.gd` calls it instead of the normal enemy turn. Tiles you put in its `danger` list are marked on the map (`danger_color`). Spawn it in `_spawn_boss()` in `main.gd`. To have it join raids too, add it to `BOSSES` in `scripts/raids.gd`. It needs a `setup_boss(depth)` function, and when it's a `raider`, its `boss_turn()` should walk with `game._raid_step(self)`, so it comes for you through your walls (see `scripts/cow.gd`).
**Adding a card:** add an entry to `POOL` in `scripts/cards.gd`. Passives go in `apply()`, and what undoes them (for burning) in `remove()`. A passive can also just be counted where it matters, with `player.stacks("its_id")`: then burning it needs nothing in `remove()`. Skills go in `_use_skill()` in `main.gd`, and weapons use keys like `atk`, `crit`, `reach`, `ranged`.
**Saving:** your run is saved in `dungeons_to_the_bottom_run.json` in Godot's user data folder. `_save_run()` and `_resume()`, in the Saving part of `scripts/main.gd`, save it and put it back. What's saved of the game is listed in `RUN_VARS`, `GROUND_VARS`, `FLOOR_VARS`, `OVERWORLD_VARS` and `RAID_VARS` there, so **a new variable that should last through a save needs adding to one of them**. The player and the enemies save every variable their scripts have, so a new one there is saved without a change. If a change means older saves can't be read any more, raise `VERSION` in `scripts/run_save.gd`, and older runs are dropped instead. A save code (`scripts/save_code.gd`) is the four save files packed, compressed and signed with `SECRET`, so changing `SECRET` stops older codes from loading. `SECRET` is in this public repo, so the signature stops casual edits, not someone who reads the code.
**Stats:** each player's stats are saved in `dungeons_to_the_bottom_stats.json` in Godot's user data folder. To add one, add it to `START` in `scripts/stats.gd`, count it in `scripts/main.gd`, and show it in `_fill_stories()` in `scripts/campfire_ui.gd`.

Run the tests from the project folder:

```
godot --headless --script res://tools/sim.gd
godot --headless --script res://tools/feature_test.gd
```

The original plan is in [PLAN.md](PLAN.md).

---

## Credits

- **Programmer & Game:** Rihards Strazds
- **Art & Game:** Svjatoslavs Boronins
