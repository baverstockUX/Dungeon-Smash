class_name PhysicsLayers
extends RefCounted
## Named 2D physics layers from architecture section 8.4.
##
## Bit numbers are fixed once shipped. Use the mask constants with
## [code]collision_layer[/code] and [code]collision_mask[/code], never literals.
##
## Usage:
## [codeblock]
## hurtbox.collision_layer = PhysicsLayers.PLAYER_HURTBOX
## hitbox.collision_mask = PhysicsLayers.ENEMY_HURTBOX
## body.collision_mask = PhysicsLayers.WORLD_SOLID | PhysicsLayers.WORLD_ONEWAY
## [/codeblock]

const WORLD_SOLID: int = 1 << 0
const WORLD_ONEWAY: int = 1 << 1
const PLAYER_BODY: int = 1 << 2
const ENEMY_BODY: int = 1 << 3
const PLAYER_HURTBOX: int = 1 << 4
const ENEMY_HURTBOX: int = 1 << 5
const PLAYER_HITBOX: int = 1 << 6
const ENEMY_HITBOX: int = 1 << 7
const HAZARD: int = 1 << 8
const PICKUP: int = 1 << 9
const INTERACTABLE: int = 1 << 10
const CAMERA_ZONE: int = 1 << 11

## Layer numbers (1 based) for [method CollisionObject2D.set_collision_layer_value].
const BIT_WORLD_SOLID: int = 1
const BIT_WORLD_ONEWAY: int = 2
const BIT_PLAYER_BODY: int = 3
const BIT_ENEMY_BODY: int = 4
const BIT_PLAYER_HURTBOX: int = 5
const BIT_ENEMY_HURTBOX: int = 6
const BIT_PLAYER_HITBOX: int = 7
const BIT_ENEMY_HITBOX: int = 8
const BIT_HAZARD: int = 9
const BIT_PICKUP: int = 10
const BIT_INTERACTABLE: int = 11
const BIT_CAMERA_ZONE: int = 12
