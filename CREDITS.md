# Credits

Every model, texture, and sky in this repository was downloaded from the creator's own page. All of them are [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), so they can be redistributed in this public repository. Nothing here is ripped, scraped, or under an unclear license.

The piazza and the streets around it keep one stylized low-poly look. KayKit characters and Kenney town pieces share that language. ambientCG textures cover the large surfaces those kits do not texture themselves (paving, interior plaster, wood crates and the door). The homunculus is the KayKit rogue with a clay shader and a violet crystal; that recolor is ours. The alchemist, kiln warden, and skirmishers reuse the same KayKit bodies with different clay colors, scale, and a few Godot-built pieces (staff, pauldrons, charge orb). No new third-party files were added for the district.

## Characters and animation

| Asset | Author | Source | License |
| --- | --- | --- | --- |
| KayKit Adventurers 2.0 (Ranger, Rogue, 1H sword) | Kay Lousberg | https://kaylousberg.itch.io/kaykit-adventurers | CC0 1.0 |
| KayKit Character Animations 1.1 (Rig Medium: general, movement, melee, ranged) | Kay Lousberg | https://kaylousberg.itch.io/kaykit-character-animations | CC0 1.0 |

Files live under `assets/models/kaykit/`. The player uses idle, walk, run, jump, a one-handed slice, and a magic shot. The homunculus and the kiln warden use idle, walk, an unarmed punch, and a death clip. The alchemist uses the ranged magic shot. The skirmishers use the same punch as the bruiser.

## Town kit

| Asset | Author | Source | License |
| --- | --- | --- | --- |
| Fantasy Town Kit 2.0 | Kenney | https://kenney.nl/assets/fantasy-town-kit | CC0 1.0 |

GLB pieces and `Textures/colormap.png` are under `assets/models/kenney/fantasy-town/`. Walls, the arched doorway, columns, the fountain, the lantern posts, trees, the stall, the cart, the bench, the roofs, the stone stairs, the watermill, banners, hedges, and rocks come from this kit. The mana crystal on each lamp is still the project's own emissive mesh, so draining a lamp stays readable.

## Materials and sky

| Asset | Author | Source | License |
| --- | --- | --- | --- |
| PavingStones151 (1K) | ambientCG | https://ambientcg.com/view?id=PavingStones151 | CC0 1.0 |
| PavingStones070 (1K) | ambientCG | https://ambientcg.com/view?id=PavingStones070 | CC0 1.0 |
| Plaster001 (1K) | ambientCG | https://ambientcg.com/view?id=Plaster001 | CC0 1.0 |
| Plaster007 (1K) | ambientCG | https://ambientcg.com/view?id=Plaster007 | CC0 1.0 |
| Planks009 (1K) | ambientCG | https://ambientcg.com/view?id=Planks009 | CC0 1.0 |
| Planks012 (1K) | ambientCG | https://ambientcg.com/view?id=Planks012 | CC0 1.0 |
| Bark014 (1K) | ambientCG | https://ambientcg.com/view?id=Bark014 | CC0 1.0 |
| Ground037 (1K) | ambientCG | https://ambientcg.com/view?id=Ground037 | CC0 1.0 |
| Ground054 (1K) | ambientCG | https://ambientcg.com/view?id=Ground054 | CC0 1.0 |
| Grass004 (1K) | ambientCG | https://ambientcg.com/view?id=Grass004 | CC0 1.0 |
| Moss001 (1K) | ambientCG | https://ambientcg.com/view?id=Moss001 | CC0 1.0 |
| Rock030 (1K) | ambientCG | https://ambientcg.com/view?id=Rock030 | CC0 1.0 |
| Wood036 (1K) | ambientCG | https://ambientcg.com/view?id=Wood036 | CC0 1.0 |
| Wood049 (1K) | ambientCG | https://ambientcg.com/view?id=Wood049 | CC0 1.0 |
| Travertine009 (1K) | ambientCG | https://ambientcg.com/view?id=Travertine009 | CC0 1.0 |
| Bricks066 (1K) | ambientCG | https://ambientcg.com/view?id=Bricks066 | CC0 1.0 |
| RoofingTiles006 (1K) | ambientCG | https://ambientcg.com/view?id=RoofingTiles006 | CC0 1.0 |
| Kloofendal 48d Partly Cloudy (Pure Sky), 2K HDR | Greg Zaal (original capture), Jarod Guest (sky edit), via Poly Haven | https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky | CC0 1.0 |

Textures are under `assets/textures/ambientcg/`. The sky is `assets/textures/polyhaven/kloofendal_48d_partly_cloudy_puresky_2k.hdr`. Water ripples and the generated needle/grass cards in `assets/textures/generated/` are original to this project.

## Nature, castle, and village kits

| Asset | Author | Source | License |
| --- | --- | --- | --- |
| Nature Kit 2.1 | Kenney | https://kenney.nl/assets/nature-kit | CC0 1.0 |
| Castle Kit 2.0 | Kenney | https://kenney.nl/assets/castle-kit | CC0 1.0 |
| Survival Kit 2.0 | Kenney | https://kenney.nl/assets/survival-kit | CC0 1.0 |
| Ultimate Nature Pack (pines, moss rocks, logs, stumps, grass, plants) | Quaternius | https://quaternius.com/packs/ultimatenature.html | CC0 1.0 |
| Medieval Village Pack (barrels, crates, market stands, sawmill, benches) | Quaternius | https://quaternius.com/packs/medievalvillage.html | CC0 1.0 |

Kenney files live under `assets/models/kenney/nature/`, `assets/models/kenney/castle/`, and `assets/models/kenney/survival/`. Quaternius files live under `assets/models/quaternius/`. The Quaternius GLBs were copied from the CC0 redistribution at https://github.com/trebeljahr/quaternius-showcase, which preserves the original packs.

## What is not a third-party model

The mana bolt, the HUD, the collision shapes, and the glowing crystals (street lamps and the homunculus core) are still made in Godot. Gameplay does not read the meshes. Capsules and the door's moving body are what the physics server uses.

The open-world terrain shader, sculpted redwood trunks and drooping boughs, river ribbons, standing stones, lodge log walls, woodland particles, and the procedural breeze, brook, and folk tones are built in Godot. Kenney Nature/Castle/Survival kits and Quaternius nature and village models dress the forest floor, bridges, gates, lodge, mill, and city yards.

## Not found under a clear license

A rigged elf with pointed ears and a full set of idle, walk, run, jump, and attack clips was not in the CC0 packs checked (KayKit, Kenney, Quaternius's public pages). The KayKit ranger is the adventurer in that role. A purpose-built animated clay homunculus was not in those packs either; the rogue is recolored and given a crystal core instead.
