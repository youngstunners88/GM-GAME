# Full audit of the live game, 2026-12-24

Build played: **214f9f56**, uploaded to itch 2026-12-24 10:25 KST, the build that was live during the whole audit. The files played are the ones
GitHub uploaded to itch. A script pressed real keys; the auditor opened the pictures.

| | Met | Not met | Could not tell |
|---|---|---|---|
| Goals that already had a plan (40) | 35 | 4 | 1 |
| Goals written for this audit (31) | 16 | 6 | 9 |
| **All (71)** | **51** | **10** | **10** |

Before today no plan touched Episode 1, the mine carts, the hideout, the lift, Logan's Lake or the inside of the auction hall.

## The five worst faults
1. **Episode 1: the jump never runs out.** Keep pressing Space and he climbs off the top of the screen, over every enemy and pit.
   [Picture](2026-12-24_full_audit/endless_jump.jpg). New session opened.
2. **Mine lift: Inferno blocks the view** if Lil Blunt stands in the middle of the cage, from the lever to the top.
   [Picture](2026-12-24_full_audit/lift_view.jpg). New session opened.
3. **Aimed Winchester 1886: a big black hole on top of the gun**, right in front of the eye. [Picture](2026-12-24_full_audit/winchester_and_glass.jpg).
   Already owned (`claude/fix-held-weapons-4bda`).
4. **Hands and arms are not one man's:** grey-brown and black gloves on four guns, small hands on the Sharps, tube arms on the bow. Already owned; three
   branches are finished or landing (Sharps, olive gloves, bow and push arms).
5. **Stockpile: a man is shot and the men beside him do not move.** [Picture](2026-12-24_full_audit/stockpile_reaction.jpg). New session opened.

Also not met: Inferno's whiskey glass (already owned), and the three ready briefs below.

