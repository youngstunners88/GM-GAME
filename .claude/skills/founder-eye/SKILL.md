---
name: founder-eye
description: See what the founder would see. How to judge or build anything visible against the looks he has fixed (Lil Blunt's gloves, bracer, leafy forearms and weapon grips; the bow hold; Inferno's rifle hold) by putting a real game picture beside his own picture and answering one question at a time, and how his "no" becomes a question every later playtest must answer. Use before calling any visible change done, in every train playtest, every relay takeover that touches art, and when he says "the hands are wrong", "that's not the convention", "you passed it but it's wrong", "subtle", "aesthetic".
---
# Founder's eye

A goal can be met and the look still be wrong. "No holes, one pair of gloves" passed on 2026-12-23 while the Sharps had small hands and an
upright green column for an arm. Nobody had asked about the grip, and nobody had put his picture beside the game's.

`ops/playtest/STANDARDS.json` holds each fixed look: his pictures, the files that can break it, the plan that shows it, the questions.

## Judging
1. `python3 scripts/founder_eye.py touched` (a branch) or `live-playtest.py pending` (the live build) names the looks at risk.
2. Play the look's plan, then `python3 scripts/founder_eye.py board <plan> --dir <folder>`. Each board is one moment of every
   weapon. Open his picture first, then every board. Example: `docs/captures/held-weapons/live_c489fef0_grips.jpg`.
3. **One question, every picture.** Take one question and go through all weapons with it, then the next. Do not glance at a board and answer
   them all. The odd one out shows only when the same part is compared across weapons.
4. **Say what is there before saying whether it is right.** "The bracer is 40 px wide, no medallion visible, arm enters bottom centre going
   straight up." Then answer yes, no or unclear. If you cannot describe it, crop and enlarge that part. Still not visible: unclear.
5. Look for what is wrong, not for reasons to pass. "Close enough" is a no. A test that passes says nothing about a look.
6. One weapon failing makes the plan a fail. Name the weapon and the question.
7. A pass needs a yes and a picture for each question; `live-playtest.py record` refuses it otherwise.

## Building
1. Before changing anything, make the board and write down the no's. They are the job.
2. **Copy the pose that is already right.** The Borchardt and Remington match his picture. Measure them (glove size on screen, wrist angle, where
   the arm leaves the frame) and bring the wrong one to those numbers. Do not invent a new hold.
3. Fix in this order, one at a time, with a new board after each: size, grip on the wood, trigger finger, bracer turned to show, forearm, arm
   line. A later one cannot be judged while an earlier one is wrong.
4. Check hip, aim, fired and reload. A hold tuned for one of them usually breaks another.
5. Never shrink a hand to fit a gun. Move the hand, turn the wrist or scale the gun.
6. Add a number to a test for whatever was wrong (size ratio, palm to wood in cm), so it cannot come back unseen.

## A weapon in his hands
| Weapon | Right hand | Left hand |
|---|---|---|
| Pistol | Web of the hand high under the back of the frame, three fingers round the grip, first finger at the trigger | Out of frame |
| Lever rifle | Round the wrist of the stock, first finger at the trigger, other fingers through or on the lever | Under the fore-end, elbow below it |
| Sharps | Round the wrist of the stock like the lever rifle's, first finger at the trigger; not a fist tucked under the stock | Well forward under the fore-end: the barrel is heavy |
| Submachine gun, shotgun | Pistol grip or wrist, first finger at the trigger | Round the front grip or fore-end |

The gun's weight has to look carried: palms under it, not beside it.

## When he says no
He outranks every verdict. Keep his words and turn them into a question whose "yes" would make him happy:

`python3 scripts/founder_eye.py said <plan> "his words" --ask "Yes/no question about a picture?"`

It is asked in every later pass of that look. Then hand the fix to `quality-dispatch`. When it passes at last, show him the board: only he
closes it.

## A new fixed look
When he fixes a look in words or a picture: save the picture in the repo, then add an entry to `STANDARDS.json` with four to seven questions,
each about one visible thing, and a plan with `"standard": "<name>"`. `python3 tests/founder_eye_test.py` checks the entry. That is lane `goals`.
