class_name AetherShard
extends Area2D
## Aether Shard: glowing amber crystal representing score and convertible EGP money.
## TODO(shared-kit): Add amber crystal visual, pickup signal, and magnet/collection animation.

signal collected(base_value: int)

@export var base_value: int = 10