## Episode 1
| Plan | What a player should get | Verdict | What the pictures show | Picture |
|---|---|---|---|---|
| `ep1_blaze_rush` | Blaze Rush: the portal opens at 1500 points, the cube runs and jumps, and he comes back to the level | met | Locked under 1500 points, opens above, the cube runs, jumps and restarts, and he comes back to the level. The course was not finished. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_boss1` | The Auditor comes at him in the arena; when the boss falls there is a scene, a reward, and the next stage opens (the win itself is skipped, not played) | met | The Auditor comes, the hit flash shows. After his fall (skipped by the tester): film, Tax Evader NFT card, victory card, CONTINUE opens Level 2. A win by a player's own hand was not played. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_boss2` | The Distributor comes at him in the arena; when the boss falls there is a scene, a reward, and the next stage opens (the win itself is skipped, not played) | met | The Distributor swoops on his crystal board. After his fall (skipped by the tester): film, Crystal Miner card, Level 3 opens. A win by a player's own hand was not played. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_boss2_pit` | Falling into the last pit before the Distributor never locks him out of the fight | met | After falling into the last pit he runs back into the arena and the boss is there: no lock-out. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_boss3` | The Claim Jumper comes at him in the arena; when the boss falls there is a scene, a reward, and the next stage opens (the win itself is skipped, not played) | met | The Claim Jumper is there. After his fall (skipped by the tester): film, Claim Jumper Slayer card, Episode 2 starts in the mine carts. A win by a player's own hand was not played. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_double_jump` | He can jump once more in the air, and only once, until his feet touch the ground | **not met** | The jump never runs out. Twelve presses in the air without touching the ground took him from y 618 to y -256, off the top of the screen, no power-up. Each press after the second adds 71 px. Seen again in ep1_level1_run, where he flew over half the level at y -1210. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_hud_lives` | The lives counter can be read: nothing covers the number | **not met** | The fullscreen button sits on the lives number: the 3 is inside the button's box with its dotted icon over it (hud). In every Episode 1 level. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_level1_run` | The Smoke Realm can be run from start to boss gate: ledges, coins, enemies, HUD | met | Run from the start to the boss with real keys: ledges, coins, enemies, pits, power-ups. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_level2_run` | The Crystal Caverns can be run from start to boss gate in his miner gear | could not tell | Start to the vault door (x 2300) run with real keys. The vault door pulls anyone who walks past it into the Diamond Vault, and the scripted runner died after it, so the last stretch was not run. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_level3_run` | The Gold Rush can be run from start to boss gate | met | Start to the boss gate run with real keys, stepping over the vault door (placed past it). | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_portal_diamonds` | The diamonds Protocol Portal: he climbs into the study room, a guide talks, and the test can be opened | met | Down to the bridge, Kane greets, the test stays shut until the room is explored. Not taken. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_portal_gold` | The gold Protocol Portal: he climbs into the study room, a guide talks, and the test can be opened | met | Down to Main Street, Rich greets, the test stays shut until the room is explored. Not taken. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_portal_smoke` | The smoke Protocol Portal: he climbs into the study room, a guide talks, and the test can be opened | met | Down the ladder to the courtyard, Pauly greets, the test stays shut until the room is explored. The test itself was not taken. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_smoke_lounge` | The hidden door leads to the Smoke Lounge and its video plays | could not tell | The hidden door opens the lounge and the video moves, but its first seconds are a smear that slowly sharpens (lounge_00 to 03). Only a browser can say whether players see that. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_title` | The title screen shows the founder's key art, the smoke and the buttons, and PLAY starts Level 1 | met | Key art, smoke, title and buttons; PLAY asks once for an optional e-mail, SKIP starts Level 1. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_to_ep2` | Beating the last boss opens Episode 2 without the access code; from the menu the code is asked | met | From the menu the access code is asked; after the last boss it is not, and the carts start. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `ep1_vaults` | The Diamond Vault and Fort Knox staking realms open and read clean | met | Diamond Vault and Fort Knox open, altars, keepers and floor banners read clean. Staking not tried. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |

## Episode 2, plans written for this audit
| Plan | What a player should get | Verdict | What the pictures show | Picture |
|---|---|---|---|---|
| `auction_hall` | The auction hall: a dressed crowd, the auctioneer and the stage, then Jack Hammer's film and the aftermath | could not tell | A full dressed hall, gold emblem and fires on the stage; after the robbery the crowd is on the floor covering their heads. Those parts are right. Jack Hammer's film was not played here. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `hideout_clean_screen` | After the cart film the hideout shows no technical text on the screen | **not met** | A technical line stands bottom left after the film: 'FILM clock_guard | picture reached 9.0 s of 61 | real 9.0 s | clock 63.4 s'. The code shows it to every player for 12 s (smelting_facility.gd, _show_film_proof). | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `hideout_story` | The hideout: Inferno's whiskey, the Winchester and the helmet handed over, target practice, then the open lift door | could not tell | He stands with the Winchester, Inferno walks to the targets, he aims and shoots. The whiskey and the hand-overs are in the film, which was skipped; the lesson was skipped and the lift door not reached. The aimed Winchester shows its hole here too. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `lake_logan` | Logan's Lake: water and shore read as a lake, Logan greets him and talks, and the Shipment goes into the water | met | Lake, shore, hills and jetty; Logan talks; the crate goes down the ramp and floats off. Logan's walk and cast are being rebuilt on another branch. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `lake_push_gloves` | His gloves and bracer keep one colour while he pushes the Shipment down the ramp | **not met** | The gloves go from dark olive to bright yellow and the bracer from brown to pale pink the moment he leans in (push_02 to push_03, two plays). | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `mine_lift_corner` | In the lift, standing at the right rear corner, he can see Inferno, the lever and the shaft | could not tell | The scripted player looked at the shaft wall, not at Inferno. The rock moves past; nothing blocks the view from here. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `mine_lift_ride` | The lift: he boards with Inferno, the lever is pulled, they rise, and the forest opens at the top | met | He boards, Inferno pulls the lever, they rise 15 m, and he walks into the forest (top, forest). What he sees meanwhile is mine_lift_view. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `mine_lift_view` | While the lift is boarded and rises, Inferno never fills Lil Blunt's view, wherever in the cage he stands | **not met** | Standing in the middle of the cage, where the walkway leads, his eyes are turned to the lever and Inferno steps into them: his hat, shoulder and rifle fill about two thirds of the screen from the lever to the top (lever_03 to rise_04, two plays). The ride and the way into the forest work. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `mine_runner` | The mine carts: hop, duck, shoot and zipline to the cliff, the film plays, and the hideout follows | met | 1800 m on the game's own autopilot with three hearts: hops, ducks, ziplines, then the film and the hideout. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `stockpile_killed` | A Stockpile man shot in the head falls on his back and stays dead, and Lil Blunt goes to the cell | could not tell | The head shot landed on the bent man's back, and a second round could not be fired once the Sheriff was coming, so nobody died here. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `stockpile_reaction` | When a man of the Stockpile is shot, the men beside him react: they start, duck, back off or come to him | **not met** | A man is shot at arm's length and the two men beside him do not move at all for over seven seconds (yard_0 to yard_7; the hauler's position is the same in eight readings; three plays). | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `stockpile_wounded` | A Stockpile man shot in the body is wounded: blood, he sinks down holding it, his tool falls, and Lil Blunt goes to the cell | could not tell | He sinks down and stays sitting; the Sheriff takes Lil Blunt to the cell and lets him out. No blood in the pictures from the front (he was hit in the back) and his hands stay out at his sides. The bandage was not in the picture. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_first_visit` | First walk into town: the street, Mike Dean's office, the bar, the draw, and the jail tip in order | could not tell | The street, the Certificates office and the saloon from outside, and Mike Dean and townsfolk after the draw. Office, bar and Sheriff's job were skipped past, not played. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `woods_bears` | The bear woods on foot and by quad: bears notice, charge and hurt, and the quad ride reaches the mountain road | could not tell | The quad ride runs 690 m and he loses two hearts, but no bear is in any of the eleven pictures ahead. It needs a plan that looks behind and aside. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |

