# Dungeons: To The Bottom

A turn-based dungeon crawler made in Godot. Every run starts in your base, a calm place where you can build. From there, fight your way down an endless dungeon, one floor at a time. Every time you level up, pick 1 of 3 cards (passives, skills or weapons) and build a different hero each run. Collect coins and spend them at the shopkeeper for even more cards, and face a boss every 5 floors.

![Title screen](docs/title.png)

**Contents:** [Running the game](#running-the-game) · [How to play](#how-to-play) · [Controls](#controls) · [Options](#options) · [Your base](#your-base) · [Campfire](#campfire) · [Enemies](#enemies) · [Boss floors](#boss-floors) · [Big floors](#big-floors) · [Coins and the shop](#coins-and-the-shop) · [Wishing well](#wishing-well) · [Light hook](#light-hook) · [Cards](#cards) · [Weapons](#weapons) · [Skills](#skills) · [Passives](#passives) · [Adding art](#adding-art) · [For developers](#for-developers) · [Credits](#credits)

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

The game opens on the title screen. Press **Play** to start, or **Options** to change the keys.

### Getting updates

In GitHub Desktop, press **Fetch origin**, then **Pull origin**. Close Godot before pulling. If a pull complains about an untracked `.import` file, delete that file and pull again.

To try a change before it's merged, go to **Current Branch → Pull Requests**, pick the PR and run the game.

---

## How to play

![Gameplay](docs/game.png)

- **Your base.** Every run starts in your base. Chop down trees for wood and build walls with it. Sit by the campfire to look back on your runs and to buy more land, which comes with enemies on it. Walk into the portal to go down to depth 1. See [Your base](#your-base) and [Campfire](#campfire).
- **It's turn-based.** Nothing moves until you do. After each of your actions, every enemy takes its turn.
- **Attack by walking into an enemy.** With a melee weapon or your fists, that hits for **2× your attack** (the ATK in the bar at the bottom). Holding a bow it's a plain 1× hit, since the bow does its damage by shooting.
- **Healing.** You heal **1 HP every 10 turns** on your own, and 30% of your max HP every time you take the stairs. Cards like Second Wind, Vampiric Fangs, Bloodlust and Mend heal more.
- **Clear the floor.** When every enemy on a floor is dead, the **stairs** appear. Step on them to go one depth deeper, and you **heal 30% of your max HP** on the way down. The dungeon never ends. Each depth has 2 more enemies than the last, up to 20, and after that the enemies just keep getting tougher. See [Enemies](#enemies).
- **Boss floors.** Every 5th depth (5, 10, 15, ...) is a cave with one boss in it, the Cow. See [Boss floors](#boss-floors).
- **Big floors.** From depth 2, some floors are 4 screens in size, with twice the enemies. The map follows you around, and a minimap shows where you've been. See [Big floors](#big-floors).
- **Coins and the shop.** Enemies sometimes drop coins. Spend them at the shopkeeper, who shows up on some floors. See [Coins and the shop](#coins-and-the-shop).
- **Wishing well.** From depth 2, a wishing well sometimes shows up when you clear a floor. A wish makes the rest of the run harder, and kills give more XP. See [Wishing well](#wishing-well).
- **Light hook.** From depth 2, a light hook sometimes shows up when you clear a floor, and always on a boss floor. Step on it to go up to your base in the middle of a run, then take the portal back down. See [Light hook](#light-hook).
- **Fog of war.** You see 7 tiles around you, and walls block your view. Places you've already seen stay on the map, darker.
- **Level up.** Kills give XP. Each level-up pauses the game and offers **3 cards**, and you pick one. Each level needs a bit more XP than the last.
- **Dying.** The run is over and your coins are lost. Press **R** to go back to your base and start a new run, or **Esc** to go back to the menu.

The bar at the bottom shows depth, turn, HP, attack, level, XP, enemies left, your weapon, skills, passives, your wishes (once you've made one) and the last few combat messages. In your base it shows your wood instead of the depth and turn, and the enemies left on your land, if there are any. Your coins are in its top-right corner.

You start with **20 HP** and **3 attack**.

---

## Controls

These are the default keys. You can change the keys for moving, waiting and skills in [Options](#options).

| Key | Action |
|---|---|
| Arrows / WASD | Move. Walk into an enemy to attack it |
| Space or `.` | Wait one turn |
| 1, 2, 3 | Use skill 1-3. Break Wall then asks for a direction (a move key) |
| Left mouse click on an enemy | Choose the target for a ranged weapon (doesn't use a turn) |
| Walk into a tree in your base | Chop it down for 2 wood |
| Left mouse click in your base | Build a wall on open ground for 1 wood, or take a wall down and get the wood back (doesn't use a turn) |
| 1, 2, 3 or click | Pick a card on the level-up screen, buy one in the shop, or make a wish at the well |
| Walk into the shopkeeper | Open the shop (doesn't use a turn) |
| Walk into the wishing well | See the wishes (doesn't use a turn) |
| Walk into the campfire in your base | Sit by the fire: your stats, and burning cards for wood (doesn't use a turn) |
| Step on the light hook | Go up to your base in the middle of a run |
| R | Go back to your base after dying, or reroll the shop's cards (5 coins) |
| Esc | Leave the shop or the well, cancel Break Wall, or go back to the title screen |

---

## Options

![Options](docs/options.png)

Press **Options** on the title screen.

- **Change a key.** Click a key, then press the new key for it. Each action can have two keys, and **Backspace** clears one. A key only does one thing, so if it was already in use, it moves over and the screen says where from. **Default keys** puts every key back. Your keys are saved, so they stay after you quit.
- **Keys you can't change:** Esc, R (after dying and in the shop) and 1, 2, 3 on the level-up, shop and wishing well screens.
- **Reset base progress.** Starts your base over: your walls, the trees you chopped down, your wood and the land you bought are gone, and the base is back to how it was on your first run. It asks first, and its **Yes** button only works after a 5-second countdown, so you have time to think it over. Your keys stay as they are.

---

## Your base

![Your base](docs/base.png)

Every run starts in your base, and when you die, **R** brings you back there. A [light hook](#light-hook) can also take you there in the middle of a run. It's a calm place with no fog, and the only enemies come with [land you buy](#buying-land).

- **Chop trees.** Walk into a tree to chop it down. You get **2 wood**, and the tree leaves open ground. Chopping uses a turn, like an attack. Trees don't grow back. The bar at the bottom shows your wood.
- **Build.** Click open ground to put a wall there for **1 wood**, and click a wall to take it down and get the wood back. Building doesn't use a turn. The gold outline shows where a click will build, and it turns red when you don't have the wood. You can't build on trees, water, the campfire, the portal, an enemy, where you stand, or the spot where you appear.
- **It's saved.** Your walls, the trees you've chopped down, your wood and your land (with the enemies still on it) stay after you die and after you quit the game. In the browser version on itch.io they're saved in your browser. Private windows and clearing your browsing data lose them. To start your base over, use **Reset base progress** in [Options](#options).
- **Sit by the campfire.** Walk into it to see your stats, burn cards for wood and buy more land. See [Campfire](#campfire).
- **Go down.** Walk into the portal between the four stones to start the run on depth 1, or to go back to your run after a light hook.

More is planned later, like people to meet and crafting.

---

## Campfire

![The campfire's three cards](docs/campfire.png)

Walk into the campfire in your base to sit by it. It doesn't use a turn. Pick one of its three cards with a click or **1**, **2**, **3**. **Esc** goes back, then leaves.

- **Stories.** Your stats: this run so far (your level, deepest depth, kills, turns and coins), your best run (deepest depth, highest level, most kills, most turns), all your runs together (runs, enemies killed, bosses beaten, coins found, wishes made, trees chopped and cards burned), and how your last run ended and what killed you. They're saved, so they stay after you quit. Runs from before the campfire was added aren't counted.
- **Burn cards.** Pick cards you hold and throw them into the fire for wood: **1** for a common card, **2** for a rare, **3** for an epic and **5** for a legendary. Each copy of a passive and each skill upgrade is its own card. A burned card is gone for the rest of the run, and so is what it did (healing it gave you stays). Burn your last copy of a skill to free its slot. Your cards only last for one run, so this is for when a [light hook](#light-hook) brings you home in the middle of one.
- **Base upgrades.** A map of your land, 3 × 3 screens with your base in the middle, where you buy more of it. See [Buying land](#buying-land).

![Your stats in Stories](docs/campfire-stories.png)

![Picking cards to burn](docs/campfire-burn.png)

### Buying land

![Buying land at the campfire](docs/land.png)

Your base is the middle of a 3 × 3 map of land, and **Base upgrades** at the campfire shows all of it. Each piece of land is one screen, as big as your base.

- **Buy it with wood.** Click land that's for sale, then the **Buy** button. The first piece costs **50 wood**, then **100**, **250**, **500**, **1000**, **2500**, **5000** and **10000**. You can only buy land next to land you already own, so you can always walk onto it.
- **What's on it.** Each new piece of land is different: open ground with one or two ponds, clumps of trees, and forest along the outer edge of your land. Chop trees and build on it like on the rest of your base.
- **Enemies.** New land comes with **6 enemies**, as strong as the ones on the depth that matches your level when you buy it (at level 4, the ones on depth 4). So land bought on a [light hook](#light-hook) visit in the middle of a run has tougher enemies, and from level 9 some are elites. They give XP and drop coins as usual, and dying to them ends your run like any other death.
- **They follow you.** Enemies come after you anywhere on your land, into the middle of your base too. Once killed they're gone for good. The ones still alive are saved as hurt as they are, so they're still there on your next run. When you come back to your base, any that wandered off are back inside their own land, so none are waiting where you appear.
- **A bigger map.** Once your land is more than one screen, the map follows you and a minimap in the corner shows all of it, with enemies as red dots. Land you don't own yet is dark, with its price on it.
- **It's saved** with the rest of your base. **Reset base progress** in [Options](#options) takes your land back.

![Your base with land bought to the north and west](docs/land-base.png)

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

**Coins.** When an enemy dies it may drop a coin on its tile. Tougher enemies drop them more often (see the *Coin drop* column above). Walk over a coin to pick it up. Coins still on the floor when you take the stairs are left behind, and **when you die you lose all your coins**. With the **Coin Magnet** passive, coins fly straight to your counter instead.

**The shopkeeper ($).** From depth 2, when you clear a floor a shopkeeper sometimes appears along with the stairs: 40% of the time, and never 3 floors in a row without one. The shopkeeper always stands in an open spot, so they never block a corridor, and they can't be hurt.

Walk into the shopkeeper to open the shop. It has 3 cards for sale, picked the same way as level-up cards. Buy one with **1-3** or a click, and leave with **Esc**. Browsing doesn't use a turn, and you can come back as long as you're on that floor.

Don't like the cards? Press **R** or click **Reroll** to swap all 3 for new ones, for **5 coins** each time. Sold cards get replaced too.

| Rarity | Price |
|---|---|
| Common | 3 coins |
| Rare | 5 coins |
| Epic | 8 coins |
| Legendary | 12 coins |

---

## Wishing well

![The wishing well's 3 wishes](docs/wishing-well.png)

From depth 2, when you clear a floor a **wishing well** sometimes appears along with the stairs: 25% of the time. Like the shopkeeper, it stands in an open spot and can't be hurt. Walk into it to see the wishes. Looking doesn't use a turn, and neither does making a wish. Each well grants **one wish** and then runs dry. You can walk away with **Esc** and come back while you're on that floor.

A wish makes the **rest of the run harder**, from the next floor on. In return, **every wish makes kills give 25% more XP** (2 wishes: +50%, and so on). Wishes **stack**: you can make the same wish again at the next well, and its effect adds up. They last until you die. The bar at the bottom lists the wishes you've made.

| Wish | What each one does |
|---|---|
| **Challenge** | Every enemy gets **+25% HP and attack** (2 wishes: +50%, and so on) |
| **Boss Madness** | Bosses can show up on **normal floors**, along with the other enemies: a 25% chance per wish, so with 4 wishes there's one on every floor. **Boss caves are big** (4 screens, like [big floors](#big-floors)) and get **1 more boss** per wish. Bosses get **+25% HP and attack**, on top of Challenge |
| **Loud Steps** | Enemies notice you from **7 tiles further away**: 14 tiles after one wish (twice as far), 21 after two, and so on. Bosses too |

---

## Light hook

![A cleared floor with a light hook next to you, the stairs and the shopkeeper](docs/light-hook.png)

From depth 2, when you clear a floor a **light hook** sometimes appears: 20% of the time, and **always when you clear a boss floor**. It hangs in an open spot, away from the stairs, the shopkeeper and the well.

**Step on it** to be pulled up to [your base](#your-base) in the middle of a run. You keep everything: your HP, level, cards, weapon, skills, coins and wishes. Coins still lying on the floor are left behind, like with the stairs. Poison wears off at home.

In the base you can chop trees and build as usual, burn cards you don't want at the [campfire](#campfire) for wood, and the bar at the bottom shows where the portal goes. When you're ready, **walk into the portal** to go back down to the **next depth**, as if you'd taken the stairs. You heal 30% of your max HP on the way down, like on the stairs.

---

## Cards

Each level-up offers 3 different cards. How often a card shows up depends on its rarity:

| Rarity | Colour | Chance weight |
|---|---|---|
| Common | Grey | 60 |
| Rare | Blue | 30 |
| Epic | Purple | 10 |
| Legendary | Yellow | 3 |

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
| Vampiric Fangs (3) | Rare | Heal 1 HP every time you hit |
| Second Wind (3) | Rare | Regenerate 1 HP every few turns (faster per stack), on top of the 1 HP every 10 turns everyone gets |
| Iron Skin (3) | Rare | Take 1 less damage from every hit (min 1) |
| Berserker (2) | Rare | +50% damage while below half HP |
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
- Wishing well: `well.png` (32×32, drawn darker once it's dry). Icons on the wish cards: `wish_challenge.png`, `wish_boss_madness.png`, `wish_loud_steps.png` (32×32). Until they exist, the well is a ring of stones around blue water, and the wish cards have no icon.
- Bosses: `cow.png` (32×32). Until it exists, the Cow is a white square with a `C`.
- Your base: `base_floor.png`, `base_wall.png`, `tree.png`, `water.png`, `campfire.png` and `portal.png` (32×32). Until they exist, the base is drawn with plain shapes.
- Campfire: pictures on its three cards, `campfire_stories.png`, `campfire_burn.png` and `campfire_land.png` (32×32). Until they exist, the cards have no picture.

The full list is in [art/README.md](art/README.md). **Commit each `.png` together with its `.png.import` file.**

---

## For developers

Written in GDScript. The UI is built in code, so there are only two scenes.

| File | What's in it |
|---|---|
| `scenes/title.tscn`, `scripts/title.gd` | Title screen (Play / Options / Credits / Exit). Credits text is `CREDITS` |
| `scripts/options_ui.gd` | The Options screen: changing keys, and resetting the base (`RESET_WAIT` is the countdown before it works) |
| `scripts/keybinds.gd` | The keys you can change (`ACTIONS`, with their defaults), and saving them |
| `scripts/scroll.gd` | The parchment scroll that the title screen and Options are drawn on |
| `scenes/main.tscn`, `scripts/main.gd` | The base (chopping trees, building walls, buying land and its enemies), dungeon generation (rooms, big floors, and caves on boss floors), the camera and minimap, fog of war, turn loop, combat, weapons, skills, coins, shop, wishing well and what the wishes change, light hook, HUD |
| `scripts/base.gd` | The base's starting map (`LAYOUT`, one character per tile), the wood a tree gives (`WOOD_PER_TREE`) and a wall costs (`WALL_COST`), the land around it (its prices are `PLOT_PRICES`, its enemies `PLOT_ENEMIES`, and `make_plot()` makes it), and saving what players change |
| `scripts/unit.gd` | Shared grid unit: HP, drawing, damage, movement |
| `scripts/player.gd` | XP, levels and the stats cards change |
| `scripts/enemy.gd` | Enemy types (`KINDS`), depth scaling, the tougher mix deeper down (`random_kind`) and elites |
| `scripts/cow.gd` | The Cow boss: its stats, its three big attacks and when it uses them |
| `scripts/cards.gd` | Every card (`POOL`), offer rules and effects, and undoing a card when it's burned (`remove()`) |
| `scripts/level_up_ui.gd` | The 3-card pick screen |
| `scripts/shop_ui.gd` | The shop screen. Prices are in `PRICES`, the reroll cost in `REROLL_PRICE` |
| `scripts/wishes.gd` | The wishes at the wishing well (`POOL`) and their numbers: the XP per wish (`REWARD`), the extra HP and attack (`STRENGTH`) and the boss chance on normal floors (`BOSS_CHANCE`) |
| `scripts/well_ui.gd` | The wishing well screen |
| `scripts/campfire_ui.gd` | The campfire screen: Stories, burning cards (the wood for each rarity is `BURN_WOOD`) and base upgrades (the map of your land, and buying more) |
| `scripts/stats.gd` | Your stats over every run (`START` lists them), and saving them |
| `tools/sim.gd` | Headless bot that plays random turns (smoke test) |
| `tools/feature_test.gd` | Checks the base (layout, chopping trees, building, saving, the portal), the coin, shop, Night Vision, Break Wall, enemy cap, elite and boss rules (each of the Cow's attacks), double melee damage, natural healing, arrows against the Cow, big floors (size, rooms, enemies, the camera and minimap), the wishing well with each of its wishes, the light hook up to your base and back, changing keys, Options (its keys and the base reset), the title menu, the campfire (counting and saving stats, Stories, burning cards), that burning any card undoes it, buying land (prices, where you can buy, the map and minimap, the land's enemies following you and going back to their land, saving and killing them, building on it), then applies every card and fires every skill on a depth-3 floor |

**Changing the base:** edit `LAYOUT` in `scripts/base.gd`. The key is at the top of the file. `LAYOUT` is the middle of the land, and the land around it is made at random when it's bought (`make_plot()`). Only what players change is saved (the trees they chopped down, the walls they built or took down, their wood, and the land they bought with the enemies still on it), so edits to `LAYOUT` reach everyone's base. To start your own base over, use **Reset base progress** in Options.
**Keys:** the actions you can change, with their default keys, are `ACTIONS` in `scripts/keybinds.gd`. Each player's keys are saved in `dungeons_to_the_bottom_keys.json` in Godot's user data folder (in Godot: **Project → Open User Data Folder**). To add an action, add it to `ACTIONS` and handle it in `_unhandled_input()` in `scripts/main.gd`.
**Adding an enemy:** add a line to `KINDS` in `scripts/enemy.gd`. The optional keys are `actions`, `range`, `slow` and `poison`.
**Big floors:** `BIG_FLOOR_SIZE`, `BIG_FLOOR_CHANCE`, `BIG_FLOOR_FIRST_DEPTH` and `BIG_FLOOR_ENEMIES` at the top of `scripts/main.gd` set how big they are, how often they come, from which depth, and how many more enemies they have.
**Wishing well:** `WELL_CHANCE` and `WELL_FIRST_DEPTH` at the top of `scripts/main.gd` set how often a well appears and from which depth. What each wish does is in `_empower()`, `aggro_range()`, `_madness_bosses()` and `_new_floor()` in `scripts/main.gd`, and the numbers are in `scripts/wishes.gd`.
**Light hook:** `HOOK_CHANCE` and `HOOK_FIRST_DEPTH` at the top of `scripts/main.gd` set how often a light hook appears and from which depth (a cleared boss floor always gets one). `_hook_up()` takes you up to the base, and `return_depth` is the depth the portal takes you back down to.
**Adding a boss:** make a script that extends `scripts/enemy.gd`, like `scripts/cow.gd`, with a `boss_turn(game)` function. `main.gd` calls it instead of the normal enemy turn. Tiles you put in its `danger` list are marked on the map (`danger_color`). Spawn it in `_spawn_boss()` in `main.gd`.
**Adding a card:** add an entry to `POOL` in `scripts/cards.gd`. Passives go in `apply()`, and what undoes them (for burning) in `remove()`. Skills go in `_use_skill()` in `main.gd`, and weapons use keys like `atk`, `crit`, `reach`, `ranged`.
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
