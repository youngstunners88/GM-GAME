# C8: the gate men at the arch - recorded voices, golden Tommy guns

Founder 2026-12-02: "gate men at the arch. 'Men' plus golden Tommy guns reads as armed gate guards"; voices o3VpiaQ9JcGIFpOrkHHf and
YXpFCvM1S3JbWEJhoskW.

- Before: the AUCTION GROUNDS · NUMBERS TAKEN HERE arch had nobody at it.
- After (auction_road.gd `_build_guards`): two guards just in front of the arch's posts, each holding the armory's golden Thompson
  (src/episode2/assets/weapons/armory/thompson_gold.glb, real size) at PORT ARMS - butt by the right hip, the gun across the chest, the
  muzzle up past the left shoulder - right hand on the pistol grip, left on the fore grip (two arm IK solvers + hand aim, the band's
  extras/auction/band_play.gd, kind "tommy"). Shoulder low-ready was tried first and measured: the fore grip sat 0.74 m from the left
  shoulder, out of the rig's reach (wrist 15 cm short), so port arms it is. They turn to face him as he comes up.
- As he rides up the lit approach they hail him, each in his own recorded voice (heard, not subtitled):
  - Cowboy Chris (o3Vpia): "Hold it right there, rider. These grounds are for claim holders - you take your number at the door."
  - Wyatt (YXpF): "Easy with that iron, son. Hammer's crew's been sniffing round all week. Nobody walks in here shooting."
  - Cowboy Chris: "Hitch your horse at the rail and keep your hands where we can see 'em. Go on through."
  Voice note: o3Vpia is a library voice; the elevenlabs.logan.key account is on the free plan (402 "Free users cannot use library
  voices via the API"), so the voice was added to the paid elevenlabs.key account and recorded there.
- Shot, a guard falls and his Thompson drops in the dirt beside him; a downed guard's lines are skipped.
- Gate: ep2_lake_auction_road_test 136 -> 139 (CI pin): two guards each holding the gold Thompson; all four wrists on their grips
  (measured after the IK: 0.0 cm); both men heard, in their recorded voices.

Board: c8_gate_guards.jpg (top: each guard from 2.5 m; bottom: the grips close up).
