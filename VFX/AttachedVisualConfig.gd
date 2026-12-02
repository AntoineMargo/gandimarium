extends VisualConfig
class_name AttachedVisualConfig

## Duration of the hit effect. 0.0 means infinite.
@export var duration: float = 1.0

## Used when specific instances need to be referred to in code.
@export var id: String

## Resorts to tile flashing (decent for hit effects).
@export var default_anim: bool = false