## Episode 2, plans that existed
| Plan | What a player should get | Verdict | What the pictures show | Picture |
|---|---|---|---|---|
| `auction_ending` | Outside the auction he mounts up, the horse gallops after the royal carriages, and the episode ends | could not tell | He mounts up, rides after the royal carriages and the screen goes dark. The closing card belongs to the page around the session, which this playtest does not run. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `auction_mountains` | The mountains that always stood by the auction road read as mountains, no range was added, and the apple oaks are full and green | met | Left hills with peaks, small sandstone hills right, no added range; oaks full, green and hung with apples. The two at the wagon carry none. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `auction_road` | A carriage road with kerbs, lamps and mountains; the certificate men ask, he shows his papers | met | Asked for his papers, shows them in his own olive glove and leafy forearm, let through; lamps seen. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `held_bow` | The new bow draws with a straight arrow on his fist and a taut string, then snaps loose | **not met** | Still so: both forearms are even tubes with a hard step at the bracer (draw_0 to 8). The hold matches his pictures. The fix is ready on claude/bow-push-forearms, not in this build. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `held_grip` | Lil Blunt grips every weapon properly, in the hands and arms the founder locked | **not met** | Still so: the Sharps has small hands and an upright green column for an arm; Winchester 1886, 1887 and MP18 wear grey-brown gloves, the Thompson near black. Fixes are on their way, not in this build. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `held_weapons` | Lil Blunt's hands and guns are solid: no holes, the Winchester's steel reads as steel, one pair of gloves | **not met** | Still so: aimed, the Winchester 1886 has a big black hole on top of the receiver (winchester_1886_aim). Owned by claude/fix-held-weapons-4bda. | [sheet 1](2026-12-24_full_audit/sheet_1.jpg) |
| `river_bears` | Bears come out of the wood into the river and haul the Shipment to the bank | met | A bear hauls the Shipment to the bank; the rope hooks it and six heaves bring it back. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `river_dock_carry` | Rich and Utah bend to the bars, lift together and carry the Shipment in; bears leave claw marks and a torn flag | met | Both bend, lift together and walk it through the warehouse door; torn flag and marks seen. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `river_dock_clear` | No bear follows the Shipment onto the dock: once Rich and Utah have it, it is theirs | met | Eight frames from the crane to the warehouse, no bear on the dock. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `river_ridge` | The Shipment run: bears come out of the wood, haul it, the rope brings it back | met | Launch, men on the ridge, the boulder shot apart. The run stayed in gate 1 of 3. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_armory_showroom` | Lil Blunt walks up the Armory stair, sees every weapon Rich sells with its name and price, and walks back down | met | Eight bays with names and prices, up and down the stair. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_back_shot` | Shooting the Stranger in the back puts Lil Blunt straight in the jail cell | met | Sentenced once, in the cell, with the line on screen. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_bar_drinks` | Inferno lays his rifle on the bar, both raise a whiskey, and the glass tips toward the drinker | **not met** | Still so: Inferno's glass hangs beside his open hand (front_0, front_7) and goes to his eyes (front_2 to 4). His rifle is on the bar. Owned by claude/fix-town-bar-drinks-4bda. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_cow` | The meadow is wildflowers, the cow steps to turn, shooting her costs 7 BTC | met | Wildflowers, she turns with her feet, 7 BTC fine. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_darts` | Buy three darts from the barman for 0.25 ETH, step to the line, throw them, be scored | met | 0.25 ETH, three darts, 30 on the slate. The dart glove is near black (olive gloves branch). | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_dude_gestures` | Dude points loosely at the places he talks about | met | Points loosely, arm bent. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_dude_stance` | Dude stands upright while he waits, talks and points | met | Straight legs, front and side, waiting, talking and pointing. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_gatling_sign` | No NOT FOR SALE board behind the Gatling | met | No board behind the Gatling. | [sheet 2](2026-12-24_full_audit/sheet_2.jpg) |
| `town_gold_train` | The black-and-brass GoldMine train rolls past town with DAY 288 on it, and shooting it costs 10 BTC | met | Engine, tender, vault cars, DAY 288 coin; one shot costs 10 BTC. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_hotel_girls` | Daisy's robe is gone and both hotel girls stand, gesture and walk like people | met | No robe; both stand, gesture and turn. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_minister_gestures` | Mike Dean shows each license on the wall as he names it; his palms and hat hold together | met | Raises a palm, turns to the wall, hands and hat whole. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_mount` | Getting on the horse at Dude's no longer freezes the game | met | No freeze while mounting and riding off. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_receptionist` | An old lady in a plum dress greets Lil Blunt at the Grand Hotel desk with her hands moving, after the doorman welcomes him | met | The doorman raises an arm, the old lady in plum greets him. Voices not heard. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_rich_sharps` | Rich talks about the Sharps at once while he takes it out of the case, and the player can look away meanwhile | met | Names the Sharps at once, lifts it out, the view stays where he turned it. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_saloon_order` | A coin flick pays for the whiskey and the barman serves it | met | The glass is served. The coin in the air could not be made out from the player's eyes. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_shop_bow` | Rich and Utah's display case shows the bow Lil Blunt really holds, whole and strung | met | The recurve lies strung in the case on both bow rows. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_stockpile` | The Stockpile is a bright working depot with five miners doing one job, their hands on their tools | met | Bright depot, men lifting, weighing and carrying by the handles. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_stranger_comedy` | The stranger struts to the draw, stretches his neck before the bell, and laughs and jigs when he wins | met | Struts, stretches his jaw before the bell, wins, laughs and jigs. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_trough` | Horses really drink at Dude's trough: head down, muzzle in the water, by turns | met | Bay and grey drink by turns. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_utah_face` | Utah has a human face that holds together when he moves | met | Human face, glasses, white beard, close and in profile. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `town_utah_walk` | Utah walks briskly, heel first, with knees that only bend forward and whole hands | met | Upright, whole hands. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `trail_hammer_men` | From Dude's yard he mounts up and rides; Hammer's men rush and shoot, riders gallop on their saddles | met | Mounts at Dude's, rides 230 m, men run at him. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `trail_outlaw` | Hammer's pistol men on the trail are the founder's outlaw: red bandana, red hat band, gun in a closed hand | met | Red bandana, red hat band, both hands on a long gun; seen behind his rock. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `trail_resume` | A game saved on the lake trail starts again there and he can ride on | met | Rides on from a saved start. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `trail_riders` | The herd crosses, then Hammer's riders gallop up on their saddles | met | The herd crosses in its dust, a rider comes up the road. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `woods_building` | The painted headhouse can be walked round; both walls carry their lines | met | Walked round; both walls carry their lines. From here a rock covers the start of the side wall's text. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `woods_cliff` | Stepping off the cliff is a real fall that restarts the attempt | met | Fell, and restarted at the elevator. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `woods_inferno_grip` | Inferno's hands are closed round his upright rifle and his front delts are clean fur | met | Rifle upright, both hands closed on it, front delts clean fur. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `woods_quad_hide` | The quad hides under a net and cut fir with nothing floating; Inferno pulls each piece off with his own hands | met | Net and fir over the quad, Inferno drags them off by hand, then they ride. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |
| `woods_wolves` | Far from the trail: howl, bark, then a wolf attack that kills a man who stands still | met | Howl, a white wolf at him, the attempt ends at the elevator. | [sheet 3](2026-12-24_full_audit/sheet_3.jpg) |

