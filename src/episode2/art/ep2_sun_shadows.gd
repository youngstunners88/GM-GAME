class_name Ep2SunShadows
extends RefCounted
## The one shadow setup of every room under the open sky, so a tree's shadow is whole from far off and stays the same as he walks up.

const RANGE := 160.0                      # m the sun's shadows reach; they fade over the last fifth
const CASTER_REACH := 200.0               # m toward the sun a caster may stand: a 48 m fir under a 14 degree sun throws that far
const NEAR_ZONE := 0.14                   # share of RANGE kept at full sharpness where the sun has two zones
const WOODS_SHADE := 0.82                 # strength under the canopy, where sky light fills the shade; the open desert has 1.0


static func open_air(sun: DirectionalLight3D, reach: float = RANGE, strength: float = 1.0) -> void:
	sun.shadow_enabled = true
	sun.shadow_opacity = strength
	sun.directional_shadow_max_distance = reach
	sun.directional_shadow_pancake_size = CASTER_REACH      # shorter, and the near zone forgets every tree standing beyond it
	sun.directional_shadow_blend_splits = true              # no hard line on the ground where one zone meets the next


## The cheaper two-zone sun of the big outdoor rooms.
static func two_zones(sun: DirectionalLight3D) -> void:
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = NEAR_ZONE
