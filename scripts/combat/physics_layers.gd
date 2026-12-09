class_name PhysicsLayers
extends Object
## Bitmasks for Project Settings > Layer Names > 3D Physics.
## Keep these in sync with the checkboxes on each collision shape.
##
## 1 world          static piazza (walls, fountain, door panel, lamp post)
## 2 player         the player's body
## 3 enemy          a fighter's body
## 4 player_hurt    where enemy attacks and (later) traps connect
## 5 enemy_hurt     where the player's melee and spells connect
## 6 interactable   doors, lamps, and anything else Press E can use
## 7 shield         abjuration dome (blocks hostile projectiles)

const WORLD := 1
const PLAYER := 2
const ENEMY := 4
const PLAYER_HURT := 8
const ENEMY_HURT := 16
const INTERACTABLE := 32
const SHIELD := 64
