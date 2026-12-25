# Blotch rule (the founder's longest-running bug)

The "green smudges" report has recurred since 2026-08-20. It cost a month, two
destroyed background plates, and five detectors that all reported the game
clean. It has a **dedicated agent** — `blotch-hunter` — and two skills,
`blotch-forensics` (where does it live) and `blotch-repair-gate` (what you may
do, and what FIXED requires). Route every smudge/blotch/blemish/smear report to
them instead of improvising.

**ROOT CAUSE FOUND 2026-09-23:** the fixed-position smudges were the IDLE
scene-transition overlay (`scene_transition.gd` autoload + `transition_wipe.gdshader`).
At `progress = 0` its smoothstep was non-zero wherever the noise mask < 0.12,
so it painted permanent dark green/purple (smoke) or amber (gold) blobs on
EVERY screen, menu included. Blob positions come from a GPU-precision-dependent
sin() hash — on the founder's GPU they sat in the sky; on the bot's software
renderer they hid under the HUD. L2 Blaze looked clean because its DIAMOND wipe
residue is dark blue on a dark blue scene. Fixed (shader `step` guard + rect
hidden while idle) and gated in `check-green-vfx.py`, which now also scans
`.tscn` files (the L1 cloud platforms and dash trail were translucent green in
scene files the gate never read). If smudges are ever reported again, check
every full-screen autoload overlay's IDLE state first.

Three things that must never be re-litigated:

1. **It is not green.** Measured, the patches multiply the sky by R ×0.86,
   G ×0.89, B ×0.83 — a near-neutral darkening that only *reads* green on a
   warm sky. Every detector that tested `G > R and G > B` found nothing and was
   wrong. Test channel ratios, never a colour name.
2. **`scripts/blotch-oracle.json` is the founder's graded matrix**, and
   `l2_blaze` is graded CLEAN while the other five scenes are blotched. That
   single row kills any theory blaming his GPU, monitor, browser or screenshot
   tool — none of those skip exactly one scene. `scripts/blotch-analyze.py`
   self-grades against it and exits non-zero when uncalibrated. An uncalibrated
   detector has no opinion.
3. **Measure before you change.** Never modify a plate, sprite or VFX without a
   measurement naming that exact file as the carrier, and never soften or blur
   something the founder asked to have removed — that was done once and bought a
   month of re-reports.

One command: `bash scripts/blotch-hunt.sh`.