## Ready briefs: faults nobody owns
Not opened, because three new sessions was the limit. `python3 scripts/live-playtest.py brief <plan>` writes the full prompt.

1. **`lake_push_gloves`** ([picture](2026-12-24_full_audit/push_gloves.jpg)): at Logan's Lake his gloves turn bright yellow and the bracer pale pink the moment he leans in to push.
   Start in `src/episode2/chamber/ep2_push_arms.gd` (its light or material when the hands reach the crate). `claude/bow-push-forearms` has just changed
   this file: play it again once that branch is live, before opening a session.
2. **`ep1_hud_lives`** ([picture](2026-12-24_full_audit/screen_text.jpg)): the fullscreen button covers the lives number in Episode 1. Start in `src/ui/hud.gd` line 266. Keep both
   buttons on a phone, clear of the thumb controls.
3. **`hideout_clean_screen`** (same picture): a technical line about the film stands bottom left for 12 seconds after the mine cart film. `_show_film_proof` in
   `src/episode2/chamber/smelting_facility.gd`. It was put there on purpose, to settle "the film does not play" from a screenshot. Keep it in the log or
   the debug overlay instead.

Smaller things seen, not counted as faults: a soft fold where two halves of the Level 1 painting meet, over the double mushroom (the blotch rule says measure first);
the hideout's whiskey bottle is one flat orange; the "NEW CART" and "CART SMASHED" signs in the mine are dark on dark in some frames; the vault doors
of Levels 2 and 3 stand on the main path and pull in anyone who walks past, once per level.

