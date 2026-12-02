# C12: the auction theft as a Seedance 2.5 film, play resuming on its last frame

Founder: shot list approved 2026-12-02 ("1 approved"). Budget: under $10 without asking.

- **The film** (film/ep2_heist_film.ogv, 30.2 s, 854x480 Ogg Theora + Vorbis, 3,707,863 B, -15.2 LUFS / -1.5 dBTP, no music):
  1. h1 (5 s) the auction at its height, Hammer's red-bandana crew slipping through the crowd;
  2. h2 (10 s) the crew at the stage lip with the strongbox, the Bitcoin chest and the sack;
  3. h3 (5 s) Renegade on the stage, the band, the room turning;
  4. h4 (5 s) the crew running along the stage front with the loot toward the side door, townsfolk ducking;
  5. h5 (5 s, first-and-last-frame) the camera follows them to the side door; its LAST frame is the in-engine handoff frame.
  Every keyframe is a clean in-engine frame of the real hall as the heist plays (no HUD, no gun; tools/ep2_shots/auction_house_shot.gd
  "film"), so the film is the room's own picture. Sound: the hall's brazier bed, the crowd, the town's panic screams and Renegade's
  recorded "Lead in my hall?! There he goes..." (the Seedance audio is discarded: it can carry music).
- **Cost: $5.10** (Muapi Seedance 2.5: four 480p image-to-video calls - h1/h3/h4 $0.85, h2 10 s $1.70 - and one first-last-frame $0.85).
  No keyframe edits were needed. Muapi balance $18.89 -> $13.79.
- **Shipping**: the film is too big for either pack (index.pck ~188 of 190 MB, ep2_extras.pck ~0.4 MB from its gate), so it ships as
  ONE plain file next to the game (CI copies film/ep2_heist_film.ogv to web/game/). The auction road fetches it in the background
  (Ep2HeistFilm, the extras loader's JS pattern) and writes it into the engine's file system. Not there yet / offline: the theft plays in
  the engine exactly as before.
- **In the game**: when Hammer's crew takes the pot the film takes the screen (hold SPACE to skip). Behind it the hall runs on and holds
  the moment the lead man is at the side door; when it ends (on black) the player stands on the last frame's spot looking at that door,
  the room still holding while the black fades, then the in-engine getaway runs on: the crew out to the surrey, away - his to chase.
  Proven in the renderer: the decoder played all 30.2 s, resumed at the side door with 0 catch-up ticks.
- **Deviation from the approved list**: shot 5 bursts out of the SIDE door (not the front) because that is where the in-engine getaway
  and the surrey are - the film must end where play resumes.
- **Gate**: tests/ep2_heist_film_test (10 checks, CI pin): the spec (5 shots, 30 s, last shot ends on the handoff frame), the handoff pose,
  the file (<= 6 MB), headless gates never wait on a film, at film end the crew is at the door, the player is on the pose, the room holds
  through the fade, and the getaway reaches the surrey.

Contact sheet: c12_film_contact.jpg (one frame every 3 s).
