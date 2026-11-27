class_name CreatureAnimator
extends RefCounted
## How a cake creature moves, by mood (happy bounces, sleepy sways slowly,
## excited hops, silly wobbles) - always gentle: slow (at most about one and a
## half movements a second), small, and never flashing. With reduce motion on
## (or effects off), a creature stands still and calm (T06).

const MAX_HZ := 1.6

## {"bob": px up (0..), "tilt": radians, "squash": Vector2, "blink": bool, "sparkle": 0..1}
static func pose(mood: String, t: float, calm: bool) -> Dictionary:
	if calm:
		return {"bob": 0.0, "tilt": 0.0, "squash": Vector2.ONE, "blink": false, "sparkle": 0.0}
	var blink := fmod(t, 4.2) < 0.14
	match mood:
		"happy":
			var b := absf(sin(t * PI * 1.2))
			return {"bob": b * 6.0, "tilt": 0.0, "squash": Vector2(1.0 + 0.03 * (1.0 - b), 1.0 - 0.03 * (1.0 - b)), "blink": blink, "sparkle": 0.0}
		"sleepy":
			return {"bob": 0.0, "tilt": sin(t * PI * 0.5) * 0.05, "squash": Vector2(1.0, 1.0 + 0.015 * sin(t * PI * 0.5)), "blink": fmod(t, 3.0) < 1.2, "sparkle": 0.0}
		"excited":
			var h := absf(sin(t * PI * 1.5))
			return {"bob": h * 9.0, "tilt": 0.0, "squash": Vector2.ONE, "blink": blink, "sparkle": 0.5 + 0.5 * sin(t * PI * 0.8)}
		"silly":
			return {"bob": absf(sin(t * PI)) * 3.0, "tilt": sin(t * PI * 1.0) * 0.1, "squash": Vector2(1.0 + 0.04 * sin(t * PI * 1.0), 1.0), "blink": blink, "sparkle": 0.0}
	return {"bob": 0.0, "tilt": 0.0, "squash": Vector2.ONE, "blink": blink, "sparkle": 0.0}
