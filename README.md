# Lantern Piazza

A small, readable Godot 4 starter for a third-person action RPG. You get a character who can move, look, fight, cast one spell, and change a courtyard. The courtyard is dressed as a renaissance piazza: plaster, columns, a fountain, a door, and mana-crystal street lamps. Streets open west, east, and south into a Masons' yard, a canal walk, and a shadowed back square. Wide stone gates then open the walls onto rolling country and a redwood woodland north of the canal.

It is a foundation, not a finished game. The longer vision — guilds, jobs, enchantments, alchemy, a city that remembers you — is sketched in [GAME_DESIGN.md](GAME_DESIGN.md). The first gig is already in the square: a cracked mana conduit, three faction contacts, and a choice the piazza keeps.

![The piazza, with the ranger and the clay homunculus](docs/screenshot.png)

![The Masons' yard, with the kiln warden](docs/masons_yard.png)

![The canal walk, bridge, and aqueduct caster](docs/canal_walk.png)

![The back square and its skirmisher pair](docs/back_square.png)

![Serla Vetch offers the gig](docs/dialogue.png)

![The conduit braced for the Masons: warm gold in the stone](docs/conduit_stabilized.png)

![The north-east gate opening into the redwoods](docs/city_gate_redwoods.png)

![Amberpine Lodge on the woodland trail](docs/amberpine_lodge.png)

![The Heartwood Shrine clearing](docs/heartwood_shrine.png)

![High Ridge overlook across the canopy toward Lantern](docs/high_ridge.png)

The figures, buildings, and ground are freely licensed models and textures. Names, authors, source pages, and licenses are in [CREDITS.md](CREDITS.md). The look is a stylized handcrafted RPG: KayKit characters, Kenney town, nature, castle, and survival kits, Quaternius village and understory props, ambientCG PBR surfaces, sculpted redwoods, and a Poly Haven sky.

## Open and run

Use **Godot 4.7.2 stable** (any 4.7.x release is fine). The project targets the Forward+ renderer. 4.8 is only a release candidate as of December 2026; open this in 4.7 first.

1. Install Godot 4.7 from [godotengine.org](https://godotengine.org/download).
2. In the project manager, choose **Import**, then select this folder's `project.godot`.
3. Press **F5** (or the Play button). The main scene is `scenes/levels/test_level.tscn`.

If the window is black, your GPU may not support Vulkan. In **Project > Project Settings > Rendering > Renderer**, switch **Rendering Method** from Forward+ to Mobile or GL Compatibility, then play again.

The mouse is captured when the game starts. Press **Esc** to free it. Click the game view to capture it again.

### Command line

From this folder, with the Godot binary on your `PATH`:

```bash
godot --path .
```

A headless check of movement, combat, mana, factions, dialogue, gig endings, interaction, the district, alchemy, enchanting, the kiln tithe, the woodland claim, and death respawn:

```bash
godot --headless --path . --scene res://tests/smoke_test.tscn
```

It prints `SMOKE_OK` and exits 0 when the checks pass. That scene is not part of the game.

## Controls

| Action | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Move | WASD or arrow keys | Left stick |
| Look | Mouse | Right stick |
| Sprint | Shift | Left shoulder |
| Jump | Space | A (bottom face) |
| Air dodge | Alt (in the air) | Left stick click |
| Melee | Left click | X / right trigger |
| Mana bolt / throw | Right click | B / left trigger |
| Block | Q or middle mouse | Right shoulder |
| Aim zoom | V or mouse back button (hold) | |
| Swap shoulder | C | Right stick click |
| Imbuements | 1 2 3, or the scroll wheel | D-pad left / right |
| Recall the sword | R | D-pad down |
| Interact / talk | E | Y |
| Dialogue choices | 1 2 3 4, or click the line. E or Enter confirms the highlighted line | D-pad up / down, A confirms |
| Leave a conversation | Esc | B |
| Journal (gigs and standings) | J or F1 | Back |
| Speed readout | F3 | |
| Use flask | F | |
| Cycle flasks | Tab or 4 | |
| Alchemy bench (once discovered) | K | |
| Runeforge (once discovered) | G | |
| Free the cursor | Esc | |

The camera sits on the right shoulder and pivots there. **C** swaps shoulders. Hold **V** to tighten the aim. The crosshair stays at the center of the screen. Bolts, the thrown sword, and the fire crescent are aimed by a ray from the camera, then fly from the muzzle toward that point.

On the ground, movement is an ordinary run. In the air, turning the camera while you hold a strafe key builds speed (a Source-style bhop). Jump on the landing frame, hold jump, or press jump a moment early or late (buffer and coyote time), and that speed is kept. Alt in the air is a downward dodge with a short invulnerability window; hitting the ground with it becomes a short slide. Speed kicks the camera FOV, and landings and slides throw dust. Walk speed, friction, air acceleration, the soft speed cap, dodge, and slide are exports on the **Player** root. Look, shoulder offset, and aim zoom are exports on **CameraRig**.

**1 / 2 / 3** pick Recall, Flame, and Abjuration. The active name is under the mana bar. Recall's right click throws the sword (and recalls it if it is already out); **R** calls it back along a path that cuts. With the sword gone, the swing is a weak punch. Flame's slash spends mana and throws a burning crescent. Hold block on Abjuration for a pearlescent hex dome that drinks mana and shatters when the pool is empty. On the other imbuements, block is a short parry and then a guard. Spell numbers live on `assets/data/spells/mana_bolt.tres`. Imbuement numbers live on `assets/data/imbuements/`.

Mana regenerates on its own. The HUD ignores the mouse on purpose: the layout spacer fills the middle of the window, and a control there would swallow the captured cursor's clicks before they reached combat. The dialogue panel, the journal, the alchemy bench, and the Runeforge do the same whenever they are closed. Opening any of them frees the cursor and pauses movement, look, and combat. Closing it captures the cursor again, and left click is a swing.

## What to try

Walk toward the fountain. The clay figure with a violet core is a homunculus of the Guild of the Veil. It idles until you are close, then chases and swings. Three melee hits or a mix of swings and mana bolts drops it. Press **F1** afterward: the Veil's standing falls, and the City Watch (their rival) ticks up. The Masons' Guild stays neutral.

The wooden door in the plaster wall opens with **E**. The two crystal lamps can be drained for mana or relit for a mana cost. The left side of the square has a ramp up to a small loggia.

Leave the piazza through the west, east, or south openings. The fights stay in those pockets: each new enemy has an aggro range and a home leash, so a chase does not spill into the dialogue square.

The outer walls now have wide stone gates. Walk north from the canal, or out any gate, onto dirt trails, timber bridges, and the redwood woodland. A compass at the top of the screen names nearby landmarks. Amberpine Lodge, the Old Sawmill, the Heartwood Shrine, and High Ridge sit on those trails. Lodge and road stay quiet; golems, stalkers, and bramble casters keep to the clearings.

- **West, Masons' yard.** A raised dock, crates, a kiln warden, and the Runeforge. The warden is slow, armored, and winds up a wide swing. Slide under it or burn it with Flame. A teal alchemist on the dock throws bolts you can catch on the Abjuration dome.
- **East, canal walk.** Water, a bridge, canal moss, and an aqueduct lane for a bhop. The alchemist on the aqueduct telegraphs with a growing charge orb, then fires. Close with Recall or a hop, or block the bolt.
- **South, underpass and back square.** A colonnade, crates, veil nectar, and a pair of small red skirmishers. They circle and take turns jabbing.

The piazza also keeps an **Alchemist's Bench** by the stall. Press **E**, pick any two reagents, and brew. Every pair makes a useful flask. **F** drinks or throws the active flask; **Tab** or **4** cycles the belt. Fallen enemies drop glowing reagents; harvest nodes around the district do the same.

The Runeforge in the yard binds a sword rune and a cloak rune. Those change how Recall, Flame, Abjuration, melee, or the air-dodge actually plays, and the sword takes the rune's color.

### The Cracked Conduit

West of the fountain, a cracked mana-crystal conduit is shaking the paving and feeding the homunculus. Three people already have a stake in it.

- **Serla Vetch**, conduit keeper for the Masons' Guild, stands just west of the crack. Sandstone clothes, no sword. She offers the gig and wants the stone braced.
- **Ivo Quill**, informant for the Guild of the Veil, is the hooded figure on the east side of the square. He wants the crack siphoned.
- **Captain Renn** of the City Watch stands toward the south edge, blue-grey and armed. He wants the conduit sealed.

Walk up and press **E**. The line at the bottom of the screen is the conversation. Numbered replies can be clicked, or chosen with **1–4**. **E**, Enter, or gamepad **A** confirms the highlighted line. The D-pad moves that highlight. **Esc** or **B** leaves without picking. While the panel is up you cannot walk or swing.

Taking Vetch's job puts **The Cracked Conduit** under the health bars. You can finish it in her conversation, in Quill's, in Renn's, or by using the conduit itself. The square keeps whichever ending you pick:

| Ending | What the square does | Standings, from neutral |
| --- | --- | --- |
| Brace it for the Masons | Warm gold, steady. The cracks close and a gold ring sits in the paving. | Masons +16, Watch +6, Veil −6 |
| Siphon it for the Veil | Violet and flickering. The stone stays split. | Veil +16, Watch −12, Masons −8 |
| Seal it for the Watch | Cool blue-white, capped, and quiet. | Watch +16, Masons +8, Veil −12 |

**J** or **F1** opens the journal: the gig, how it ended, standing tiers (Hostile / Neutral / Trusted / Allied), and any perk those tiers unlock. Talk to all three again. Their answer depends on the ending and on whether your standing with them is warm or hostile. A line that requires the guild to already trust you stays hidden until it does.

A first-gig win (+16) is enough to reach Trusted:
- **Masons:** cheaper Runeforge costs.
- **Veil:** extra flask charge and stronger draughts.
- **Watch:** faster health and mana recovery in the piazza, plus a bonus if a Watch job is turned in to them.

### The Kiln Tithe

After the conduit is settled, the cold kiln in the Masons' yard offers a second gig. Search the canal lockbox and the back-square stash, then return to the kiln and choose:

| Ending | What the district does | Standings |
| --- | --- | --- |
| Restore it to the Masons | The yard kiln burns warm gold again. | Masons +, Watch +, Veil − |
| Sell the catalyst to the Veil | Violet residue on the canal lock. | Veil +, Watch −, Masons − |
| Surrender it to the Watch | A seal on the kiln and a cooler light in the back square. | Watch +, Masons +, Veil − |

The three contacts comment on whichever ending you pick, and on how the conduit was settled.

### The Heartwood Claim

North of the canal gate, Lira Thorn at Amberpine Lodge offers a third gig. Walk the sawmill, the river crossing, and the Heartwood Shrine, then return to the lodge board:

| Ending | What the woodland does | Standings |
| --- | --- | --- |
| Harvest it for the Masons | Warm gold lanterns at the lodge, and the mill runs bright. | Masons +, Watch +, Veil − |
| Bind the shrine for the Veil | Violet shrine light, and the lodge lanterns follow. | Veil +, Watch −, Masons − |
| Ward the woods for the Watch | Cool light on the standing stones. The woods stay open. | Watch +, Masons +, Veil − |

Heartwood resin and amber pine grow on the trails. They brew new flasks at the bench and bind Sylvan Stride and Heartwood Ward at the Runeforge.

Falling off the world, or losing all health, returns you to the fountain with full health and mana and resets the fights. Quest progress, faction standings, reagents, flasks, and runes stay. A fresh launch of the piazza still starts clean.

## Project structure

```
scenes/
  levels/test_level.tscn    the piazza (main scene)
  player/player.tscn         body, camera, melee, spell, interaction
  enemy/                     homunculus bruiser, alchemist caster, kiln warden, skirmisher
  npc/                       Vetch, Quill, and Renn (KayKit bodies, idle clips)
  props/                     columns, fountain, arch, door, lamp, conduit, cypress, resizable box
  combat/projectile.tscn     the mana bolt
  ui/hud.tscn                health, mana, prompt, dialogue, journal
scripts/
  player/                    movement, orbit camera, interactor
  enemy/                     fighter brain, health bars; roles share leash and death
  animation/                 KayKit clips; melee plays the swing through its animation hook
  combat/                    hitbox, hurtbox, melee timing, Spell resource, projectile
  components/                Stats (health + mana) and the hit flash
  interaction/               Interactable, Door, CrystalLamp, Npc, Conduit
  dialogue/                  node, choice, condition, and effect resources, plus the autoload
  quests/                    Quest resource and the QuestManager autoload (state and world flags)
  factions/                  Faction resource and the FactionManager autoload
  ui/                        HUD, dialogue panel, journal
  level/                     the resizable box prop and the level script
  movement/facing.gd         yaw helper (characters face along -Z)
assets/
  models/kaykit/             ranger, homunculus, sword, animation clips
  models/kenney/             fantasy town kit (walls, fountain, lamps, trees)
  textures/                  paving, plaster, wood, and the HDRI sky
  materials/                 PBR surfaces plus the flat colors still used by the bolt and crystals
  data/factions/             Veil, Masons, City Watch
  data/quests/               The Cracked Conduit
  data/dialogue/             the three contacts, the conduit, and the shared effects
  data/spells/mana_bolt.tres
tests/smoke_test.tscn        headless checks, including two gig endings
```

One scene per thing you place in the world. Components are child nodes with their own scripts, not inherited player/enemy blobs. The HUD and the homunculus find the player through the `player` group and then listen to signals. They do not keep a hard reference to the player script.

### Collision layers

Set in Project Settings and mirrored by `scripts/combat/physics_layers.gd`:

| Layer | Name | Used by |
| --- | --- | --- |
| 1 | world | paving, walls, fountain, door panel, lamp post |
| 2 | player | the player's body |
| 3 | enemy | the homunculus body |
| 4 | player_hurtbox | where enemy swings connect |
| 5 | enemy_hurtbox | where your swing and mana bolt connect |
| 6 | interactable | door, lamps, the three contacts, and the conduit (Press E) |

The camera's `SpringArm3D` only collides with the world layer, so it shortens instead of passing through a wall, and it does not get pushed by the player capsule.

## Where the ideas live

- **Camera-relative movement.** `scripts/player/player.gd` reads the yaw of `CameraRig`, not the pitched camera, so looking up does not make "forward" point at the sky. The visual mesh turns toward the move direction; the camera does not.
- **A swing is a timer plus a volume.** `MeleeAttack` enables the `Hitbox` only during the active frames. The blade tween (or an optional `AnimationPlayer` clip, via `animation_player_path`) is the visible swing. A generated arc shows in front of the fighter either way, so combat does not depend on a particular mesh.
- **Spells are data.** `Spell` is a Resource. `SpellCaster` spends mana and spawns whatever projectile scene the resource points at. A later enchantment can duplicate `mana_bolt.tres` and change the numbers.
- **Press E.** `Interactable` is an area. `Interactor` (in front of the character) picks the nearest one. `Door`, `CrystalLamp`, `Npc`, and `Conduit` override the effect. An NPC idles if a clip is available and turns to face you while the line is open.
- **Dialogue is data.** A `Dialogue` resource lists nodes. Each node has choices. A choice can require a quest state, a faction standing, or a world flag, and it can start or advance a quest, change standing, or set a flag. `DialogueManager` plays the resource. The panel is the only new control that takes the mouse, and only while it is open.
- **Gigs are data.** `Quest` resources live in `assets/data/quests/`. `QuestManager` stores active, completed, and failed, plus string world flags. The conduit reads `conduit_outcome` and changes its light. The journal (J or F1) lists gigs, outcomes, and standings.
- **Factions.** `Faction` resources describe who likes whom. `FactionManager` (autoload) stores your reputation as a number. Defeating a fighter calls `note_defeat`, which lowers that faction and nudges its rivals. A dialogue effect calls `add_reputation` the same way.

## Roadmap

The full loop is written up in [GAME_DESIGN.md](GAME_DESIGN.md). In the order that builds on what is already here:

1. **Save and load.** Stop resetting reputation, quests, and world flags in the level script. Write those, player position, lamp state, door state, and the conduit outcome to `user://`.
2. **Attributes, skills, and XP.** Extend `StatsComponent` with a level and a few skills. Melee damage, spell cost, and dialogue conditions read from it.
3. **Alchemy.** Recipes consume materials and produce items, potions, or a modified `Spell` resource.
4. **Enchantments and a homunculus companion.** An enchantment is data that adjusts a `Spell` or a stat. A companion is another scene that follows the player and uses the same `Stats` / `Hurtbox` pieces.
5. **More of the city.** Navigation regions so fighters walk around the fountain. Further districts. Mana-crystal transit between them, using the same interact prompt as the lamps.
6. **Root motion.** The ranger plays idle, run, jump, a sword slice, and a cast. The homunculus plays walk, a punch, and death. The slice and the punch go through `MeleeAttack`'s animation hook. Movement is still code, and the collision shapes are still the gameplay. Root motion can wait until that loop is worth it.

Inventory can land with alchemy (a bag of resources and equipped enchantments). Elves, masons, clerks, and cooks are people in those districts, not extra combat types.
