class_name CollisionLayers
extends RefCounted
## Capas de física 2D del proyecto (F0-03).
##
## La fuente de verdad es `[layer_names]` en `project.godot`. Estas constantes
## existen para que el código no use números mágicos y para que las máscaras
## compuestas queden documentadas en un solo lugar.

# Bits de capa (coinciden con 2d_physics/layer_1..layer_7).
const WORLD := 1 << 0          # 1
const PLAYER := 1 << 1         # 2
const ENEMY := 1 << 2          # 4
const PLAYER_HITBOX := 1 << 3  # 8
const ENEMY_HITBOX := 1 << 4   # 16
const PROJECTILE := 1 << 5     # 32
const PICKUP := 1 << 6         # 64

enum Team { PLAYER, ENEMY }


static func body_layer(team: Team) -> int:
	return PLAYER if team == Team.PLAYER else ENEMY


static func hitbox_layer(team: Team) -> int:
	return PLAYER_HITBOX if team == Team.PLAYER else ENEMY_HITBOX


static func hitbox_mask(team: Team) -> int:
	return ENEMY if team == Team.PLAYER else PLAYER

# Máscaras de cuerpos.
# Jugadora y enemigos solo chocan con el escenario. El contacto de combate se
# resuelve exclusivamente mediante hitboxes; así los enemigos no pueden
# apilarse, bloquear el paso ni pararse sobre Fénix.
const PLAYER_BODY_MASK := WORLD
const ENEMY_BODY_MASK := WORLD

# Máscaras de combate.
const PLAYER_HITBOX_MASK := ENEMY
const ENEMY_HITBOX_MASK := PLAYER
const PLAYER_PROJECTILE_MASK := WORLD | ENEMY
const ENEMY_PROJECTILE_MASK := WORLD | PLAYER
const PICKUP_MASK := PLAYER