## Built, with no plan yet
In the order a player meets them.

| Episode | Feature |
|---|---|
| 1 | Winning a boss fight by a player's own hand (the audit skipped each win); finishing a Blaze Rush course |
| 1 | The three protocol tests: exploring the room, the questions, the pass, the NFT for it |
| 1 | NFT issue on ICP, the badge and score buttons on the victory card, wallet, leaderboard, Oracle, lore, crypto guide |
| 1 | Staking in the two vaults, mine carts, the timed gold gate, secret walls, the Hall of Blaze, each power-up on its own |
| 1 | Blunt Force (v1.2) from the title screen |
| both | Phone and tablet controls, portrait, "turn your phone"; saving with G and Continue |
| both | All sound: music, voices, the new Stockpile lines, volume under speech |
| 2 | The cart film, the hideout's lesson, the walk through the lift door, bears on foot, bow and arrows on bears, binoculars and lookout |
| 2 | Mike Dean's office with E, the saloon talk, the Sheriff's job, searching the stranger, the jail visit, the second office visit |
| 2 | Buying at Rich's counter, the crypto purse, the Sharps and Gatling lessons, a night at the Grand Hotel, Dude's bud patch and healing, choosing a horse |
| 2 | Logan fishing and the huge fish, the shot horse, his cabin; river gates 2 and 3, losing the Shipment and trying again |
| 2 | Stockpile errands and arguments, a man killed, the bandaged man, shooting the farmer or townsfolk, vultures, the saucer and the cow |
| 2 | Jack Hammer's heist film and the closing card |

