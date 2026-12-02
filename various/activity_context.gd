extends Context
class_name ActivityContext

var activity: Activity = null

var user_stat: int = 0
var target_stat: int = 0

var user_roll: int = 0
var target_roll: int = 0

var result: int = 0
#var degree: int = 0

var affected_tiles: Array[Vector3i] = []

var projectile_instance: MovingVisualEffect = null

var shared_context: SharedContext = null

var delayed_calls: Array[Callable] = []
var already_hit = null

#var current_spell_rank: int = 0
var spell_rank: int = 0
var concentration: Concentration = null

## For activities created through the ExecuteActivityEffect.
var reuse_resolution: bool = false
