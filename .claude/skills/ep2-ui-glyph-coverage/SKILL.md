---
name: ep2-ui-glyph-coverage
description: Stop missing-glyph boxes ("tofu", the founder's "numbers that keep appearing") in any HUD, menu or prompt. Measures every user-facing string against the font that actually draws it, adds a fallback font, and gates it in CI. Use for FIX THE SHIT F1, whenever a new font or a non-ASCII character (’ … × ✓ → ▲) goes into UI text, or when the founder reports boxes, hex codes or "numbers" in text.
argument-hint: "scan | fix | gate"
user-invocable: true
allowed-tools: Read, Grep, Glob, Bash, Write, Edit
---

# UI glyph coverage

## What the founder sees
Image3 (`docs/founder-feedback/2026-12-06_fix_the_shit/images/image3.png`): small boxes with hex digits inside, in the
middle of an objective line. That is Godot drawing a codepoint the font does not have. He reads them as "numbers".

## Measured 2026-12-06 (fontTools, session peaceful-johnson)
- `src/episode2/assets/weapons/armory/western_bookman.otf` (`Ep2WeaponSelector.FONT`, used by `ep2_fps_hud.gd`) has
  **98 glyphs** in its cmap: ASCII only.
- String literals in `src/**/*.gd|json|tscn` use **13 characters it lacks**: `…` U+2026 (8 files), `✓` U+2713 (4),
  `×` U+00D7 (3), `▸` U+25B8 (3), `’` U+2019 (3: `ep2_entry.gd`, `gold_town.gd`, `region_map.gd`), `•` (2), `→` (2),
  `⛶`, `★`, `◂`, `✕`, `▲`, `▼`.
- Image3's line is the Dude's stables objective in `gold_town.gd` (`Mount your horse at Dude’s stables...`, curly `’`).
- Not every file in that list draws with the Bookman (Episode 1 HUDs use other fonts). **Check each string against the
  font its own node uses**, or the gate will be both noisy and wrong.

## Method
1. `pip install fonttools`, then per font: `TTFont(path).getBestCmap()`; a codepoint is drawable if it is in the cmap
   **or** in any `fallbacks` font's cmap. Fonts in use: grep `load(.*\.(otf|ttf|woff2?)` and `FontFile`/`SystemFont` in
   `.gd` and `.tres`/`.tscn` theme overrides.
2. Map strings to fonts: the strings a HUD passes to `speech()/toast()/objective()/Label.text` take that HUD's font.
   When unsure, check the string against **every** UI font in Episode 2 (strict is fine there).
3. Scan JSON, `.tscn` and dialogue data too, not just `.gd` literals (voice banks, `assets/town-audio.json`, map labels).

## Fix: two layers. Doing only one is how it comes back
1. **Font:** give each UI font a fallback that covers Latin-1, General Punctuation, Arrows, Geometric Shapes and
   Dingbats used above (a `FontVariation` or `FontFile.fallbacks`; licence file next to it). Or subset-extend the face.
   Check with fontTools, never by eye.
2. **Text:** straight `'` and `...` in HUD strings where the meaning does not change; keep symbols only where a fallback
   is proven to draw them.
3. Watch the export: the fallback font must be inside the pack (not excluded by `export_presets.cfg` `exclude_filter`),
   or it works in the editor and boxes come back on itch (`ship-gap-diagnosis`).

## Gate
`tests/ep2_ui_glyph_coverage_test.gd`: walk the string sources, resolve each to its font (+ fallbacks) at runtime with
`Font.has_char(code)`, fail on any undrawable codepoint and print `file:line char U+XXXX font`. Pin it in
`export-game.yml`. Mutation check: drop the fallback, see it fail on the `’`. Plus a before/after capture of image3's
moment (the Dude's stables objective).
