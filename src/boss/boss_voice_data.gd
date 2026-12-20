class_name BossVoiceData
extends RefCounted
## Line COUNTS per boss and category. Audio: voice/boss/<boss>_<category>_<i>.mp3.
## Keep in sync with assets/boss-voices.json.

const COUNTS := {
	"tax": {"intro": 2, "taunt": 8, "mock": 5, "hurt": 3, "phase50": 2, "phase25": 2, "death": 2},
	"crystal": {"intro": 2, "taunt": 8, "mock": 5, "hurt": 3, "phase50": 2, "phase25": 2, "death": 2},
	"bandit": {"intro": 2, "taunt": 8, "mock": 5, "hurt": 3, "phase50": 2, "phase25": 2, "death": 2},
}

## Human-readable personality notes (documentation; not used at runtime).
const PROFILES := {
	"tax": "Nasal, bureaucratic, condescending — taxes/audits/paperwork.",
	"crystal": "Cold, robotic corporate-speak — optimizing/liquidating/ETH drainage.",
	"bandit": "Gravelly, wild, unhinged — dynamite, maniacal, 'greenhorn'.",
}
