# Art

Drop 32x32 PNGs here and they are picked up automatically by name.
Anything without a file is drawn as a coloured square with a letter.

| File | Used for |
|------|----------|
| `player.png` | the player |
| `floor.png`, `wall.png`, `stairs.png` | map tiles (stairs is drawn on top of the floor, so transparency works) |
| `floor_3.png`, `wall_3.png`, `stairs_3.png`, ... | map tiles from that depth on, until the next numbered one (e.g. `wall_1` + `wall_4` = one look for depths 1-3, another for 4+) |
| `card_common.png`, `card_rare.png`, `card_epic.png`, `card_legendary.png` | level-up card frames (64x100, drawn at 3x; text is drawn on top) |
| `weapon_<id>.png` (`weapon_sword.png`, `weapon_dragon_slayer.png`, ...) | weapon icons shown on weapon cards (32x32, drawn at 2x) |
| `menu_panel.png` | title screen scroll holding the Play / Options / Credits / Exit buttons, and the bigger scroll on the Options screen (64x32, stretched as a 9-patch and drawn at 5x) |
| `hud.png` | bottom HUD background (256x64, drawn as a 9-patch at 2x) |
| `coin.png` | coins: drawn at half size (16x16) on the floor, full size in the HUD and shop |
| `shopkeeper.png` | the shopkeeper who sells cards (until it exists, a purple square with a `$`) |
| `light_hook.png` | the light hook that takes you up to your base in the middle of a run, drawn on top of the floor so transparency works (until it exists, a glowing rope with a hook) |
| `bear_trap.png` | a Bear Trap you set, drawn on top of the floor so transparency works (until it exists, a ring of steel teeth) |
| `well.png` | the wishing well, drawn on top of the floor so transparency works, and darker once you've made your wish (until it exists, a ring of stones around blue water) |
| `wish_challenge.png`, `wish_boss_madness.png`, `wish_loud_steps.png`, `wish_bad_omen.png` | icons on the wish cards at the well (32x32, drawn at 2x, like the weapon icons) |
| `base_floor.png`, `base_wall.png` | ground and walls in your base (until they exist, green grass and brown walls) |
| `tree.png`, `campfire.png` | trees and campfires in your base (the first one and the ones you build), drawn on top of `base_floor.png` (so transparency works) |
| `rock.png`, `ore.png` | rocks (for stone) and ore (for steel) on land you buy, drawn on top of `base_floor.png` (until they exist, grey boulders, and darker ones with bits of steel in them for ore) |
| `campfire_stories.png`, `campfire_burn.png`, `campfire_land.png` | pictures on the campfire's three cards: Stories, Burn cards and Base upgrades (32x32, drawn at 2x, like the weapon icons) |
| `water.png` | the pond in your base |
| `portal.png` | the portal in your base that leads down to depth 1, drawn on top of `base_floor.png` (until it exists, a purple ring) |
| `spawn_point.png` | the spot in your base where you appear, drawn on top of `base_floor.png` (until it exists, a faint ring) |
| `wood.png`, `stone.png`, `steel.png`, `obsidian.png` | materials: icons on the build bar's buttons, and stone, steel and obsidian lying on the floor, drawn at half size (16x16) like coins (until they exist, the bar's buttons have no picture, and on the floor they're small gems in the material's colour) |
| `wall_stone.png`, `wall_steel.png`, `wall_obsidian.png` | walls you build (a wooden wall uses `base_wall.png`) |
| `gate_<material>.png`, `spikes_<material>.png`, `barricade_<material>.png` (`gate_wood.png`, `spikes_obsidian.png`, ...) | gates, spikes and barricades you build, in `wood`, `stone`, `steel` and `obsidian`. Like the walls you build, they're drawn on top of `base_floor.png`, so transparency works (until they exist, simple shapes in the material's colour) |
| `totem.png` | the totem you build in your base to call raids, drawn on top of `base_floor.png`, so transparency works (until it exists, a carved post with wings, whose eyes glow red during a raid) |
| `ow_grass.png`, `ow_path.png` | the ground in the overworld, and the dirt paths between its structures and through bandit camps (until they exist, plain teal-green and brown) |
| `ruin_wall.png`, `ruin_floor.png` | the walls of a ruined tower, and the floor of ruined towers and crypts |
| `crypt_wall.png` | the walls of a crypt |
| `fence.png`, `field.png` | the fence round an overgrown farm, and its field |
| `arena_wall.png`, `arena_floor.png` | the arena where the Cow waits in the overworld. A bandit camp's walls use `base_wall.png` |
| `tent.png`, `grave.png` | tents in bandit camps and graves round crypts, drawn on top of the ground, so transparency works (until they exist, a canvas tent and a grey headstone with a cross) |
| `chest.png`, `chest_open.png` | chests in the overworld, shut and opened, drawn on top of the ground, so transparency works (until they exist, a wooden box with a gold lock, dark inside once it's open) |
| `crafting_table.png` | the crafting table you build in your base, drawn on top of `base_floor.png`, so transparency works (until it exists, a workbench with a pot and a knife on it) |
| `plant_<seed>_<stage>.png` (`plant_wheat_0.png` ... `plant_wheat_3.png`, the same for `carrot` and `potato`, and `plant_sapling_0.png` ... `plant_sapling_2.png`) | what you plant in your base, by how many floors down it has grown: 0 is just planted and 3 is ripe. A sapling is a tree (`tree.png`) after stage 2. Drawn on top of `base_floor.png`, so transparency works. A missing stage uses the one before it, so `plant_wheat_0.png` on its own covers every stage of wheat (until they exist, dug-up soil with seeds in it, then sprouts, leaves and the ripe crop, and for a sapling a twig that grows a crown) |
| `farmer.png` | the farmer who sometimes visits your base, drawn on top of `base_floor.png`, so transparency works (until it exists, a man in a straw hat and blue overalls with a pitchfork) |
| `seeds_wheat.png`, `seeds_carrot.png`, `seeds_potato.png`, `seeds_sapling.png` | pictures on the farmer's seed cards (32x32, drawn at 2x, like the weapon icons), and icons on the build bar's seed buttons when Plant is picked |
| `crop_wheat.png`, `crop_carrot.png`, `crop_potato.png` | pictures on the farmer's cards for your crops |
| `food_bread.png`, `food_carrot_stick.png`, `food_hot_potato.png` | pictures on the crafting table's cards |
| `cow.png` | the Cow, the boss of every 5th depth, which also joins raids on your base (until it exists, a white square with a `C`). Boss caves use `floor.png`, `wall.png` and `stairs.png` (or the `_1` versions) |
| `rat.png`, `bat.png`, `goblin.png`, `archer.png`, `orc.png`, `brute.png`, `wraith.png`, `spider.png`, `knight.png` | enemies (name from `KINDS` in `scripts/enemy.gd`, lowercase) |

The HP bar is drawn over the bottom 5 pixels, so keep important detail above that.
Pixel art stays crisp: the project uses nearest-neighbour filtering.
