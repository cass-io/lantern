# Lantern Piazza

A small, readable Godot 4 starter for a third-person action RPG. You get a character who can move, look, fight, cast one spell, and change a courtyard. The courtyard is dressed as a renaissance piazza: plaster, columns, a fountain, a door, and mana-crystal street lamps.

It is a foundation, not a finished game. The longer vision — guilds, jobs, enchantments, alchemy, a city that remembers you — is sketched in [GAME_DESIGN.md](GAME_DESIGN.md).

![The piazza, with the ranger and the clay homunculus](docs/screenshot.png)

The figures, buildings, and ground are freely licensed models and textures. Names, authors, source pages, and licenses are in [CREDITS.md](CREDITS.md). The look is stylized and low-poly: KayKit characters, Kenney's fantasy town kit, ambientCG surfaces where a kit has no texture of its own, and a Poly Haven sky.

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

A headless check of movement, combat, mana, factions, and interaction:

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
| Interact | E | Y |
| Faction standings | F1 | Back |
| Speed readout | F3 | |
| Free the cursor | Esc | |

The camera sits on the right shoulder and pivots there. **C** swaps shoulders. Hold **V** to tighten the aim. The crosshair stays at the center of the screen. Bolts, the thrown sword, and the fire crescent are aimed by a ray from the camera, then fly from the muzzle toward that point.

On the ground, movement is an ordinary run. In the air, turning the camera while you hold a strafe key builds speed (a Source-style bhop). Jump on the landing frame, or hold jump, and that speed is kept. Alt in the air is a downward dodge; hitting the ground with it becomes a short slide. Walk speed, friction, air acceleration, the soft speed cap, dodge, and slide are exports on the **Player** root. Look, shoulder offset, and aim zoom are exports on **CameraRig**.

**1 / 2 / 3** pick Recall, Flame, and Abjuration. The active name is under the mana bar. Recall's right click throws the sword (and recalls it if it is already out); **R** calls it back along a path that cuts. With the sword gone, the swing is a weak punch. Flame's slash spends mana and throws a burning crescent. Hold block on Abjuration for a pearlescent hex dome that drinks mana and shatters when the pool is empty. On the other imbuements, block is a short parry and then a guard. Spell numbers live on `assets/data/spells/mana_bolt.tres`. Imbuement numbers live on `assets/data/imbuements/`.

Mana regenerates on its own. The HUD ignores the mouse on purpose: the layout spacer fills the middle of the window, and a control there would swallow the captured cursor's clicks before they reached combat.

## What to try

Walk toward the fountain. The clay figure with a violet core is a homunculus of the Guild of the Veil. It idles until you are close, then chases and swings. Three melee hits or a mix of swings and mana bolts drops it. Press **F1** afterward: the Veil's standing falls, and the City Watch (their rival) ticks up. The Masons' Guild stays neutral.

The wooden door in the plaster wall opens with **E**. The two crystal lamps can be drained for mana or relit for a mana cost. The left side of the square has a ramp up to a small loggia.

Falling off the world, or losing all health, reloads the piazza. Faction numbers reset on that reload on purpose: `FactionManager` is an autoload and would otherwise remember the last fight. See the comment in `scripts/level/test_level.gd`.

## Project structure

```
scenes/
  levels/test_level.tscn    the piazza (main scene)
  player/player.tscn         body, camera, melee, spell, interaction
  enemy/homunculus.tscn      the same fighter brain, different mesh and faction
  props/                     columns, fountain, arch, door, lamp, cypress, resizable box
  combat/projectile.tscn     the mana bolt
  ui/hud.tscn                health, mana, prompt, faction overlay
scripts/
  player/                    movement, orbit camera, interactor
  enemy/enemy.gd             idle / chase / attack
  animation/                 KayKit clips; melee plays the swing through its animation hook
  combat/                    hitbox, hurtbox, melee timing, Spell resource, projectile
  components/                Stats (health + mana) and the hit flash
  interaction/               Interactable, Door, CrystalLamp
  factions/                  Faction resource and the FactionManager autoload
  level/                     the resizable box prop and the level script
  movement/facing.gd         yaw helper (characters face along -Z)
assets/
  models/kaykit/             ranger, homunculus, sword, animation clips
  models/kenney/             fantasy town kit (walls, fountain, lamps, trees)
  textures/                  paving, plaster, wood, and the HDRI sky
  materials/                 PBR surfaces plus the flat colors still used by the bolt and crystals
  data/factions/             Veil, Masons, City Watch
  data/spells/mana_bolt.tres
tests/smoke_test.tscn        headless checks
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
| 6 | interactable | door and lamps (Press E) |

The camera's `SpringArm3D` only collides with the world layer, so it shortens instead of passing through a wall, and it does not get pushed by the player capsule.

## Where the ideas live

- **Camera-relative movement.** `scripts/player/player.gd` reads the yaw of `CameraRig`, not the pitched camera, so looking up does not make "forward" point at the sky. The visual mesh turns toward the move direction; the camera does not.
- **A swing is a timer plus a volume.** `MeleeAttack` enables the `Hitbox` only during the active frames. The blade tween (or an optional `AnimationPlayer` clip, via `animation_player_path`) is the visible swing. A generated arc shows in front of the fighter either way, so combat does not depend on a particular mesh.
- **Spells are data.** `Spell` is a Resource. `SpellCaster` spends mana and spawns whatever projectile scene the resource points at. A later enchantment can duplicate `mana_bolt.tres` and change the numbers.
- **Press E.** `Interactable` is an area. `Interactor` (in front of the character) picks the nearest one. `Door` and `CrystalLamp` override the effect.
- **Factions.** `Faction` resources describe who likes whom. `FactionManager` (autoload) stores your reputation as a number. Defeating a fighter calls `note_defeat`, which lowers that faction and nudges its rivals.

## Roadmap

The full loop is written up in [GAME_DESIGN.md](GAME_DESIGN.md). In the order that builds on what is already here:

1. **Save and load.** Stop resetting reputation in the level script. Write reputation, player position, lamp state, and door state to `user://`.
2. **Dialogue with consequences.** A contact in the piazza offers a job. The choice changes reputation the same way a defeat does.
3. **Guild jobs.** A job is a resource: giver faction, place, success and failure standing changes. This is the fixer/gig loop.
4. **Attributes, skills, and XP.** Extend `StatsComponent` with a level and a few skills. Melee damage and spell cost read from it.
5. **Alchemy.** Recipes consume materials and produce items, potions, or a modified `Spell` resource.
6. **Enchantments and a homunculus companion.** An enchantment is data that adjusts a `Spell` or a stat. A companion is another scene that follows the player and uses the same `Stats` / `Hurtbox` pieces.
7. **More of the city.** Navigation regions so fighters walk around the fountain. Further districts. Mana-crystal transit between them, using the same interact prompt as the lamps.
8. **Root motion.** The ranger plays idle, run, jump, a sword slice, and a cast. The homunculus plays walk, a punch, and death. The slice and the punch go through `MeleeAttack`'s animation hook. Movement is still code, and the collision shapes are still the gameplay. Root motion can wait until that loop is worth it.

Inventory can land with alchemy (a bag of resources and equipped enchantments). Elves, masons, clerks, and cooks are people in those districts, not extra combat types.
