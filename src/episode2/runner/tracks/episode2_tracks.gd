class_name Episode2Tracks
extends RefCounted

const LEG_DESCENT := {
	"name": "The Descent",
	"armed": true,
	"chamber_z": 1800.0,
	"ends_at_cliff": true,
	"speed": {"base": 20.0, "max": 28.0},
	"carts_start": [true, true, true],
	"start_lane": 1,
	"archers": [
		{"id": "d_a1", "z": 320.0, "side": 1},
		{"id": "d_a2", "z": 560.0, "side": -1},
		{"id": "d_a3", "z": 930.0, "side": 1},
		{"id": "d_a4", "z": 1060.0, "side": -1},
		{"id": "d_a5", "z": 1380.0, "side": 1},
		{"id": "d_a6", "z": 1640.0, "side": -1},
	],
	"rail_events": [
		{"z": 240.0, "lane": 2, "type": "spawn"},   # right rail rebuilt from a siding
		{"z": 400.0, "lane": 1, "type": "spawn"},   # centre rail back: the convoy rejoins
		{"z": 600.0, "lane": 1, "type": "spawn"},
		{"z": 610.0, "lane": 2, "type": "spawn"},
		{"z": 680.0, "lane": 0, "type": "end"},     # left rail hits a buffer stop
		{"z": 760.0, "lane": 0, "type": "spawn"},
		{"z": 770.0, "lane": 2, "type": "spawn"},
		{"z": 1170.0, "lane": 1, "type": "spawn"},  # centre back after the Gallery boulder
		{"z": 1340.0, "lane": 0, "type": "spawn"},  # both outer carts back after the landing boulders
		{"z": 1345.0, "lane": 2, "type": "spawn"},
		{"z": 1590.0, "lane": 0, "type": "spawn"},
	],
	"obstacles": [
		# Warm-up: a gold line down the centre, then two jumps.
		{"z": 40.0, "lane": 1, "type": "gold"},
		{"z": 48.0, "lane": 1, "type": "gold"},
		{"z": 56.0, "lane": 1, "type": "gold"},
		{"z": 90.0, "lane": 0, "type": "box"},
		{"z": 120.0, "lane": 1, "type": "box"},
		# WATCH a cart die: a boulder down the EMPTY right rail smashes that cart.
		{"z": 160.0, "lane": 2, "type": "boulder"},
		# ...and the gold on the right rail is now out of reach.
		{"z": 200.0, "lane": 2, "type": "gold"},
		{"z": 208.0, "lane": 2, "type": "gold"},
		# LOSE yours: a boulder down the centre. Left or right (respawned at 240)?
		{"z": 290.0, "lane": 1, "type": "boulder"},
		# The convoy is now SPLIT (no centre cart): whichever side you chose, you
		# stay there. A full volley: duck or shoot.
		{"z": 320.0, "lane": 0, "type": "arrow", "archer": "d_a1"},
		{"z": 320.0, "lane": 1, "type": "arrow", "archer": "d_a1"},
		{"z": 320.0, "lane": 2, "type": "arrow", "archer": "d_a1"},
		{"z": 360.0, "lane": 0, "type": "box"},
		{"z": 360.0, "lane": 2, "type": "box"},
		# THE SHOVEL LINE: three bears across every rail, shovels raised. No rail, hop, jump or duck
		# gets past them - the zipline (430-470) goes over their heads. That is the zipline's job.
		{"z": 452.0, "lane": 0, "type": "shovels"},
		{"z": 452.0, "lane": 1, "type": "shovels"},
		{"z": 452.0, "lane": 2, "type": "shovels"},
		# Zipline over the pit; it drops you on the centre cart (back since 400).
		# Right after landing, boulders on centre AND right: hop LEFT, now.
		{"z": 500.0, "lane": 1, "type": "boulder"},
		{"z": 500.0, "lane": 2, "type": "boulder"},
		{"z": 535.0, "lane": 0, "type": "gold"},
		{"z": 600.0, "lane": 0, "type": "heart"},
		{"z": 543.0, "lane": 0, "type": "gold"},
		{"z": 560.0, "lane": 0, "type": "arrow", "archer": "d_a2"},
		{"z": 560.0, "lane": 1, "type": "arrow", "archer": "d_a2"},
		{"z": 560.0, "lane": 2, "type": "arrow", "archer": "d_a2"},
		{"z": 640.0, "lane": -1, "type": "boarder"},
		# The left rail ENDS at 680: get off it (centre is back since 600).
		# Then a boulder down the right: stay centre — it's the only cart left.
		{"z": 720.0, "lane": 2, "type": "boulder"},
		{"z": 745.0, "lane": 1, "type": "gold"},
		{"z": 800.0, "lane": 0, "type": "pit"},
		{"z": 800.0, "lane": 1, "type": "pit"},
		{"z": 800.0, "lane": 2, "type": "pit"},
		{"z": 885.0, "lane": 1, "type": "box"},
		# Last volley covers left + centre only: hop right, or duck, or shoot.
		{"z": 930.0, "lane": 0, "type": "arrow", "archer": "d_a3"},
		{"z": 930.0, "lane": 1, "type": "arrow", "archer": "d_a3"},
		{"z": 955.0, "lane": 0, "type": "gold"},
		{"z": 955.0, "lane": 1, "type": "gold"},
		{"z": 955.0, "lane": 2, "type": "gold"},
		# --- THE GALLERY (960-1200): the cavern widens, archers on both walls.
		{"z": 980.0, "lane": 1, "type": "gold"},
		{"z": 988.0, "lane": 1, "type": "gold"},
		{"z": 996.0, "lane": 1, "type": "gold"},
		# HEART 2 of 3 (centre, after the gold line, before the Gallery boxes).
		{"z": 1014.0, "lane": 1, "type": "heart"},
		{"z": 1030.0, "lane": 0, "type": "box"},
		{"z": 1030.0, "lane": 2, "type": "box"},
		{"z": 1060.0, "lane": 0, "type": "arrow", "archer": "d_a4"},
		{"z": 1060.0, "lane": 1, "type": "arrow", "archer": "d_a4"},
		{"z": 1060.0, "lane": 2, "type": "arrow", "archer": "d_a4"},
		# Centre smashed: hop to a side (both outer carts live since 760/770).
		{"z": 1110.0, "lane": 1, "type": "boulder"},
		{"z": 1150.0, "lane": -1, "type": "boarder"},
		# --- SECOND SHOVEL LINE (1200-1340): only the zipline (1230-1275) clears it.
		{"z": 1255.0, "lane": 0, "type": "shovels"},
		{"z": 1255.0, "lane": 1, "type": "shovels"},
		{"z": 1255.0, "lane": 2, "type": "shovels"},
		# The zipline drops you on the centre cart (back since 1170); both outer rails die under you.
		{"z": 1315.0, "lane": 0, "type": "boulder"},
		{"z": 1315.0, "lane": 2, "type": "boulder"},
		# --- VOLLEY + CHAIN (1340-1520)
		# THE PIT under the second chain (1420-1464): same rule, same look.
		{"z": 1430.0, "lane": 0, "type": "pit"},
		{"z": 1430.0, "lane": 1, "type": "pit"},
		{"z": 1430.0, "lane": 2, "type": "pit"},
		{"z": 1380.0, "lane": 1, "type": "arrow", "archer": "d_a5"},
		{"z": 1380.0, "lane": 2, "type": "arrow", "archer": "d_a5"},
		{"z": 1500.0, "lane": 0, "type": "gold"},
		{"z": 1500.0, "lane": 1, "type": "gold"},
		{"z": 1500.0, "lane": 2, "type": "gold"},
		# --- THE RUNAWAY (1520-1800): full speed, the last gauntlet, then the rails run out.
		{"z": 1545.0, "lane": 0, "type": "boulder"},
		{"z": 1580.0, "lane": 1, "type": "box"},
		{"z": 1610.0, "lane": -1, "type": "boarder"},
		{"z": 1640.0, "lane": 0, "type": "arrow", "archer": "d_a6"},
		{"z": 1640.0, "lane": 1, "type": "arrow", "archer": "d_a6"},
		{"z": 1690.0, "lane": 1, "type": "gold"},
		{"z": 1700.0, "lane": 1, "type": "gold"},
		{"z": 1710.0, "lane": 1, "type": "gold"},
		{"z": 1720.0, "lane": 1, "type": "gold"},
		# HEART 3 of 3 (the last breather before the cliff).
		{"z": 1746.0, "lane": 1, "type": "heart"},
	],
	"zip_segments": [
		{"start_z": 430.0, "end_z": 470.0},
		# Chain: jump to hook, jump again near the end to swing on.
		{"start_z": 790.0, "end_z": 812.0},
		{"start_z": 818.0, "end_z": 836.0},
		{"start_z": 1230.0, "end_z": 1275.0},   # over the second shovel line
		# Chain over the pit after the volley.
		{"start_z": 1420.0, "end_z": 1440.0},
		{"start_z": 1446.0, "end_z": 1464.0},
	],
	# CHAMBER 0 — the Smelting Facility: a story set-piece, so it mints nothing
	# (no gold_principal, no bears).
	"chamber": "smelting_facility",
}

