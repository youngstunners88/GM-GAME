# Inferno fixing (founder, 2026-12-27)

His words: "Why is the texture of inferno not congruent like before. I appreciate that improvements have been made but at the same time you fuck
up things. [his T-pose picture] This is the texture that we need to see. You also fucked up the back of his pants and his walk. The back of his
pants have a totally different complexion. Dont fix something and then as a result break something else. Create a skill that addresses this
plumbing issue and prevents it."

| # | Asked | Cause | Done |
|---|---|---|---|
| 1 | His texture like the picture | Earlier arm repairs had painted the game's copy of the picture black; gloves, straps and chest use it too | The founder's own picture is back; `inferno_paint.py` |
| 2 | Back of the trousers the same | Sides and back were flat colours | Back made from the picture's own denim, fur, leather and brass |
| 3 | His walk | His legs had been solved from nothing: a crouched shuffle | His own walk clip, boots levelled and held on the floor |
| 4 | A skill that prevents it | Each gate only measured its own complaint | `ep2-fix-one-keep-the-rest`, `inferno_gates.sh`, `EP2_INFERNO_LOOK` |

Pictures: `docs/captures/inferno-congruent/`. His picture: `design/ep2/inferno_paint/tpose_founder.jpg`.
