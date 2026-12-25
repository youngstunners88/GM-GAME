# logan-rowing / 03-transfer

## Mapping and motion owner

`src/episode2/actors/ep2_logan_skiff.gd`: `_row` steers and pulls, `_glide` moves the hull, `_pull_oars` draws oars and body. The oar on the inside of a turn pulls
short, so his shoulders turn with the boat. Trim follows his lean and the pull (up to 1.3 degrees, exaggerated a little so it can be seen).

## Contacts and interruptions

Palms are laid on the oar grips after the hull has moved. Called ashore from any state: `logan_home_probe.tscn` gets him home from all seven starts.
After the last stroke the boat glides on her own speed. Rowing home gathers and loses speed and swing instead of switching them.

## Patch and rollback

One file plus three checks in `tests/ep2_logan_fishing_test.gd`. Reverting that file restores the old motion.