## Leg 2 — DEEPER RAILS (~1180 m). Starts a cart short (right rail empty) and
## never gives the convoy back for long: bait gold toward rails about to die,
## boarders inside volleys, and one stretch where a single cart carries you.
const LEG_DEEPER := {
	"name": "Deeper Rails",
	"armed": true,
	"chamber_z": 1180.0,
	"speed": {"base": 22.0, "max": 30.0},
	"carts_start": [true, true, false],
	"start_lane": 1,
	"archers": [
		{"id": "r_a1", "z": 60.0, "side": 1},
		{"id": "r_a2", "z": 300.0, "side": -1},
		{"id": "r_a3", "z": 580.0, "side": 1},
		{"id": "r_a4", "z": 670.0, "side": -1},
		{"id": "r_a5", "z": 820.0, "side": 1},
		{"id": "r_a6", "z": 1040.0, "side": -1},
	],
	"rail_events": [
		{"z": 150.0, "lane": 2, "type": "spawn"},
		{"z": 200.0, "lane": 1, "type": "spawn"},
		{"z": 360.0, "lane": 0, "type": "spawn"},
		{"z": 530.0, "lane": 1, "type": "spawn"},
		{"z": 560.0, "lane": 2, "type": "end"},
		{"z": 600.0, "lane": 0, "type": "spawn"},
		{"z": 700.0, "lane": 1, "type": "spawn"},
		{"z": 705.0, "lane": 2, "type": "spawn"},
		{"z": 890.0, "lane": 0, "type": "spawn"},
		{"z": 1000.0, "lane": 1, "type": "spawn"},
		{"z": 1005.0, "lane": 2, "type": "spawn"},
	],
	"obstacles": [
		{"z": 60.0, "lane": 0, "type": "arrow", "archer": "r_a1"},
		{"z": 60.0, "lane": 1, "type": "arrow", "archer": "r_a1"},
		{"z": 60.0, "lane": 2, "type": "arrow", "archer": "r_a1"},
		# Centre smashed with the right rail still empty: left is the only way.
		{"z": 110.0, "lane": 1, "type": "boulder"},
		{"z": 170.0, "lane": 2, "type": "gold"},
		{"z": 178.0, "lane": 2, "type": "gold"},
		# Left dies at 240; the centre is back since 200.
		{"z": 240.0, "lane": 0, "type": "boulder"},
		{"z": 270.0, "lane": 1, "type": "box"},
		{"z": 270.0, "lane": 2, "type": "box"},
		{"z": 300.0, "lane": 1, "type": "arrow", "archer": "r_a2"},
		{"z": 300.0, "lane": 2, "type": "arrow", "archer": "r_a2"},
		{"z": 330.0, "lane": -1, "type": "boarder"},
		# THE PIT under the three-cable chain (395-452): rails = fall in, cable = safe.
		{"z": 405.0, "lane": 0, "type": "pit"},
		{"z": 405.0, "lane": 1, "type": "pit"},
		{"z": 405.0, "lane": 2, "type": "pit"},
		# After the chain, boulders on left + centre: hop RIGHT.
		{"z": 470.0, "lane": 0, "type": "boulder"},
		{"z": 470.0, "lane": 1, "type": "boulder"},
		{"z": 500.0, "lane": 2, "type": "gold"},
		{"z": 508.0, "lane": 2, "type": "gold"},
		# The right rail ENDS at 560: centre is back at 530 — take it.
		{"z": 580.0, "lane": 0, "type": "arrow", "archer": "r_a3"},
		{"z": 580.0, "lane": 1, "type": "arrow", "archer": "r_a3"},
		{"z": 580.0, "lane": 2, "type": "arrow", "archer": "r_a3"},
		# The centre is the ONLY cart; left rolls in at 600, just in time.
		{"z": 630.0, "lane": 1, "type": "boulder"},
		# Boarder inside a volley: swipe it, then duck/shoot.
		{"z": 660.0, "lane": -1, "type": "boarder"},
		{"z": 670.0, "lane": 0, "type": "arrow", "archer": "r_a4"},
		{"z": 670.0, "lane": 1, "type": "arrow", "archer": "r_a4"},
		# Full convoy again at 705 — then both outer carts die: centre.
		{"z": 750.0, "lane": 0, "type": "boulder"},
		{"z": 750.0, "lane": 2, "type": "boulder"},
		{"z": 780.0, "lane": 1, "type": "box"},
		{"z": 820.0, "lane": 0, "type": "arrow", "archer": "r_a5"},
		{"z": 820.0, "lane": 1, "type": "arrow", "archer": "r_a5"},
		{"z": 820.0, "lane": 2, "type": "arrow", "archer": "r_a5"},
		# SECOND SHOVEL LINE, under the long cable: the zipline again is the only way through.
		{"z": 880.0, "lane": 0, "type": "shovels"},
		{"z": 880.0, "lane": 1, "type": "shovels"},
		{"z": 880.0, "lane": 2, "type": "shovels"},
		# Off the zipline onto the centre, boulder: the left cart arrived at 890.
		{"z": 930.0, "lane": 1, "type": "boulder"},
		{"z": 955.0, "lane": 0, "type": "gold"},
		{"z": 963.0, "lane": 0, "type": "gold"},
		{"z": 975.0, "lane": -1, "type": "boarder"},
		{"z": 1040.0, "lane": 1, "type": "arrow", "archer": "r_a6"},
		{"z": 1040.0, "lane": 2, "type": "arrow", "archer": "r_a6"},
		{"z": 1080.0, "lane": 0, "type": "boulder"},
		{"z": 1120.0, "lane": 1, "type": "box"},
		{"z": 1150.0, "lane": 1, "type": "gold"},
		{"z": 1150.0, "lane": 2, "type": "gold"},
	],
	"zip_segments": [
		# Three-cable chain over the pit — the set piece of the leg.
		{"start_z": 395.0, "end_z": 412.0},
		{"start_z": 418.0, "end_z": 432.0},
		{"start_z": 438.0, "end_z": 452.0},
		{"start_z": 860.0, "end_z": 900.0},
	],
	# First PROTOCOL chamber — the Miner Shaft vesting mechanic.
	"chamber": "miner_shaft",
	"gold_principal": 1000,
	"bears": [{"z": 4.0}, {"z": -6.0}],
}

const LEGS: Array = [LEG_DESCENT, LEG_DEEPER]
