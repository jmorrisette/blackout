extends Node

# Needs tick lives on TimeOfDay so the clock and survival stay in one loop.
# This node stays on the player as the first-build hook for later local rules.

func snapshot() -> Dictionary:
	return {
		"hunger": GameState.hunger,
		"thirst": GameState.thirst,
		"warmth": GameState.warmth,
		"health": GameState.health,
	}
