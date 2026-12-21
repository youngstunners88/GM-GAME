# Smoke Lounge background video

`smoke_lounge.ogv` is the small packed clip (960x540, ~1 Mbps, Ogg Theora, no audio) that plays the moment the
lounge opens. The high-quality versions live in `film/` (`smoke_lounge_hd.ogv` 1080p for desktop,
`smoke_lounge_hd720.ogv` 720p for touch), ship next to the game, and replace this clip once fetched
(`src/level/lounge_video_hd.gd`).

Re-encode all three from the founder's original with `tools/video_upscale/upscale_video.sh`
(skill: `.claude/skills/video-upscale/SKILL.md`). Ogg Theora is the only format Godot 4.3 decodes on HTML5.
index.pck is at its size gate: the packed clip must stay under 6.5 MB.
