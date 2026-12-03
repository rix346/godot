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
| `well.png` | the wishing well, drawn on top of the floor so transparency works, and darker once you've made your wish (until it exists, a ring of stones around blue water) |
| `wish_challenge.png`, `wish_boss_madness.png`, `wish_loud_steps.png` | icons on the wish cards at the well (32x32, drawn at 2x, like the weapon icons) |
| `base_floor.png`, `base_wall.png` | ground and walls in your base (until they exist, green grass and brown walls) |
| `tree.png`, `campfire.png` | trees and the campfire in your base, drawn on top of `base_floor.png` (so transparency works) |
| `campfire_stories.png`, `campfire_burn.png`, `campfire_land.png` | pictures on the campfire's three cards: Stories, Burn cards and Base upgrades (32x32, drawn at 2x, like the weapon icons) |
| `water.png` | the pond in your base |
| `portal.png` | the portal in your base that leads down to depth 1, drawn on top of `base_floor.png` (until it exists, a purple ring) |
| `cow.png` | the Cow, the boss of every 5th depth (until it exists, a white square with a `C`). Boss caves use `floor.png`, `wall.png` and `stairs.png` (or the `_1` versions) |
| `rat.png`, `bat.png`, `goblin.png`, `archer.png`, `orc.png`, `brute.png`, `wraith.png`, `spider.png`, `knight.png` | enemies (name from `KINDS` in `scripts/enemy.gd`, lowercase) |

The HP bar is drawn over the bottom 5 pixels, so keep important detail above that.
Pixel art stays crisp: the project uses nearest-neighbour filtering.
