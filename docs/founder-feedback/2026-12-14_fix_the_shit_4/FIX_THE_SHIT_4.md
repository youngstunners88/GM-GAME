# FIX THE SHIT 4 (founder notes 2026-12-14)

Source: the founder's Google Doc (title withheld, created 2026-12-14 11:11 UTC, last edited 12:41 UTC), exported by the
2026-12-14 intake session. Text below is verbatim (typos kept). Each image sits **above** the line it belongs to in his doc;
the mapping was made by position in the exported HTML and confirmed by looking at every image.

## His words, verbatim, with his images

| id | image(s) | his words |
|---|---|---|
| J1 | `images/j01a_inferno_delts_range.png`, `images/j01b_inferno_delts_lift.png` (he circled the shoulder in blue) | "Inferno's side delts are still ficked. The texture is off and I noticed that it persists as in the following image:" |
| J2 | `images/j02_inferno_in_fire_pot.png` (hideout, lava river, Inferno behind the fire bowl) | "I noticed taht Inferno is standing in the fire pot when he is about to hop over. Fix this!!!" |
| J3 | - | "Meeting the Sheriff in his office is delayed. It takes long for the Sheriff to CKNOWLEDGE LIL bLUNT" |
| J4 | `images/j04_reserve_to_hotel.png` (he circled the RESERVE sign and its three upper windows) | "LETS TURN THIS INTO A HOTEL AND LETS HAVE BEAUTIFUL WOMEN HANGING OUT OF THE WINDOWS SEDUCTIVELY WHISTLING AND STIRRING AND FLIRTING. tyHEY SHOULD BE WILD. THUS THEDOOR SHOULD BE OPEN AND THERE SHOULD BE A DOORMAN AND A RECEPTIONIST AND A STAIRCASE TO THE UPSTAIRS THAT CAN BE ENTERED BUT ITS 2 btc PER NIGHT" |
| J5 | `images/j05_donkey_trough.png` (the farmer's donkey cart beside the water trough) | "The donkey should keep dunking its head in the trove to drinking" |
| J6 | `images/j06_sharps_remove_this.png` (Sharps in his hands in the saloon; he circled a small upright part at the front of the scope) | "I told you to remove this shit you useless cunt!!!" |
| J7 | - | "The transition at arriving at Logan's lake it glitchy." |
| J8 | `images/j08_sharps_card_not_the_display.png` (the Sharps weapon card: he circled the two gloved hands painted on the gun) | "Why!!!!!!! This is not the display!!!!" |
| J9 | `images/j09_floating_corpse_ridge.png` (a dead body hanging in the air at the end of the ridge road) | "I told you that the dead cunts must not be floating. They must have blood on them and they must be level with the ground!!!" |
| J10 | - | "The ridge fight is much better but you still dont understand. It needs to be continuous. Right now the bears are activated by the player arriving at the check point!!! NO!!!! They and hammer's men need to persist while the shipment moving. Lets actually have it that the rocks that are in the river actually block the shipment from flowing so that the player must shoot them to brake them and we can have one point where wood has been placed across the river from and needs to be broken by being shot." |
| J11 | - | "On the way back to Logan when he speaks the gamie is glitchy and pauses." |
| J12 | - | "Lil Blunt should whistle when pressing E to mount so that its clear why the horse stops drinking." |
| J13 | `images/j13_after_mount_trail_fork.png` (mounted at the "AUCTION: TRAIL FORK" sign) | "After mounting this happens: The path is not visible and we teleport into the previous way its supposed to be and then Logan is standing when we turn around!!! How many fucking times must I tell you to build a skill that lets you understand that they world is unified and that its not sectioned off in that everything shift and we are teleported into different realities." |
| J14 | `images/j14_mountain_in_road.png` (riding the desert road into a cliff wall) | "Why the fuck!!!!!!! I told you not to put the fucking mountain in the road and if you do make it a tunnel" |
| J15 | `images/j15_auction_duplicated.png` (the auction hall: the gold-suited auctioneer drawn twice, overlapping) | "Why is everyone duplicated here!!!! I also ready addressed this whyy must i fucking repeat myself!!!" |
| J16 | - | "Lil Blunts arms are still fucked. I told yyou that he never has sleeves and you still gave him poles when osuhing the fucking shipment and the bow and arrow" |

## Intake analysis: what was already addressed, and whether it shipped (2026-12-14)

Checked against `origin/master` at `4927a646` (master CI last deployed `e13298ec`, 2026-12-14 03:40 UTC; the
`audit-2026-12-13/LEDGER.md` live tags), every remote branch not merged into master, and STATUS.md. **"Repeat" means he asked
before. "Shipped" means on master and deployed. Neither means he can see it fixed: every repeat below was shipped and is still
wrong on his screen, or never reached master.**

| id | new / repeat | earlier ask | what the record says | verdict |
|---|---|---|---|---|
| J1 | repeat | H9 (12-12) | Ledger: **NOT STARTED.** Only shoulder measurements exist, on unmerged `claude/bold-allen-bs4cyp` (`dab983a4`, "H9 shoulder measurements") | NEVER BUILT |
| J2 | new | - | - | TODO |
| J3 | new (cousin of the 10-29 office pop-in) | - | - | TODO |
| J4 | new feature | - | - | TODO |
| J5 | new | - | - | TODO |
| J6 | repeat | H7 (12-12) | H7 `92530c7c` LIVE in `1f2d485`: removed the folding rear sight *ahead of* the scope. His circle is on a part at the scope's front ring | SHIPPED, WRONG PART or NOT ENOUGH |
| J7 | repeat-adjacent | H4 (12-12) | H4 (`8ed9f7ef`, `1d7ccce1`) fixed the dismount by Logan, LIVE. He now names the *arrival* | SHIPPED, DIFFERENT MOMENT STILL BROKEN |
| J8 | new | - | the card art comes from `tools/ep2_blender/render_weapon_icons.py` | TODO (see Q-J8) |
| J9 | repeat | 2026-11-05 wildlife ("corpses as barriers"), 2026-11-04 (shot rider falls) | no gate checks a corpse's height above ground or blood | SHIPPED, STILL WRONG |
| J10 | repeat + new mechanic | H12 (12-12), G10 (12-09) | H12 `92530c7c` LIVE: kept bears coming between gates, but waves are still released per gate | SHIPPED, MISSED THE POINT |
| J11 | new (likely from H5) | H5 (12-12) | H5 added Logan's two-way talk takes to the streamed extras (`298e35b3`): first-play load is a lead for the pause | TODO |
| J12 | new | - | - | TODO |
| J13 | repeat (4th time) | G5, G6 (12-09), H2, H8 (12-12) | all LIVE with gates passing (`ep2_mount_session_test`, `ep2_lake_exits_test`, `ep2_auction_road_f9_test`); ledger says G5 "not reproduced" | SHIPPED, GATES PROVE THE WRONG THING |
| J14 | repeat | F9 (12-06) | F9 road work LIVE; the desert leg of the auction road still runs into a cliff | SHIPPED, STILL WRONG |
| J15 | repeat | "everyone duplicated" (asked before per his note) | no gate counts auction-hall NPC instances | SHIPPED, STILL WRONG |
| J16 | repeat | H11 (12-12) + his 12-13 follow-ups ("never had sleeves") | master has `ffb6d8ab` (bow arms bend at the elbow, **still sleeves**). The no-sleeves work is **STRANDED**: `claude/bold-allen-bs4cyp` (`202dfa83` one pair of gloves + bare leafy forearms on bow and push, `929f008c` the lock skill `ep2-lil-blunt-hands-arms` + `design/ep2/lil_blunt/HANDS_AND_ARMS_design.md`) is still unmerged. `claude/shipment-push-arms` (`b105c42a`, `0a1e2825` he pushes the Shipment himself with real arms) reached master at `d8375ab5` on 2026-12-14 during this intake, so the push is half there; the no-sleeves lock is not. Both edit `logans_lake.gd` | **HALF STRANDED: lock never shipped** |

### Open questions (default in brackets; build the default, ask in the report)
- **Q-J8**: "This is not the display" - does he want the card to show the Sharps alone, with no hands, like the other cards? [yes: gun only, same framing as the Winchester card]
- **Q-J4**: is 2 BTC from his crypto purse (`GameManager.purse_*`, BTC) and is a night a save + full heal? [yes to both; turning it down is always free]
- **Q-J10**: does a blocked Shipment wait forever, or sink after a while? [it waits; the bears and Hammer's men keep coming, so waiting is the danger]
</content>
</invoke>
