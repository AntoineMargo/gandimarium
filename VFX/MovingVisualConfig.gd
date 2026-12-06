extends VisualConfig
class_name MovingVisualConfig

@export_group("Velocity")

## 1–5000: projectile movement speed, in pixels per second.
@export_range(1.0, 5000.0, 1.0) var speed: float = 800.0

## X: progress along the trajectory (0–1).
## Y: velocity multiplier (0–several times normal speed).
## 1.0 = normal speed, 0.5 = half speed, 2.0 = double speed.
## A null curve means constant velocity.
@export var velocity_curve: Curve

### Any number of hit effects attached to this projectile.
#@export var hit_effects: Array[AttachedVisualConfig] = []

@export_group("Trajectory")

## Offset in pixels applied to the trajectory's destination (where the effect lands).
@export var destination_offset: Vector2 = Vector2(0, 0)

## -500–500 pixels recommended: signed lateral offset of the trajectory.
## 0 = straight line. Sign determines which side of the trajectory it curves toward.
@export var trajectory_arc: float = 0.0

## 0–1: random variation in arc magnitude. 0 = fixed arc; 1 = maximum variation.
@export_range(0.0, 1.0, 0.01) var trajectory_randomness: float = 1.0

## 0–1: probability of reversing the arc direction. 0 = never; 1 = always.
@export_range(0.0, 1.0, 0.01) var trajectory_direction_randomness: float = 0.5

@export_group("Wobble")

## 0–200 pixels: maximum lateral displacement caused by wobble. 0 = disabled.
@export_range(0.0, 200.0, 0.1) var wobble_amplitude: float = 0.0

## 0–30: frequency of the wobble. Exact perceived speed depends on the trajectory formula.
@export_range(0.0, 30.0, 0.1) var wobble_frequency: float = 3.0



### Texture used for the projectile's main visual.
#@export var sprite: Texture2D


##@export_group("Sprite Animation")
#@export var sprite_frames: SpriteFrames
##@export var animation_name: StringName = &"default"
#@export var animation_speed: float = 1.0
#
#
### 0.01–5.0: multiplier applied to the sprite's original size.
#@export_range(0.01, 5.0, 0.01) var sprite_scale: float = 1.0
#
### Any Color: tint applied to the projectile sprite.
#@export var colour: Color = Color(1.0, 1.0, 1.0, 1.0)

### Any number of particle emitter configurations attached to this projectile.
#@export var particles: Array[ParticleConfig] = []

#@export_group("Sprite Animation")
#
### -10 to 10 scale units per second.
### 0 = no growth. Positive = expands. Negative = shrinks.
#@export var scale_growth_per_second: float = 0.0
#
### 0–5 seconds: time taken to fade from transparent to full opacity.
#@export_range(0.0, 5.0, 0.01) var fade_in_time: float = 0.0
#
### 0–5 seconds: time taken to fade from full opacity to transparent at the end.
#@export_range(0.0, 5.0, 0.01) var fade_out_time: float = 0.0
#
#@export_group("Rotation")
#
### Initial local sprite rotation, in degrees, relative to the attack direction.
#@export var initial_rotation: float = 0.0
#
### Base rotation speed, in degrees per second. Positive = clockwise.
#@export var rotation_speed: float = 0.0
#
### X: distance progress (0–1).
### Y: rotation-speed multiplier. 1 = normal rotation speed.
### Null means constant rotation speed.
#@export var rotation_curve: Curve