## What STATUS.md says against what is live
- **"LIVE" lines:** all 24 builds it names are really inside build 214f9f56.
- **Does not hold: "Inferno ... takes his glass, drinks with it at his mouth"** (Touches N4 and N5). The glass hangs beside his hand and goes to his eyes.
- **Does not hold: "The Winchester ... rebuilt closed, see-through specks 822 to 0"** (hands and guns are solid). True from the hip; aimed, there is a hole on top.
- **Does not hold: "Streamed pack 185,581,664 bytes (13.6 MB free)"** (Stockpile wounds). The uploaded `ep2_extras.pck` is **196,022,624** bytes: about
  **3.2 MB** is left under the 199,229,440 limit. The main pack is **196,408,256** bytes: **2.8 MB** left. The next chapter needs space first.
- **Stale: 43 entries still say "ready" or "pushed / deploying"** although they are in the live build. 21 headings appear twice or more, and 54 entries call
  themselves "newest". The Stockpile and train lines are already corrected on branches waiting to ship.
- **Could not check here:** loading times and freezes in a real browser or on a phone, sound levels, anything on the itch page itself.

## Work on branches
- **Not live yet, and moving:** the Sharps grip is on master, but the run that would have uploaded it (981af545) was cancelled when a newer master replaced
  it; the next one (2745b291) was still running at 12:45 KST. Olive gloves, bow and push arms, lip sync, Logan's fishing and the shot horse, Inferno naming
  the gun, and the hotel voices are finished or on a train.
- **Marked held, but nothing is missing:** `claude/blissful-carson-m0ngrm`, `claude/touches-1223-build` and `claude/game-freeze-diagnostics-0b9ab7` hold no game
  change that master lacks. Their marks and open pull requests can go.
- **Old open pull requests with nothing left in them:** 155, 158, 160, 163, 166, 168, 170, 173, 178, 184, 203 and 207. Closing them is safe for the game.
- **Backup only:** `feat/armory-showroom-and-carry` still differs from master in 6 game files where the two clash; the showroom and the carry themselves are live and passed.
- **Not checked in detail:** `codex/ep2-stockpile-and-dock-verify` (27 game files, 19 December; the Stockpile was rebuilt after it), `claude/dreamy-mendel-qei62z` (4 files, Inferno's
  GM rifle, which is in the live game) and three branches from August.

## Fix sessions opened
| Goal | Session | State at 12:45 KST |
|---|---|---|
| `ep1_double_jump` | `session_01F2TeP1vTcVqWN8bcgBoLQ4` | has seen the fault; **paused, waiting for the founder to answer a permission prompt** |
| `mine_lift_view` | `session_01F2TeNz38evZwcTsW7uBdRt` | starting |
| `stockpile_reaction` | `session_01F2TeNzdeJrxWhRn8U6e9Jk` | starting |

## How far to trust this
- Not a play-through. Plans place Lil Blunt, skip story steps and grant weapons; the log says where.
- No sound, no phone, no browser, no frame rate. The game ran in software rendering on a cloud computer.
- One play per goal, two or more for every new "not met". Four plans were cut off when the computer ran out of memory and were played again.
- The three boss wins were skipped with a tester's command. What follows them (film, NFT card, next stage) was really shown.
- While writing the new plans the auditor reworded seven goals after playing them. The gate caught it: the original goals are back and were judged as written.
- The other account's last pass said the bear dock and Dude's stance were fixed. This audit agrees.
